import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' show ClientException;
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
  static const String oauthRedirectUrl = String.fromEnvironment(
    'SUPABASE_REDIRECT_URL',
    defaultValue: 'com.echogrid.echogrid://login-callback',
  );
  static const Duration _initTimeout = Duration(seconds: 4);
  static const Duration _requestTimeout = Duration(seconds: 12);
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
    final AuthResponse response = await activeClient.auth
        .signInWithPassword(email: email.trim(), password: password)
        .timeout(_requestTimeout);
    if (response.session != null) {
      await fetchOrEnsureProfile().timeout(_requestTimeout);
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

    final AuthResponse response = await activeClient.auth
        .signUp(
          email: email.trim(),
          password: password,
          data: <String, dynamic>{
            'full_name': fullName.trim(),
            'role': role.name,
            'org_name': cleanOrg,
            'team_code': cleanTeamCode,
          },
        )
        .timeout(_requestTimeout);

    if (response.session != null) {
      await fetchOrEnsureProfile().timeout(_requestTimeout);
    }
    return response;
  }

  static Future<void> signOut() async {
    final SupabaseClient? activeClient = client;
    if (activeClient == null) return;
    await activeClient.auth.signOut().timeout(_requestTimeout);
  }

  static Future<void> resetPasswordForEmail(String email) async {
    final SupabaseClient activeClient = _requireClient();
    await activeClient.auth
        .resetPasswordForEmail(email.trim())
        .timeout(_requestTimeout);
  }

  static Future<void> sendEmailOtp(String email) async {
    final SupabaseClient activeClient = _requireClient();
    await activeClient.auth
        .signInWithOtp(email: email.trim())
        .timeout(_requestTimeout);
  }

  static Future<AuthResponse> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    final SupabaseClient activeClient = _requireClient();
    final AuthResponse response = await activeClient.auth
        .verifyOTP(
          email: email.trim(),
          token: token.trim(),
          type: OtpType.email,
        )
        .timeout(_requestTimeout);
    if (response.session == null) {
      throw const AuthException(
        'Verification did not return an active session. Please try again.',
      );
    }
    await fetchOrEnsureProfile().timeout(_requestTimeout);
    return response;
  }

  /// Starts Supabase Google OAuth (PKCE deep-link flow on mobile).
  /// Auth completion is emitted on [onAuthStateChange] and synced via
  /// [fetchOrEnsureProfile], keeping `is_verified` strictly server-enforced.
  static Future<bool> signInWithGoogle() async {
    final SupabaseClient activeClient = _requireClient();
    return activeClient.auth
        .signInWithOAuth(
          OAuthProvider.google,
          redirectTo: kIsWeb ? null : oauthRedirectUrl,
        )
        .timeout(_requestTimeout);
  }

  /// Maps Supabase, network, timeout, and OAuth errors into clear user-facing copy.
  static String friendlyError(
    Object error, {
    bool isGoogle = false,
    bool isOtpVerify = false,
  }) {
    if (error is StateError) return error.message;
    if (error is TimeoutException ||
        error is SocketException ||
        error is ClientException) {
      return isGoogle
          ? 'Google sign-in could not connect. Check your network, or use Email & Password, 6-digit code, or tap SOS.'
          : 'No internet connection or request timed out. Tap SOS to continue offline.';
    }

    if (error is PostgrestException) {
      if (error.code == '42501') {
        return 'Account created, but profile setup was blocked. Sign in again or tap SOS.';
      }
      return 'Could not save profile details (${error.message}). Try signing in again or tap SOS.';
    }

    final String raw = switch (error) {
      AuthException e => e.message,
      PlatformException e => e.message ?? e.code,
      _ => error.toString(),
    };
    final String lower = raw.toLowerCase();

    if (isGoogle) {
      if (lower.contains('not enabled') ||
          lower.contains('unsupported provider')) {
        return 'Google sign-in is not enabled on the server yet. Use Email & Password, 6-digit code, or tap SOS to continue offline.';
      }
      if (lower.contains('access_denied') || lower.contains('cancel')) {
        return 'Google sign-in was cancelled. Use Email & Password, 6-digit code, or tap SOS to continue offline.';
      }
      if (lower.contains('network') || lower.contains('socket')) {
        return 'Google sign-in could not connect. Check your network, or use Email & Password, 6-digit code, or tap SOS.';
      }
      return '$raw Use Email & Password, 6-digit code, or tap SOS to continue offline.';
    }

    if (lower.contains('rate limit') ||
        lower.contains('too many requests') ||
        lower.contains('429') ||
        lower.contains('security purposes')) {
      return 'Too many attempts. Wait a moment before trying again, or tap SOS to continue offline.';
    }
    if (isOtpVerify &&
        (lower.contains('expired') ||
            lower.contains('invalid') ||
            lower.contains('token'))) {
      return 'Code is invalid or expired. Request a new 6-digit code or tap SOS.';
    }
    if (lower.contains('already registered') ||
        lower.contains('already exists') ||
        lower.contains('user_already_exists') ||
        lower.contains('email_exists')) {
      return 'An account with this email already exists. Try Sign In or Forgot password?';
    }
    if (lower.contains('weak_password') ||
        lower.contains('password should be') ||
        lower.contains('password is too weak')) {
      return 'Password is too weak. Use at least 6 characters with letters and numbers.';
    }
    if (lower.contains('signup_disabled') ||
        lower.contains('signups not allowed')) {
      return 'Sign ups are currently disabled. Try Sign In or tap SOS to continue offline.';
    }
    if (lower.contains('invalid login credentials') ||
        lower.contains('invalid_credentials')) {
      return 'Incorrect email or password. Try again or use Forgot password?';
    }
    if (lower.contains('email not confirmed')) {
      return 'Confirm your email via the link we sent, or sign in with Email 6-digit code.';
    }
    if (lower.contains('network') ||
        lower.contains('socket') ||
        lower.contains('failed host lookup')) {
      return 'No internet connection or request timed out. Tap SOS to continue offline.';
    }
    return raw.isNotEmpty
        ? raw
        : 'Unable to complete request. Check your connection or tap SOS to continue offline.';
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
        _nullIfBlank(meta['name'] as String?) ??
        (fallbackName.isEmpty ? 'EchoGrid User' : fallbackName);
    final String role = meta['role'] == UserRole.rescuer.name
        ? UserRole.rescuer.name
        : UserRole.citizen.name;

    try {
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
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        final Map<String, dynamic>? row = await activeClient
            .from('profiles')
            .select(_profileColumns)
            .eq('id', user.id)
            .maybeSingle();
        if (row != null) return UserProfile.fromJson(row);
      }
      rethrow;
    }
  }

  static SupabaseClient _requireClient() {
    if (!isConfigured) {
      throw StateError(
        'Auth is not configured for this build. Tap SOS to continue offline.',
      );
    }
    final SupabaseClient? activeClient = client;
    if (activeClient == null) {
      throw StateError(
        'Unable to reach auth service right now. Check your connection or tap SOS to continue offline.',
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

