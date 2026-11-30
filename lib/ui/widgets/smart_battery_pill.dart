import 'package:flutter/material.dart';
import '../../core/managers/smart_battery_rth_manager.dart';
import '../../core/models/drone_telemetry.dart';
import '../../core/theme/dji_theme.dart';

class SmartBatteryPill extends StatelessWidget {
  final DroneTelemetry telemetry;
  final BatteryRthAssessment assessment;
  final VoidCallback onTap;

  const SmartBatteryPill({
    super.key,
    required this.telemetry,
    required this.assessment,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color accent = switch (assessment.level) {
      BatteryRthLevel.safe => DjiTheme.greenSafe,
      BatteryRthLevel.warning => DjiTheme.amberWarn,
      BatteryRthLevel.critical => DjiTheme.redCritical,
    };

    final totalSec = assessment.totalRemainingSeconds.round().clamp(0, 5999);
    final mins = totalSec ~/ 60;
    final secs = totalSec % 60;
    final timeStr = "${mins.toString().padLeft(2, '0')}'${secs.toString().padLeft(2, '0')}\"";

    final batFraction = (telemetry.batteryPercent / 100.0).clamp(0.0, 1.0);
    final reqFraction = (assessment.requiredBatteryPercentForReturn / 100.0).clamp(0.0, 1.0);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: DjiTheme.hudPanel,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent.withValues(alpha: 0.7), width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${telemetry.batteryPercent.toStringAsFixed(0)}%',
                    style: DjiTheme.tabularMono.copyWith(fontSize: 11, color: accent),
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  timeStr,
                  style: DjiTheme.tabularMono.copyWith(fontSize: 11, color: accent),
                ),
                const SizedBox(width: 5),
                Text(
                  '${telemetry.batteryVoltage.toStringAsFixed(2)}V',
                  style: DjiTheme.tabularMono.copyWith(fontSize: 10, color: DjiTheme.textSecondary),
                ),
                const SizedBox(width: 4),
                Text(
                  'RTH:${assessment.requiredBatteryPercentForReturn.toStringAsFixed(0)}%',
                  style: DjiTheme.tabularMono.copyWith(
                    fontSize: 9.5,
                    color: assessment.level == BatteryRthLevel.safe
                        ? DjiTheme.djiCyan
                        : accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            SizedBox(
              width: 158,
              height: 4,
              child: LayoutBuilder(
                builder: (context, c) {
                  final w = c.maxWidth;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: w,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white12,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Container(
                        width: w * batFraction,
                        height: 4,
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      // Marcador da cota exigida para retornar (Distância + Altura)
                      Positioned(
                        left: (w * reqFraction - 1.5).clamp(0.0, w - 3),
                        top: -1.5,
                        child: Container(
                          width: 3,
                          height: 7,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(1.5),
                            boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 2)],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
