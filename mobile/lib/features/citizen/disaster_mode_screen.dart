import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../providers/app_state_provider.dart';
import '../../providers/citizen_provider.dart';
import '../../services/sms_service.dart';
import 'widgets/dot_matrix_text.dart';

/// Pure #000000 OLED black emergency console with zero heavy animations.
/// Uses dot-matrix telemetry and hairline obsidian borders matching Image 1.
class DisasterModeScreen extends StatefulWidget {
  const DisasterModeScreen({super.key});

  @override
  State<DisasterModeScreen> createState() => _DisasterModeScreenState();
}

class _DisasterModeScreenState extends State<DisasterModeScreen> {
  int _activeSubTab = 0; // 0 = SOS, 1 = Needs
  bool _holdingSos = false;

  Future<void> _dial(BuildContext context, EmergencyContact contact) async {
    final bool ok = await SmsService.dialEmergencyNumber(contact.number);
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open dialer for ${contact.number}'),
          backgroundColor: EchoTheme.oledCard,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStateProvider appState = context.watch<AppStateProvider>();
    final CitizenProvider citizen = context.watch<CitizenProvider>();

    return ColoredBox(
      color: EchoTheme.oledBlack,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
        children: <Widget>[
          // Status strip: Battery % + Connection Pill
          Row(
            children: <Widget>[
              _OledPill(
                icon: appState.isLowPower
                    ? Icons.battery_alert_rounded
                    : Icons.battery_charging_full_rounded,
                label: appState.isCriticalBattery
                    ? '${appState.batteryPct}% LAST GASP'
                    : '${appState.batteryPct}%${appState.isLowPower ? " LOW PWR" : ""}',
                color: appState.isLowPower
                    ? EchoTheme.sosRed
                    : EchoTheme.safeGreen,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: _OledPill(
                  icon: Icons.wifi_off_rounded,
                  label: 'Offline Vault · Mesh M2',
                  color: EchoTheme.stormAmber,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Warnings Strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF140606),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: EchoTheme.sosRed.withValues(alpha: 0.7)),
            ),
            child: Text(
              appState.isCriticalBattery
                  ? 'CRITICAL BATTERY (<5%): Last-gasp SOS flag armed.'
                  : appState.isLowPower
                      ? 'BATTERY GUARD (<15%): Animations & map tiles paused.'
                      : 'DISASTER CONSOLE: OLED #000000 power-saver active.',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Sub-tab switch: SOS | Needs
          Row(
            children: <Widget>[
              Expanded(
                child: _ConsoleTabButton(
                  label: 'SOS BEACON',
                  selected: _activeSubTab == 0,
                  accent: EchoTheme.sosRed,
                  onTap: () => setState(() => _activeSubTab = 0),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ConsoleTabButton(
                  label: 'NEEDS (WATER/FOOD/MEDS)',
                  selected: _activeSubTab == 1,
                  accent: EchoTheme.stormAmber,
                  onTap: () => setState(() => _activeSubTab = 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_activeSubTab == 0) ...<Widget>[
            // Quick Floor & Headcount selector chips
            _QuickChipsRow(
              label: 'FLOOR',
              values: const <int>[0, 1, 2, 3, 4],
              selected: citizen.quickFloor,
              prefix: 'F',
              onSelected: citizen.setQuickFloor,
            ),
            const SizedBox(height: 10),
            _QuickChipsRow(
              label: 'PEOPLE',
              values: const <int>[1, 2, 3, 4, 6],
              selected: citizen.quickHeadcount,
              suffix: 'P',
              onSelected: citizen.setQuickHeadcount,
            ),
            const SizedBox(height: 20),

            // Hold-to-SOS button (zero animations, dot-matrix readout)
            Center(
              child: GestureDetector(
                onLongPressStart: (_) => setState(() => _holdingSos = true),
                onLongPressEnd: (_) {
                  setState(() => _holdingSos = false);
                  citizen.triggerLocalSosPreview();
                },
                onLongPressCancel: () => setState(() => _holdingSos = false),
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Press & hold SOS button to queue packet.'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                child: Container(
                  width: 204,
                  height: 204,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _holdingSos
                        ? const Color(0xFF7F1D1D)
                        : const Color(0xFF140505),
                    border: Border.all(
                      color: EchoTheme.sosRed,
                      width: _holdingSos ? 7 : 4,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      const Icon(Icons.sos_rounded,
                          color: Colors.white, size: 46),
                      const SizedBox(height: 6),
                      DotMatrixText(
                        'F${citizen.quickFloor}-${citizen.quickHeadcount}P',
                        dotSize: 3.1,
                        spacing: 1.1,
                        charSpacing: 4,
                        color: Colors.white,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _holdingSos ? 'RELEASING...' : 'HOLD TO SOS',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 3-step Delivery Tracker
            _DeliveryTrackerCard(
              step: citizen.deliveryStep,
              markedSafe: citizen.markedSafe,
              onAdvancePreview: citizen.deliveryStep == SosDeliveryStep.idle ||
                      citizen.deliveryStep == SosDeliveryStep.controlConfirmed
                  ? null
                  : citizen.advanceDeliveryStepPreview,
            ),
            const SizedBox(height: 12),

            // I'm Safe button
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: EchoTheme.safeGreen,
                side: const BorderSide(color: EchoTheme.safeGreen, width: 1.4),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: citizen.markSafe,
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: const Text(
                "I'M SAFE — STAND DOWN",
                style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.6),
              ),
            ),
          ] else ...<Widget>[
            _NeedsPanel(citizen: citizen),
          ],

          const SizedBox(height: 20),

          // 1-tap Emergency Calls strip
          const Text(
            '1-TAP EMERGENCY CALLS',
            style: TextStyle(
              color: Color(0xFF8B929E),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.35,
            children: AppConstants.emergencyContacts
                .map(
                  (EmergencyContact c) => OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: EchoTheme.oledCard,
                      side: const BorderSide(color: EchoTheme.oledBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                    ),
                    onPressed: () => _dial(context, c),
                    child: Row(
                      children: <Widget>[
                        const Icon(Icons.call_rounded,
                            color: EchoTheme.sosRed, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                c.number,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                c.label,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF8B929E),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _OledPill extends StatelessWidget {
  const _OledPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: EchoTheme.oledCard,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.75)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsoleTabButton extends StatelessWidget {
  const _ConsoleTabButton({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.18) : EchoTheme.oledCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? accent : EchoTheme.oledBorder),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white60,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }
}

class _QuickChipsRow extends StatelessWidget {
  const _QuickChipsRow({
    required this.label,
    required this.values,
    required this.selected,
    required this.onSelected,
    this.prefix = '',
    this.suffix = '',
  });

  final String label;
  final List<int> values;
  final int selected;
  final ValueChanged<int> onSelected;
  final String prefix;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        SizedBox(
          width: 58,
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF8B929E),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ),
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            children: values.map((int v) {
              final bool isSel = v == selected;
              return InkWell(
                onTap: () => onSelected(v),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSel ? EchoTheme.sosRed : EchoTheme.oledCard,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSel ? EchoTheme.sosRed : EchoTheme.oledBorder,
                    ),
                  ),
                  child: Text(
                    '$prefix$v$suffix',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _DeliveryTrackerCard extends StatelessWidget {
  const _DeliveryTrackerCard({
    required this.step,
    required this.markedSafe,
    this.onAdvancePreview,
  });

  final SosDeliveryStep step;
  final bool markedSafe;
  final VoidCallback? onAdvancePreview;

  @override
  Widget build(BuildContext context) {
    final int activeIndex = switch (step) {
      SosDeliveryStep.idle => -1,
      SosDeliveryStep.queuedLocal => 0,
      SosDeliveryStep.meshRelayed => 1,
      SosDeliveryStep.controlConfirmed => 2,
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: EchoTheme.oledCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EchoTheme.oledBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                markedSafe ? 'STATUS: MARKED SAFE' : '3-STEP DELIVERY TRACKER',
                style: TextStyle(
                  color: markedSafe
                      ? EchoTheme.safeGreen
                      : const Color(0xFF8B929E),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                ),
              ),
              const Spacer(),
              if (onAdvancePreview != null)
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: EchoTheme.stormAmber,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: onAdvancePreview,
                  child: const Text('Sim Next', style: TextStyle(fontSize: 11)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              _TrackerStepNode(
                label: '1. Local Queue',
                done: activeIndex >= 0,
              ),
              _TrackerLine(active: activeIndex >= 1),
              _TrackerStepNode(
                label: '2. Mesh Relay',
                done: activeIndex >= 1,
              ),
              _TrackerLine(active: activeIndex >= 2),
              _TrackerStepNode(
                label: '3. Confirmed',
                done: activeIndex >= 2,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrackerStepNode extends StatelessWidget {
  const _TrackerStepNode({required this.label, required this.done});

  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final Color c = done ? EchoTheme.safeGreen : Colors.white38;
    return Column(
      children: <Widget>[
        Icon(
          done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 18,
          color: c,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _TrackerLine extends StatelessWidget {
  const _TrackerLine({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 16),
        color: active ? EchoTheme.safeGreen : EchoTheme.oledBorder,
      ),
    );
  }
}

class _NeedsPanel extends StatelessWidget {
  const _NeedsPanel({required this.citizen});

  final CitizenProvider citizen;

  @override
  Widget build(BuildContext context) {
    final Map<String, IconData> icons = <String, IconData>{
      'Water': Icons.water_drop_rounded,
      'Food': Icons.restaurant_rounded,
      'Meds': Icons.medication_rounded,
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: EchoTheme.oledCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EchoTheme.oledBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'SELECT ESSENTIAL NEEDS',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pre-tags your offline SOS packet (synced in Milestone 2).',
            style: TextStyle(color: Color(0xFF8B929E), fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            children: AppConstants.supplyOptions.map((String item) {
              final bool selected = citizen.requestedSupplies.contains(item);
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: InkWell(
                    onTap: () => citizen.toggleSupplyNeed(item),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      decoration: BoxDecoration(
                        color: selected
                            ? EchoTheme.stormAmber.withValues(alpha: 0.22)
                            : EchoTheme.oledBlack,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? EchoTheme.stormAmber
                              : EchoTheme.oledBorder,
                        ),
                      ),
                      child: Column(
                        children: <Widget>[
                          Icon(
                            icons[item] ?? Icons.inventory_2_rounded,
                            color: selected
                                ? EchoTheme.stormAmber
                                : Colors.white70,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item,
                            style: TextStyle(
                              color: selected ? Colors.white : Colors.white70,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
