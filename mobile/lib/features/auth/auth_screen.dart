import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../providers/app_state_provider.dart';
import '../../services/supabase_service.dart';
import 'auth_sheets.dart';
import 'auth_widgets.dart';

/// iOS-style frosted dark-glass authentication screen for Citizen and Rescue Team accounts.
/// Always exposes a 1-tap Offline SOS bypass and preserves the top-bar demo switcher.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _orgNameController = TextEditingController();
  final TextEditingController _teamCodeController = TextEditingController();

  bool _isSignUp = false;
  int _signUpStep = 0;
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  UserRole _selectedRole = UserRole.citizen;
  String? _errorMessage;
  String? _infoMessage;
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _fullNameController.dispose();
    _orgNameController.dispose();
    _teamCodeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _errorMessage = null;
      _infoMessage = null;
      _emailError = null;
      _passwordError = null;
    });

    if (_isSignUp) {
      if (!(_formKey.currentState?.validate() ?? false)) return;
      if (_selectedRole == UserRole.rescuer && _signUpStep == 0) {
        setState(() => _signUpStep = 1);
        return;
      }
    } else {
      final String email = _emailController.text.trim();
      final String password = _passwordController.text;
      final String? emailError = (email.isEmpty || !email.contains('@'))
          ? 'Enter a valid email address'
          : null;
      final String? passwordError = password.length < 6
          ? 'Password must be at least 6 characters'
          : null;
      if (emailError != null || passwordError != null) {
        setState(() {
          _emailError = emailError;
          _passwordError = passwordError;
        });
        return;
      }
    }

    setState(() => _isSubmitting = true);
    try {
      if (_isSignUp) {
        final AuthResponse response = await SupabaseService.signUpWithEmail(
          email: _emailController.text,
          password: _passwordController.text,
          fullName: _fullNameController.text,
          role: _selectedRole,
          orgName: _selectedRole == UserRole.rescuer
              ? _orgNameController.text
              : null,
          teamCode: _selectedRole == UserRole.rescuer
              ? _teamCodeController.text
              : null,
        );
        if (!mounted) return;
        if (response.session == null) {
          setState(() {
            _infoMessage =
                'Account created. Check your email to confirm, then sign in.';
            _isSignUp = false;
            _signUpStep = 0;
          });
        }
      } else {
        await SupabaseService.signInWithEmail(
          email: _emailController.text,
          password: _passwordController.text,
        );
      }
    } on AuthException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on PostgrestException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on StateError catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Could not complete sign-in. Check your connection or continue offline.';
        });
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _toggleMode(bool signUp) {
    if (_isSignUp == signUp || _isSubmitting) return;
    setState(() {
      _isSignUp = signUp;
      _signUpStep = 0;
      _errorMessage = null;
      _infoMessage = null;
      _emailError = null;
      _passwordError = null;
    });
  }

  Future<void> _handleGoogleSignIn() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _errorMessage = null;
      _infoMessage = null;
      _isSubmitting = true;
    });
    try {
      await SupabaseService.signInWithGoogle();
    } on UnsupportedError catch (error) {
      if (mounted) {
        setState(
          () => _infoMessage =
              error.message ?? 'Google sign-in is not configured yet.',
        );
      }
    } on AuthException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage =
              'Could not start Google sign-in. Try email or continue offline.',
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStateProvider appState = context.watch<AppStateProvider>();
    final bool reduceMotion = appState.shouldDisableAnimations ||
        MediaQuery.disableAnimationsOf(context);
    final bool useBlur = !reduceMotion;
    final Duration transitionDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 200);
    final bool isRescuerMode = _isSignUp && _selectedRole == UserRole.rescuer;
    final Color accentColor =
        isRescuerMode ? EchoTheme.tacticalAmber : const Color(0xFF34D399);
    final double keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final double safeBottom = MediaQuery.viewPaddingOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: useBlur ? EchoTheme.obsidianBg : EchoTheme.oledBlack,
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (useBlur) AtmosphericHaloBackdrop(accentColor: accentColor),
            SafeArea(
              bottom: false,
              child: Column(
                children: <Widget>[
                  AuthHeader(useBlur: useBlur),
                  Expanded(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.fromLTRB(
                        20,
                        12,
                        20,
                        28 + keyboardInset + safeBottom,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Text(
                                _isSignUp
                                    ? 'Create your EchoGrid profile'
                                    : 'Sign in to EchoGrid',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.5,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _isSignUp
                                    ? 'Register your household or rescue team for coordinated flood response.'
                                    : 'Sync household safety details or respond with your rescue unit.',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.78),
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 20),
                              FrostedAuthCard(
                                useBlur: useBlur,
                                solidLayered: !_isSignUp,
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: <Widget>[
                                      SegmentedToggle(
                                        leftLabel: 'Sign In',
                                        rightLabel: 'Sign Up',
                                        rightSelected: _isSignUp,
                                        accentColor: Colors.white,
                                        useBlur: useBlur,
                                        enabled: !_isSubmitting,
                                        onChanged: _toggleMode,
                                      ),
                                      if (reduceMotion)
                                        _buildStepBody(
                                          useBlur: useBlur,
                                          reduceMotion: reduceMotion,
                                          isRescuerMode: isRescuerMode,
                                          accentColor: accentColor,
                                        )
                                      else
                                        AnimatedSize(
                                          duration: transitionDuration,
                                          curve: Curves.easeOutCubic,
                                          alignment: Alignment.topCenter,
                                          child: AnimatedSwitcher(
                                            duration: transitionDuration,
                                            switchInCurve: Curves.easeOutCubic,
                                            switchOutCurve: Curves.easeInCubic,
                                            layoutBuilder: (
                                              Widget? currentChild,
                                              List<Widget> previousChildren,
                                            ) {
                                              return Stack(
                                                alignment: Alignment.topCenter,
                                                children: <Widget>[
                                                  ...previousChildren,
                                                  ?currentChild,
                                                ],
                                              );
                                            },
                                            child: KeyedSubtree(
                                              key: ValueKey<String>(
                                                _isSignUp
                                                    ? 'signup_${_selectedRole.name}_$_signUpStep'
                                                    : 'signin',
                                              ),
                                              child: _buildStepBody(
                                                useBlur: useBlur,
                                                reduceMotion: reduceMotion,
                                                isRescuerMode: isRescuerMode,
                                                accentColor: accentColor,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              SosEscapeFooter(
                                reduceMotion: reduceMotion,
                                onContinueOffline: () =>
                                    appState.continueOffline(
                                  enterDisasterMode: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepBody({
    required bool useBlur,
    required bool reduceMotion,
    required bool isRescuerMode,
    required Color accentColor,
  }) {
    final bool isRescuerStepTwo = isRescuerMode && _signUpStep == 1;
    final String primaryLabel = !_isSignUp
        ? 'Sign In'
        : (isRescuerMode && _signUpStep == 0 ? 'Continue' : 'Create Account');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (isRescuerMode) ...<Widget>[
          const SizedBox(height: 14),
          AuthStepIndicator(
            currentStep: _signUpStep,
            steps: const <String>['Account', 'Rescue Unit'],
            accentColor: accentColor,
            reduceMotion: reduceMotion,
            useBlur: useBlur,
          ),
        ],
        if (_isSignUp && !isRescuerStepTwo) ...<Widget>[
          const SizedBox(height: 16),
          const FieldKicker('ACCOUNT TYPE'),
          const SizedBox(height: 8),
          SegmentedToggle(
            leftLabel: 'Citizen',
            rightLabel: 'Rescue Team',
            rightSelected: _selectedRole == UserRole.rescuer,
            accentColor: accentColor,
            useBlur: useBlur,
            enabled: !_isSubmitting,
            onChanged: (bool isRescuer) {
              setState(() {
                _selectedRole =
                    isRescuer ? UserRole.rescuer : UserRole.citizen;
                _signUpStep = 0;
              });
            },
          ),
          const SizedBox(height: 14),
          AuthField(
            controller: _fullNameController,
            label: 'Full name',
            icon: Icons.person_outline_rounded,
            enabled: !_isSubmitting,
            textInputAction: TextInputAction.next,
            validator: (String? v) =>
                (v == null || v.trim().isEmpty) ? 'Enter your full name' : null,
          ),
        ],
        if (isRescuerStepTwo) ...<Widget>[
          const SizedBox(height: 16),
          const FieldKicker('RESCUE ORGANIZATION'),
          const SizedBox(height: 8),
          AuthField(
            controller: _orgNameController,
            label: 'Organization',
            icon: Icons.apartment_rounded,
            enabled: !_isSubmitting,
            textInputAction: TextInputAction.next,
            validator: (String? v) => (v == null || v.trim().isEmpty)
                ? 'Enter your organization'
                : null,
          ),
          const SizedBox(height: 12),
          AuthField(
            controller: _teamCodeController,
            label: 'Team code (optional)',
            icon: Icons.badge_outlined,
            enabled: !_isSubmitting,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              const Icon(
                Icons.verified_user_outlined,
                size: 14,
                color: EchoTheme.tacticalAmber,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Rescue team verification is approved server-side.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ] else ...<Widget>[
          const SizedBox(height: 14),
          AuthField(
            controller: _emailController,
            label: 'Email',
            icon: Icons.mail_outline_rounded,
            enabled: !_isSubmitting,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            hasError: !_isSignUp && _emailError != null,
            onChanged: _isSignUp
                ? null
                : (_) {
                    if (_emailError != null) {
                      setState(() => _emailError = null);
                    }
                  },
            validator: _isSignUp
                ? (String? v) {
                    final String value = v?.trim() ?? '';
                    if (value.isEmpty || !value.contains('@')) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  }
                : null,
          ),
          if (!_isSignUp)
            InlineValidationSlot(message: _emailError)
          else
            const SizedBox(height: 12),
          AuthField(
            controller: _passwordController,
            label: 'Password',
            icon: Icons.lock_outline_rounded,
            enabled: !_isSubmitting,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            hasError: !_isSignUp && _passwordError != null,
            onChanged: _isSignUp
                ? null
                : (_) {
                    if (_passwordError != null) {
                      setState(() => _passwordError = null);
                    }
                  },
            onFieldSubmitted: (_) => _submit(),
            suffixIcon: IconButton(
              tooltip: _obscurePassword ? 'Show password' : 'Hide password',
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 19,
                color: Colors.white.withValues(alpha: 0.72),
              ),
              onPressed: _isSubmitting
                  ? null
                  : () =>
                      setState(() => _obscurePassword = !_obscurePassword),
            ),
            validator: _isSignUp
                ? (String? v) {
                    if (v == null || v.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  }
                : null,
          ),
        ],
        if (!_isSignUp) ...<Widget>[
          InlineValidationSlot(message: _passwordError),
          Align(
            alignment: Alignment.centerRight,
            child: Semantics(
              button: true,
              label: 'Forgot password',
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  animationDuration: useBlur ? null : Duration.zero,
                  splashFactory: useBlur ? null : NoSplash.splashFactory,
                ),
                onPressed: _isSubmitting
                    ? null
                    : () => showForgotPasswordSheet(
                          context,
                          initialEmail: _emailController.text,
                          reduceMotion: reduceMotion,
                        ),
                child: Text(
                  'Forgot password?',
                  style: TextStyle(
                    color: Colors.white.withValues(
                      alpha: _isSubmitting ? 0.42 : 0.85,
                    ),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
        if (_errorMessage != null) ...<Widget>[
          const SizedBox(height: 12),
          StatusBanner(
            icon: Icons.error_outline_rounded,
            color: EchoTheme.stormAlert,
            text: _errorMessage!,
          ),
        ],
        if (_infoMessage != null) ...<Widget>[
          const SizedBox(height: 12),
          StatusBanner(
            icon: Icons.check_circle_outline_rounded,
            color: EchoTheme.safeGreen,
            text: _infoMessage!,
          ),
        ],
        SizedBox(height: _isSignUp ? 18 : 6),
        Row(
          children: <Widget>[
            if (isRescuerStepTwo) ...<Widget>[
              Semantics(
                button: true,
                label: 'Back to step 1',
                child: PressScale(
                  enabled: !_isSubmitting && !reduceMotion,
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.transparent,
                        elevation: 0,
                        animationDuration: useBlur ? null : Duration.zero,
                        splashFactory:
                            useBlur ? null : NoSplash.splashFactory,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        side: BorderSide(
                          color: useBlur
                              ? Colors.white.withValues(alpha: 0.22)
                              : EchoTheme.oledBorder,
                          width: 0.8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      onPressed: _isSubmitting
                          ? null
                          : () => setState(() {
                                _signUpStep = 0;
                                _errorMessage = null;
                              }),
                      child: const Text(
                        'Back',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Semantics(
                button: true,
                label: primaryLabel,
                child: PressScale(
                  enabled: !_isSubmitting && !reduceMotion,
                  child: SizedBox(
                    height: 48,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        disabledBackgroundColor:
                            Colors.white.withValues(alpha: 0.72),
                        foregroundColor: const Color(0xFF0B0E11),
                        elevation: 0,
                        animationDuration: useBlur ? null : Duration.zero,
                        splashFactory:
                            useBlur ? null : NoSplash.splashFactory,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      onPressed: _isSubmitting ? null : _submit,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF0B0E11),
                              ),
                            )
                          : Text(
                              primaryLabel,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (!_isSignUp) ...<Widget>[
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: Divider(
                  height: 1,
                  thickness: 0.6,
                  color: Colors.white.withValues(alpha: 0.16),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  'or',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.68),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              Expanded(
                child: Divider(
                  height: 1,
                  thickness: 0.6,
                  color: Colors.white.withValues(alpha: 0.16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Semantics(
            button: true,
            label: 'Continue with Google',
            child: PressScale(
              enabled: !_isSubmitting && !reduceMotion,
              child: SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    disabledForegroundColor:
                        Colors.white.withValues(alpha: 0.45),
                    backgroundColor:
                        Colors.white.withValues(alpha: useBlur ? 0.06 : 0.0),
                    elevation: 0,
                    animationDuration: useBlur ? null : Duration.zero,
                    splashFactory: useBlur ? null : NoSplash.splashFactory,
                    side: BorderSide(
                      color: useBlur
                          ? Colors.white.withValues(alpha: 0.22)
                          : EchoTheme.oledBorder,
                      width: 0.8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(
                    Icons.g_mobiledata_rounded,
                    size: 22,
                    color: Colors.white,
                  ),
                  label: const Text(
                    'Continue with Google',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  onPressed: _isSubmitting ? null : _handleGoogleSignIn,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            button: true,
            label: 'Sign in with Email 6-digit code',
            child: PressScale(
              enabled: !_isSubmitting && !reduceMotion,
              child: SizedBox(
                height: 44,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    disabledForegroundColor:
                        Colors.white.withValues(alpha: 0.45),
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    animationDuration: useBlur ? null : Duration.zero,
                    splashFactory: useBlur ? null : NoSplash.splashFactory,
                    side: BorderSide(
                      color: useBlur
                          ? Colors.white.withValues(alpha: 0.18)
                          : EchoTheme.oledBorder,
                      width: 0.8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: Icon(
                    Icons.pin_outlined,
                    size: 17,
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                  label: const Text(
                    'Email 6-digit code',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  onPressed: _isSubmitting
                      ? null
                      : () => showEmailOtpSheet(
                            context,
                            initialEmail: _emailController.text,
                            reduceMotion: reduceMotion,
                          ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Semantics(
              button: true,
              label: 'New to EchoGrid? Sign up',
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  animationDuration: useBlur ? null : Duration.zero,
                  splashFactory: useBlur ? null : NoSplash.splashFactory,
                ),
                onPressed: _isSubmitting ? null : () => _toggleMode(true),
                child: RichText(
                  text: TextSpan(
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 13,
                    ),
                    children: const <InlineSpan>[
                      TextSpan(text: 'New to EchoGrid? '),
                      TextSpan(
                        text: 'Sign up',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
