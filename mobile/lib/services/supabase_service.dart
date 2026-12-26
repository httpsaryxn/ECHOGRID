import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants.dart';

/// Server-backed profile row from `public.profiles`.
/// `isVerified` is authoritative from the server and never cached in SQLite.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.role,
    this.orgName,
    this.teamCode,
    this.isVerified = false,
  });

  final String id;
  final String fullName;
  final UserRole role;
  final String? orgName;
  final String? teamCode;
  final bool isVerified;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      fullName: (json['full_name'] as String?) ?? '',
      role: json['role'] == UserRole.rescuer.name
          ? UserRole.rescuer
          : UserRole.citizen,
      orgName: json['org_name'] as String?,
      teamCode: json['team_code'] as String?,
      isVerified: json['is_verified'] == true,
    );
  }
}

/// Offline-safe Supabase client wrapper configured via `--dart-define`.
class SupabaseService {
  const SupabaseService._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const Duration _initTimeout = Duration(seconds: 4);
  static const String _profileColumns =
      'id, full_name, role, org_name, team_code, is_verified';

  static bool _initialized = false;
  static Future<void>? _initFuture;
  static final ValueNotifier<bool> initializedNotifier =
      ValueNotifier<bool>(false);

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  static bool get isInitialized => _initialized;

  static SupabaseClient? get client =>
      _initialized ? Supabase.instance.client : null;

  static Session? get currentSession => client?.auth.currentSession;

  static Stream<AuthState> get onAuthStateChange =>
      client?.auth.onAuthStateChange ?? const Stream<AuthState>.empty();

  /// Initializes Supabase in the background without blocking offline boot.
  /// Safe no-op when `--dart-define` values are omitted or the device is offline.
  static Future<void> initialize() {
    if (_initialized || !isConfigured) return Future<void>.value();
    return _initFuture ??= _performInit();
  }

  static Future<void> _performInit() async {
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: supabasePublishableKey,
      ).timeout(_initTimeout);
      _initialized = true;
      initializedNotifier.value = true;
    } catch (_) {
      // Leave uninitialized so offline-first boot continues normally.
      _initFuture = null;
    }
  }

  static Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final SupabaseClient activeClient = _requireClient();
    final AuthResponse response = await activeClient.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    if (response.session != null) {
      await fetchOrEnsureProfile();
    }
    return response;
  }

  /// Creates an auth account without ever sending `is_verified` from the client.
  /// Stores profile fields in `userMetadata` so email-confirmed signups can
  /// lazily create their `public.profiles` row on first active session.
  static Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
    required UserRole role,
    String? orgName,
    String? teamCode,
  }) async {
    final SupabaseClient activeClient = _requireClient();
    final String? cleanOrg = _nullIfBlank(orgName);
    final String? cleanTeamCode = _nullIfBlank(teamCode);

    final AuthResponse response = await activeClient.auth.signUp(
      email: email.trim(),
      password: password,
      data: <String, dynamic>{
        'full_name': fullName.trim(),
        'role': role.name,
        'org_name': cleanOrg,
        'team_code': cleanTeamCode,
      },
    );

    if (response.session != null) {
      await fetchOrEnsureProfile();
    }
    return response;
  }

  static Future<void> signOut() async {
    final SupabaseClient? activeClient = client;
    if (activeClient == null) return;
    await activeClient.auth.signOut();
  }

  static Future<void> resetPasswordForEmail(String email) async {
    final SupabaseClient activeClient = _requireClient();
    await activeClient.auth.resetPasswordForEmail(email.trim());
  }

  static Future<void> sendEmailOtp(String email) async {
    final SupabaseClient activeClient = _requireClient();
    await activeClient.auth.signInWithOtp(email: email.trim());
  }

  static Future<AuthResponse> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    final SupabaseClient activeClient = _requireClient();
    final AuthResponse response = await activeClient.auth.verifyOTP(
      email: email.trim(),
      token: token.trim(),
      type: OtpType.email,
    );
    if (response.session != null) {
      await fetchOrEnsureProfile();
    }
    return response;
  }

  /// TODO(auth): Configure Google OAuth provider & Android deep-link callback
  /// in Supabase Dashboard before switching to `signInWithOAuth(OAuthProvider.google)`.
  static Future<void> signInWithGoogle() {
    return Future<void>.error(
      UnsupportedError(
        'Google sign-in is not configured yet. Use email, 6-digit code, or continue offline.',
      ),
    );
  }

  /// Reads the signed-in user's authoritative `public.profiles` row, creating
  /// it from signup metadata if missing (omitting `is_verified` so DB enforces `false`).
  static Future<UserProfile?> fetchOrEnsureProfile() async {
    final SupabaseClient? activeClient = client;
    final User? user = activeClient?.auth.currentUser;
    if (activeClient == null || user == null) return null;

    final Map<String, dynamic>? existing = await activeClient
        .from('profiles')
        .select(_profileColumns)
        .eq('id', user.id)
        .maybeSingle();

    if (existing != null) {
      return UserProfile.fromJson(existing);
    }

    final Map<String, dynamic> meta =
        user.userMetadata ?? const <String, dynamic>{};
    final String fallbackName =
        (user.email?.split('@').first ?? 'EchoGrid User').trim();
    final String fullName = _nullIfBlank(meta['full_name'] as String?) ??
        (fallbackName.isEmpty ? 'EchoGrid User' : fallbackName);
    final String role = meta['role'] == UserRole.rescuer.name
        ? UserRole.rescuer.name
        : UserRole.citizen.name;

    final Map<String, dynamic> inserted = await activeClient
        .from('profiles')
        .insert(<String, dynamic>{
          'id': user.id,
          'full_name': fullName,
          'role': role,
          'org_name': _nullIfBlank(meta['org_name'] as String?),
          'team_code': _nullIfBlank(meta['team_code'] as String?),
        })
        .select(_profileColumns)
        .single();

    return UserProfile.fromJson(inserted);
  }

  static SupabaseClient _requireClient() {
    final SupabaseClient? activeClient = client;
    if (activeClient == null) {
      throw StateError(
        'Unable to reach auth service right now. You can continue offline.',
      );
    }
    return activeClient;
  }

  static String? _nullIfBlank(String? value) {
    final String? trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }
}

