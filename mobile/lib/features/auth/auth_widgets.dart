import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/widgets/demo_switcher_bar.dart';
import '../../services/supabase_service.dart';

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          button: true,
          label: 'Continue Offline and open Disaster SOS Mode',
          child: PressScale(
            enabled: !reduceMotion,
            child: SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: EchoTheme.sosRed.withValues(alpha: 0.14),
                  elevation: 0,
                  animationDuration: reduceMotion ? Duration.zero : null,
                  splashFactory: reduceMotion ? NoSplash.splashFactory : null,
                  side: BorderSide(
                    color: EchoTheme.sosRed.withValues(alpha: 0.65),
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
                onPressed: onContinueOffline,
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
                color: Colors.white.withValues(alpha: 0.68),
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
              useBlur: useBlur,
              onTap: enabled ? () => onChanged(false) : null,
            ),
          ),
          Expanded(
            child: _SegmentItem(
              label: rightLabel,
              selected: rightSelected,
              accentColor: accentColor,
              useBlur: useBlur,
              onTap: enabled ? () => onChanged(true) : null,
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
    this.useBlur = true,
  });

  final String label;
  final bool selected;
  final Color accentColor;
  final VoidCallback? onTap;
  final bool useBlur;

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
          splashFactory: useBlur ? null : NoSplash.splashFactory,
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
                        : Colors.white.withValues(alpha: 0.72)),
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

/// Compact React-Bits-inspired pill + progress bar step indicator for Rescue Team Sign Up.
class AuthStepIndicator extends StatelessWidget {
  const AuthStepIndicator({
    super.key,
    required this.currentStep,
    required this.steps,
    required this.accentColor,
    required this.reduceMotion,
    required this.useBlur,
  });

  final int currentStep;
  final List<String> steps;
  final Color accentColor;
  final bool reduceMotion;
  final bool useBlur;

  @override
  Widget build(BuildContext context) {
    final Duration duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 200);

    return Row(
      children: <Widget>[
        for (int i = 0; i < steps.length; i++) ...<Widget>[
          _StepPill(
            index: i + 1,
            label: steps[i],
            active: i == currentStep,
            completed: i < currentStep,
            accentColor: accentColor,
            duration: duration,
            useBlur: useBlur,
          ),
          if (i < steps.length - 1)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: Container(
                    height: 2,
                    color: Colors.white.withValues(alpha: 0.14),
                    alignment: Alignment.centerLeft,
                    child: AnimatedFractionallySizedBox(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      widthFactor: currentStep > i ? 1.0 : 0.0,
                      child: Container(height: 2, color: accentColor),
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

class _StepPill extends StatelessWidget {
  const _StepPill({
    required this.index,
    required this.label,
    required this.active,
    required this.completed,
    required this.accentColor,
    required this.duration,
    required this.useBlur,
  });

  final int index;
  final String label;
  final bool active;
  final bool completed;
  final Color accentColor;
  final Duration duration;
  final bool useBlur;

  @override
  Widget build(BuildContext context) {
    final bool highlighted = active || completed;
    return Semantics(
      label: 'Step $index: $label${completed ? ", completed" : active ? ", current" : ""}',
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: highlighted
              ? accentColor.withValues(alpha: useBlur ? 0.18 : 0.14)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: highlighted
                ? accentColor.withValues(alpha: 0.75)
                : (useBlur
                    ? Colors.white.withValues(alpha: 0.16)
                    : EchoTheme.oledBorder),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 18,
              height: 18,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: highlighted
                    ? accentColor
                    : Colors.white.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: completed
                  ? const Icon(
                      Icons.check_rounded,
                      size: 12,
                      color: Color(0xFF0B0E11),
                    )
                  : Text(
                      '$index',
                      style: TextStyle(
                        color: highlighted
                            ? const Color(0xFF0B0E11)
                            : Colors.white.withValues(alpha: 0.78),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: highlighted
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.68),
                fontSize: 11.5,
                fontWeight: highlighted ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
