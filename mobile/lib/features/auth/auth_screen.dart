import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/widgets/demo_switcher_bar.dart';
import '../../providers/app_state_provider.dart';
import '../../services/supabase_service.dart';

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
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  UserRole _selectedRole = UserRole.citizen;
  String? _errorMessage;
  String? _infoMessage;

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
    });

    if (!(_formKey.currentState?.validate() ?? false)) return;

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
    if (_isSignUp == signUp) return;
    setState(() {
      _isSignUp = signUp;
      _errorMessage = null;
      _infoMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppStateProvider appState = context.watch<AppStateProvider>();
    final bool useBlur = !appState.shouldDisableAnimations;
    final bool isRescuerMode = _isSignUp && _selectedRole == UserRole.rescuer;
    final Color accentColor =
        isRescuerMode ? EchoTheme.tacticalAmber : const Color(0xFF34D399);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: useBlur ? EchoTheme.obsidianBg : EchoTheme.oledBlack,
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (useBlur)
              _AtmosphericHaloBackdrop(accentColor: accentColor),
            SafeArea(
              child: Column(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          Icons.shield_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          AppConstants.appName,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const Spacer(),
                        DemoSwitcherPill(onDarkGlass: useBlur),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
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
                                  color: Colors.white.withValues(alpha: 0.72),
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 20),
                              _FrostedCard(
                                useBlur: useBlur,
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: <Widget>[
                                      _SegmentedToggle(
                                        leftLabel: 'Sign In',
                                        rightLabel: 'Sign Up',
                                        rightSelected: _isSignUp,
                                        accentColor: Colors.white,
                                        onChanged: _toggleMode,
                                      ),
                                      if (_isSignUp) ...<Widget>[
                                        const SizedBox(height: 16),
                                        const _FieldKicker('ACCOUNT TYPE'),
                                        const SizedBox(height: 8),
                                        _SegmentedToggle(
                                          leftLabel: 'Citizen',
                                          rightLabel: 'Rescue Team',
                                          rightSelected:
                                              _selectedRole == UserRole.rescuer,
                                          accentColor: accentColor,
                                          onChanged: (bool isRescuer) {
                                            setState(() {
                                              _selectedRole = isRescuer
                                                  ? UserRole.rescuer
                                                  : UserRole.citizen;
                                            });
                                          },
                                        ),
                                        const SizedBox(height: 14),
                                        _AuthField(
                                          controller: _fullNameController,
                                          label: 'Full name',
                                          icon: Icons.person_outline_rounded,
                                          textInputAction: TextInputAction.next,
                                          validator: (String? v) =>
                                              (v == null || v.trim().isEmpty)
                                                  ? 'Enter your full name'
                                                  : null,
                                        ),
                                        if (isRescuerMode) ...<Widget>[
                                          const SizedBox(height: 12),
                                          _AuthField(
                                            controller: _orgNameController,
                                            label: 'Organization',
                                            icon: Icons.apartment_rounded,
                                            textInputAction:
                                                TextInputAction.next,
                                            validator: (String? v) =>
                                                (v == null || v.trim().isEmpty)
                                                    ? 'Enter your organization'
                                                    : null,
                                          ),
                                          const SizedBox(height: 12),
                                          _AuthField(
                                            controller: _teamCodeController,
                                            label: 'Team code (optional)',
                                            icon: Icons.badge_outlined,
                                            textInputAction:
                                                TextInputAction.next,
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
                                                    color: Colors.white
                                                        .withValues(
                                                            alpha: 0.68),
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ],
                                      const SizedBox(height: 14),
                                      _AuthField(
                                        controller: _emailController,
                                        label: 'Email',
                                        icon: Icons.mail_outline_rounded,
                                        keyboardType:
                                            TextInputType.emailAddress,
                                        textInputAction: TextInputAction.next,
                                        validator: (String? v) {
                                          final String value = v?.trim() ?? '';
                                          if (value.isEmpty ||
                                              !value.contains('@')) {
                                            return 'Enter a valid email address';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 12),
                                      _AuthField(
                                        controller: _passwordController,
                                        label: 'Password',
                                        icon: Icons.lock_outline_rounded,
                                        obscureText: _obscurePassword,
                                        textInputAction: TextInputAction.done,
                                        onFieldSubmitted: (_) => _submit(),
                                        suffixIcon: IconButton(
                                          tooltip: _obscurePassword
                                              ? 'Show password'
                                              : 'Hide password',
                                          icon: Icon(
                                            _obscurePassword
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                            size: 19,
                                            color: Colors.white
                                                .withValues(alpha: 0.7),
                                          ),
                                          onPressed: () => setState(() =>
                                              _obscurePassword =
                                                  !_obscurePassword),
                                        ),
                                        validator: (String? v) {
                                          if (v == null || v.length < 6) {
                                            return 'Password must be at least 6 characters';
                                          }
                                          return null;
                                        },
                                      ),
                                      if (_errorMessage != null) ...<Widget>[
                                        const SizedBox(height: 12),
                                        _StatusBanner(
                                          icon: Icons.error_outline_rounded,
                                          color: EchoTheme.stormAlert,
                                          text: _errorMessage!,
                                        ),
                                      ],
                                      if (_infoMessage != null) ...<Widget>[
                                        const SizedBox(height: 12),
                                        _StatusBanner(
                                          icon: Icons
                                              .check_circle_outline_rounded,
                                          color: EchoTheme.safeGreen,
                                          text: _infoMessage!,
                                        ),
                                      ],
                                      const SizedBox(height: 18),
                                      Semantics(
                                        button: true,
                                        label: _isSignUp
                                            ? 'Create Account'
                                            : 'Sign In',
                                        child: SizedBox(
                                          height: 48,
                                          child: FilledButton(
                                            style: FilledButton.styleFrom(
                                              backgroundColor: Colors.white,
                                              foregroundColor:
                                                  const Color(0xFF0B0E11),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(30),
                                              ),
                                            ),
                                            onPressed:
                                                _isSubmitting ? null : _submit,
                                            child: _isSubmitting
                                                ? const SizedBox(
                                                    width: 18,
                                                    height: 18,
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: Color(0xFF0B0E11),
                                                    ),
                                                  )
                                                : Text(
                                                    _isSignUp
                                                        ? 'Create Account'
                                                        : 'Sign In',
                                                    style: const TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Semantics(
                                button: true,
                                label:
                                    'Continue Offline and open Disaster SOS Mode',
                                child: SizedBox(
                                  height: 48,
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      backgroundColor: EchoTheme.sosRed
                                          .withValues(alpha: 0.14),
                                      side: BorderSide(
                                        color: EchoTheme.sosRed
                                            .withValues(alpha: 0.65),
                                        width: 0.9,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(30),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.sos_rounded,
                                      color: EchoTheme.sosRed,
                                      size: 20,
                                    ),
                                    label: const Text(
                                      'Continue Offline / SOS',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                    onPressed: () => appState.continueOffline(
                                      enterDisasterMode: true,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              ValueListenableBuilder<bool>(
                                valueListenable:
                                    SupabaseService.initializedNotifier,
                                builder: (_, bool ready, _) {
                                  return Text(
                                    ready
                                        ? 'Emergency SOS always works offline without an account.'
                                        : 'Connecting to auth service… SOS stays ready offline.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.54),
                                      fontSize: 11,
                                    ),
                                  );
                                },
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
}

class _AtmosphericHaloBackdrop extends StatelessWidget {
  const _AtmosphericHaloBackdrop({required this.accentColor});

  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: EchoTheme.obsidianBg,
        gradient: RadialGradient(
          center: const Alignment(0, -0.75),
          radius: 1.15,
          colors: <Color>[
            accentColor.withValues(alpha: 0.20),
            EchoTheme.calmPrimary.withValues(alpha: 0.08),
            EchoTheme.obsidianBg,
          ],
        ),
      ),
    );
  }
}

class _FrostedCard extends StatelessWidget {
  const _FrostedCard({required this.useBlur, required this.child});

  final bool useBlur;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Widget body = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: useBlur
            ? const Color(0xFF0A0D12).withValues(alpha: 0.44)
            : EchoTheme.oledCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: useBlur
              ? Colors.white.withValues(alpha: 0.20)
              : EchoTheme.oledBorder,
          width: 0.8,
        ),
      ),
      child: child,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: useBlur
          ? BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: body,
            )
          : body,
    );
  }
}

class _SegmentedToggle extends StatelessWidget {
  const _SegmentedToggle({
    required this.leftLabel,
    required this.rightLabel,
    required this.rightSelected,
    required this.accentColor,
    required this.onChanged,
  });

  final String leftLabel;
  final String rightLabel;
  final bool rightSelected;
  final Color accentColor;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
          width: 0.8,
        ),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _SegmentItem(
              label: leftLabel,
              selected: !rightSelected,
              accentColor: accentColor,
              onTap: () => onChanged(false),
            ),
          ),
          Expanded(
            child: _SegmentItem(
              label: rightLabel,
              selected: rightSelected,
              accentColor: accentColor,
              onTap: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentItem extends StatelessWidget {
  const _SegmentItem({
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isLightFill = selected && accentColor == Colors.white;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected
                  ? (isLightFill
                      ? Colors.white
                      : accentColor.withValues(alpha: 0.22))
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(26),
              border: selected && !isLightFill
                  ? Border.all(color: accentColor, width: 0.8)
                  : null,
            ),
            child: Text(
              label,
              style: TextStyle(
                color: isLightFill
                    ? const Color(0xFF0B0E11)
                    : (selected
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.68)),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldKicker extends StatelessWidget {
  const _FieldKicker(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.6),
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
      ),
    );
  }
}

class _AuthField extends StatelessWidget {
  const _AuthField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.suffixIcon,
    this.validator,
    this.onFieldSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final Widget? suffixIcon;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      obscureText: obscureText,
      validator: validator,
      onFieldSubmitted: onFieldSubmitted,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: Colors.white.withValues(alpha: 0.65),
          fontSize: 13,
        ),
        prefixIcon: Icon(
          icon,
          size: 19,
          color: Colors.white.withValues(alpha: 0.68),
        ),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.06),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.16),
            width: 0.8,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.white, width: 1.0),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: EchoTheme.stormAlert, width: 0.9),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: EchoTheme.stormAlert, width: 1.1),
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.45), width: 0.8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
