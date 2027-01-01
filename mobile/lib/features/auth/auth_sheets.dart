import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../services/supabase_service.dart';

/// Opens a single-field password reset modal sheet respecting Disaster / reduced-motion.
Future<void> showForgotPasswordSheet(
  BuildContext context, {
  required String initialEmail,
  required bool reduceMotion,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    sheetAnimationStyle:
        reduceMotion ? AnimationStyle.noAnimation : null,
    builder: (_) => _ForgotPasswordSheet(
      initialEmail: initialEmail,
      reduceMotion: reduceMotion,
    ),
  );
}

/// Opens a compact 2-step email 6-digit OTP sign-in modal sheet.
Future<void> showEmailOtpSheet(
  BuildContext context, {
  required String initialEmail,
  required bool reduceMotion,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    sheetAnimationStyle:
        reduceMotion ? AnimationStyle.noAnimation : null,
    builder: (_) => _EmailOtpSheet(
      initialEmail: initialEmail,
      reduceMotion: reduceMotion,
    ),
  );
}

String _friendlyError(Object error, {bool isOtpVerify = false}) {
  return SupabaseService.friendlyError(error, isOtpVerify: isOtpVerify);
}

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({
    required this.reduceMotion,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final bool reduceMotion;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final Widget surface = Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottomInset),
      decoration: BoxDecoration(
        color: reduceMotion
            ? EchoTheme.oledCard
            : const Color(0xFF0E1210).withValues(alpha: 0.90),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(
            color: reduceMotion
                ? EchoTheme.oledBorder
                : Colors.white.withValues(alpha: 0.22),
            width: 0.8,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.26),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: reduceMotion
          ? surface
          : BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: surface,
            ),
    );
  }
}

class _ForgotPasswordSheet extends StatefulWidget {
  const _ForgotPasswordSheet({
    required this.initialEmail,
    required this.reduceMotion,
  });

  final String initialEmail;
  final bool reduceMotion;

  @override
  State<_ForgotPasswordSheet> createState() => _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends State<_ForgotPasswordSheet> {
  late final TextEditingController _emailController =
      TextEditingController(text: widget.initialEmail.trim());
  bool _isSubmitting = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendReset() async {
    final String email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'Enter your email address');
      return;
    }
    if (!email.contains('@')) {
      setState(() => _error = 'Enter a valid email address');
      return;
    }
    setState(() {
      _error = null;
      _isSubmitting = true;
    });
    try {
      await SupabaseService.resetPasswordForEmail(email);
      if (mounted) setState(() => _sent = true);
    } catch (error) {
      if (mounted) {
        setState(() => _error = _friendlyError(error));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      reduceMotion: widget.reduceMotion,
      title: 'Reset password',
      subtitle:
          'Enter your email for a reset link. In an emergency or offline, close this sheet and tap SOS.',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _SheetField(
            controller: _emailController,
            label: 'Email',
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            enabled: !_sent,
            onSubmitted: (_) => _sendReset(),
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: 10),
            _SheetNotice(
              icon: Icons.error_outline_rounded,
              color: EchoTheme.stormAlert,
              text: _error!,
            ),
          ],
          if (_sent) ...<Widget>[
            const SizedBox(height: 10),
            const _SheetNotice(
              icon: Icons.check_circle_outline_rounded,
              color: EchoTheme.safeGreen,
              text: 'If an account exists for that email, a reset link was sent.',
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF0B0E11),
                elevation: 0,
                animationDuration:
                    widget.reduceMotion ? Duration.zero : null,
                splashFactory:
                    widget.reduceMotion ? NoSplash.splashFactory : null,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              onPressed: _isSubmitting
                  ? null
                  : (_sent ? () => Navigator.of(context).pop() : _sendReset),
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
                      _sent ? 'Done' : 'Send Reset Link',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmailOtpSheet extends StatefulWidget {
  const _EmailOtpSheet({
    required this.initialEmail,
    required this.reduceMotion,
  });

  final String initialEmail;
  final bool reduceMotion;

  @override
  State<_EmailOtpSheet> createState() => _EmailOtpSheetState();
}

class _EmailOtpSheetState extends State<_EmailOtpSheet> {
  late final TextEditingController _emailController =
      TextEditingController(text: widget.initialEmail.trim());
  final TextEditingController _codeController = TextEditingController();
  Timer? _resendTimer;
  int _resendCooldownSec = 0;
  bool _codeSent = false;
  bool _isSubmitting = false;
  bool _resentNotice = false;
  String? _error;

  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _resendTimer?.cancel();
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _resendTimer?.cancel();
    setState(() => _resendCooldownSec = 30);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCooldownSec <= 1) {
        timer.cancel();
        setState(() => _resendCooldownSec = 0);
      } else {
        setState(() => _resendCooldownSec -= 1);
      }
    });
  }

  Future<void> _sendCode({bool isResend = false}) async {
    final String email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'Enter your email address');
      return;
    }
    if (!_emailRegex.hasMatch(email)) {
      setState(() => _error = 'Enter a valid email address');
      return;
    }
    setState(() {
      _error = null;
      _resentNotice = false;
      _isSubmitting = true;
    });
    try {
      await SupabaseService.sendEmailOtp(email);
      if (mounted) {
        if (isResend) _codeController.clear();
        setState(() {
          _codeSent = true;
          _resentNotice = isResend;
        });
        _startCooldown();
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = _friendlyError(error));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _verifyCode() async {
    final String token = _codeController.text.trim();
    if (token.length != 6) {
      setState(() => _error = 'Enter the 6-digit code from your email');
      return;
    }
    setState(() {
      _error = null;
      _resentNotice = false;
      _isSubmitting = true;
    });
    try {
      await SupabaseService.verifyEmailOtp(
        email: _emailController.text,
        token: token,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        setState(() => _error = _friendlyError(error, isOtpVerify: true));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      reduceMotion: widget.reduceMotion,
      title: 'Email 6-digit code',
      subtitle: _codeSent
          ? 'Enter the 6-digit code sent to ${_emailController.text.trim()}.'
          : 'Sign in without a password — lighter for low connectivity.',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (!_codeSent)
            _SheetField(
              controller: _emailController,
              label: 'Email',
              icon: Icons.mail_outline_rounded,
              enabled: !_isSubmitting,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _sendCode(),
            )
          else ...<Widget>[
            _SheetField(
              controller: _codeController,
              label: '6-digit code',
              icon: Icons.password_rounded,
              enabled: !_isSubmitting,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
              ],
              onChanged: (_) {
                if (_error != null || _resentNotice) {
                  setState(() {
                    _error = null;
                    _resentNotice = false;
                  });
                }
              },
              onSubmitted: (_) => _verifyCode(),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                TextButton(
                  onPressed: (_isSubmitting || _resendCooldownSec > 0)
                      ? null
                      : () => _sendCode(isResend: true),
                  child: Text(
                    _resendCooldownSec > 0
                        ? 'Resend code (${_resendCooldownSec}s)'
                        : 'Resend code',
                    style: TextStyle(
                      color: Colors.white.withValues(
                        alpha: _resendCooldownSec > 0 ? 0.42 : 0.85,
                      ),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _isSubmitting
                      ? null
                      : () {
                          _resendTimer?.cancel();
                          setState(() {
                            _codeSent = false;
                            _resentNotice = false;
                            _resendCooldownSec = 0;
                            _codeController.clear();
                            _error = null;
                          });
                        },
                  child: Text(
                    'Use a different email',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (_resentNotice) ...<Widget>[
            const SizedBox(height: 10),
            const _SheetNotice(
              icon: Icons.check_circle_outline_rounded,
              color: EchoTheme.safeGreen,
              text: 'A new 6-digit code was sent to your email.',
            ),
          ],
          if (_error != null) ...<Widget>[
            const SizedBox(height: 10),
            _SheetNotice(
              icon: Icons.error_outline_rounded,
              color: EchoTheme.stormAlert,
              text: _error!,
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF0B0E11),
                elevation: 0,
                animationDuration:
                    widget.reduceMotion ? Duration.zero : null,
                splashFactory:
                    widget.reduceMotion ? NoSplash.splashFactory : null,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              onPressed: _isSubmitting
                  ? null
                  : (_codeSent ? _verifyCode : _sendCode),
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
                      _codeSent ? 'Verify & Sign In' : 'Send Code',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetField extends StatelessWidget {
  const _SheetField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.enabled = true,
    this.maxLength,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool enabled;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      maxLength: maxLength,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        counterText: '',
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
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.10),
            width: 0.8,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.white, width: 1.0),
        ),
      ),
    );
  }
}

class _SheetNotice extends StatelessWidget {
  const _SheetNotice({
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
