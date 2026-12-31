import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/widgets/demo_switcher_bar.dart';
import '../../services/supabase_service.dart';
import 'border_glow.dart';

class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key, required this.useBlur});

  final bool useBlur;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
      child: Row(
        children: <Widget>[
          const Icon(Icons.shield_rounded, color: Colors.white, size: 20),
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
    );
  }
}

class SosEscapeFooter extends StatelessWidget {
  const SosEscapeFooter({
    super.key,
    required this.reduceMotion,
    required this.onContinueOffline,
  });

  final bool reduceMotion;
  final VoidCallback onContinueOffline;

  @override
  Widget build(BuildContext context) {
    final bool useBlur = !reduceMotion;
    final Widget buttonBody = Container(
      height: 50,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: useBlur
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  const Color(0xFFFF3B30).withValues(alpha: 0.48),
                  const Color(0xFFDC2626).withValues(alpha: 0.36),
                  const Color(0xFF7F1D1D).withValues(alpha: 0.52),
                ],
              )
            : null,
        color: useBlur ? null : const Color(0xFF280507),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          if (useBlur)
            Positioned(
              top: 0,
              left: 20,
              right: 20,
              child: IgnorePointer(
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: <Color>[
                        Colors.white.withValues(alpha: 0.0),
                        Colors.white.withValues(alpha: 0.36),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(30),
              splashFactory: useBlur ? null : NoSplash.splashFactory,
              onTap: onContinueOffline,
              child: SizedBox(
                height: 50,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'SOS',
                        style: TextStyle(
                          color: Color(0xFFB91C1C),
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'Continue Offline / SOS',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.25,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          button: true,
          label: 'Continue Offline and open Disaster SOS Mode',
          child: PressScale(
            enabled: !reduceMotion,
            child: BorderGlow(
              borderRadius: 30,
              borderWidth: 1.35,
              coneSpread: 0.25,
              glowRadius: 18,
              reduceMotion: reduceMotion,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: useBlur
                    ? BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: buttonBody,
                      )
                    : buttonBody,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        ValueListenableBuilder<bool>(
          valueListenable: SupabaseService.initializedNotifier,
          builder: (_, bool ready, _) {
            return Text(
              ready
                  ? 'Emergency SOS always works offline without an account.'
                  : 'Connecting to auth service… SOS stays ready offline.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontSize: 11,
              ),
            );
          },
        ),
      ],
    );
  }
}

class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.enabled,
    required this.child,
  });

  final bool enabled;
  final Widget child;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

class AtmosphericHaloBackdrop extends StatelessWidget {
  const AtmosphericHaloBackdrop({super.key, required this.accentColor});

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

class FrostedAuthCard extends StatelessWidget {
  const FrostedAuthCard({
    super.key,
    required this.useBlur,
    required this.child,
    this.solidLayered = false,
  });

  final bool useBlur;
  final bool solidLayered;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bool applyLayeredDepth = useBlur && solidLayered;
    final Widget body = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: useBlur
            ? const Color(0xFF0A0D12)
                .withValues(alpha: solidLayered ? 0.64 : 0.44)
            : EchoTheme.oledCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: useBlur
              ? Colors.white.withValues(alpha: solidLayered ? 0.22 : 0.20)
              : EchoTheme.oledBorder,
          width: 0.8,
        ),
      ),
      child: child,
    );

    final Widget innerCard = ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: useBlur
          ? Stack(
              children: <Widget>[
                BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: body,
                ),
                if (applyLayeredDepth)
                  Positioned(
                    top: 0,
                    left: 16,
                    right: 16,
                    child: IgnorePointer(
                      child: Container(
                        height: 1,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: <Color>[
                              Colors.white.withValues(alpha: 0.0),
                              Colors.white.withValues(alpha: 0.26),
                              Colors.white.withValues(alpha: 0.26),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                            stops: const <double>[0.0, 0.2, 0.8, 1.0],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            )
          : body,
    );

    if (!applyLayeredDepth) return innerCard;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.44),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: innerCard,
    );
  }
}

class SegmentedToggle extends StatelessWidget {
  const SegmentedToggle({
    super.key,
    required this.leftLabel,
    required this.rightLabel,
    required this.rightSelected,
    required this.accentColor,
    required this.onChanged,
    this.useBlur = true,
    this.enabled = true,
  });

  final String leftLabel;
  final String rightLabel;
  final bool rightSelected;
  final Color accentColor;
  final ValueChanged<bool> onChanged;
  final bool useBlur;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final Duration duration =
        useBlur ? const Duration(milliseconds: 250) : Duration.zero;
    final bool isLightFill = accentColor == Colors.white;

    return GestureDetector(
      onHorizontalDragEnd: enabled
          ? (DragEndDetails details) {
              final double vx = details.primaryVelocity ?? 0;
              if (vx > 120 && rightSelected) {
                onChanged(false);
              } else if (vx < -120 && !rightSelected) {
                onChanged(true);
              }
            }
          : null,
      child: Container(
        height: 46,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.14),
            width: 0.8,
          ),
        ),
        child: Stack(
          children: <Widget>[
            AnimatedAlign(
              duration: duration,
              curve: Curves.easeOutCubic,
              alignment:
                  rightSelected ? Alignment.centerRight : Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: 0.5,
                heightFactor: 1.0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: isLightFill
                        ? Colors.white
                        : accentColor.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(26),
                    border: !isLightFill
                        ? Border.all(color: accentColor, width: 0.8)
                        : null,
                  ),
                ),
              ),
            ),
            Row(
              children: <Widget>[
                Expanded(
                  child: _SegmentItem(
                    label: leftLabel,
                    selected: !rightSelected,
                    isLightFill: isLightFill,
                    duration: duration,
                    useBlur: useBlur,
                    onTap: enabled ? () => onChanged(false) : null,
                  ),
                ),
                Expanded(
                  child: _SegmentItem(
                    label: rightLabel,
                    selected: rightSelected,
                    isLightFill: isLightFill,
                    duration: duration,
                    useBlur: useBlur,
                    onTap: enabled ? () => onChanged(true) : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentItem extends StatelessWidget {
  const _SegmentItem({
    required this.label,
    required this.selected,
    required this.isLightFill,
    required this.duration,
    required this.onTap,
    this.useBlur = true,
  });

  final String label;
  final bool selected;
  final bool isLightFill;
  final Duration duration;
  final VoidCallback? onTap;
  final bool useBlur;

  @override
  Widget build(BuildContext context) {
    final Color textColor = (selected && isLightFill)
        ? const Color(0xFF0B0E11)
        : (selected ? Colors.white : Colors.white.withValues(alpha: 0.72));

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          splashFactory: useBlur ? null : NoSplash.splashFactory,
          onTap: onTap,
          child: Center(
            child: AnimatedDefaultTextStyle(
              duration: duration,
              curve: Curves.easeOutCubic,
              style: TextStyle(
                color: textColor,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
              child: Text(label),
            ),
          ),
        ),
      ),
    );
  }
}

class FieldKicker extends StatelessWidget {
  const FieldKicker(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.68),
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
      ),
    );
  }
}

class InlineValidationSlot extends StatelessWidget {
  const InlineValidationSlot({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      child: message == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(left: 4, top: 4),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 12,
                    color: EchoTheme.stormAlert,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      message!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: EchoTheme.stormAlert,
                        fontSize: 11,
                        height: 1.15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class AuthField extends StatelessWidget {
  const AuthField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.hasError = false,
    this.enabled = true,
    this.suffixIcon,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final bool hasError;
  final bool enabled;
  final Widget? suffixIcon;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  Widget build(BuildContext context) {
    final Color idleBorder = hasError
        ? EchoTheme.stormAlert
        : Colors.white.withValues(alpha: 0.16);
    final Color focusBorder = hasError ? EchoTheme.stormAlert : Colors.white;
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      obscureText: obscureText,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: Colors.white.withValues(alpha: 0.72),
          fontSize: 13,
        ),
        prefixIcon: Icon(
          icon,
          size: 19,
          color: Colors.white.withValues(alpha: 0.72),
        ),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.06),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: idleBorder,
            width: hasError ? 0.9 : 0.8,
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
          borderSide: BorderSide(
            color: focusBorder,
            width: hasError ? 1.1 : 1.0,
          ),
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

class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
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

/// Offline-safe official multicolor Google "G" logo rendered with CustomPainter.
class GoogleLogo extends StatelessWidget {
  const GoogleLogo({super.key, this.size = 19});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Offset center = Offset(w / 2, h / 2);
    final double strokeWidth = w * 0.20;
    final Rect arcRect = Rect.fromCircle(
      center: center,
      radius: (w - strokeWidth) / 2,
    );

    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    // Red top arc
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(arcRect, -2.55, 1.95, false, paint);

    // Yellow left arc
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(arcRect, 2.55, 1.18, false, paint);

    // Green bottom arc
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(arcRect, 0.72, 1.83, false, paint);

    // Blue right arc
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(arcRect, -0.08, 0.86, false, paint);

    // Blue horizontal crossbar
    final Paint barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTRB(
        w * 0.50,
        h * 0.41,
        w * 0.96,
        h * 0.59,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
