import 'dart:math' as math;
import '../models/drone_telemetry.dart';
import '../models/flight_settings.dart';

enum BatteryRthLevel { safe, warning, critical }

class BatteryRthAssessment {
  final double totalRemainingSeconds;
  final double returnRequiredSeconds;
  final double requiredBatteryPercentForReturn;
  final double reserveMarginPercent;
  final double climbMetersNeeded;
  final double descentMetersNeeded;
  final BatteryRthLevel level;
  final String statusTitle;
  final String statusDescription;

  const BatteryRthAssessment({
    required this.totalRemainingSeconds,
    required this.returnRequiredSeconds,
    required this.requiredBatteryPercentForReturn,
    required this.reserveMarginPercent,
    required this.climbMetersNeeded,
    required this.descentMetersNeeded,
    required this.level,
    required this.statusTitle,
    required this.statusDescription,
  });
}

/// Motor preditivo de Bateria × Distância × Altura.
///
/// Calcula em tempo real se a carga restante (e tensão 2S) é suficiente para:
/// 1) Subir da altura atual até a altitude segura de RTH (se estiver abaixo dela);
/// 2) Percorrer a distância horizontal D de volta até o Ponto Home;
/// 3) Descer de forma controlada e pousar;
/// 4) Manter margem de segurança contra vento contrário + reserva mínima de pouso.
class SmartBatteryRthManager {
  static const double defaultReturnCruiseSpeedMs = 6.2; // Velocidade média segura de retorno L900
  static const double defaultClimbSpeedMs = 2.2;
  static const double defaultDescentSpeedMs = 1.6;
  static const double baselineDrainPctPerSec = 0.088; // ~18-19 min de autonomia base 2S 2200mAh

  double _smoothedDrainPctPerSec = baselineDrainPctPerSec;

  BatteryRthAssessment evaluate({
    required DroneTelemetry telemetry,
    required FlightSettings settings,
  }) {
    // Suavização exponencial da taxa real de consumo medida em voo
    if (telemetry.inFlight && telemetry.liveDrainPercentPerSec > 0.02) {
      _smoothedDrainPctPerSec =
          _smoothedDrainPctPerSec * 0.85 + telemetry.liveDrainPercentPerSec * 0.15;
    }
    final drainRate = _smoothedDrainPctPerSec.clamp(0.055, 0.30);

    final double currentH = math.max(0.0, telemetry.altitudeMeters);
    final double currentD = math.max(0.0, telemetry.distanceToHomeMeters);
    final double targetRthAlt = settings.autoRthAltitudeMeters;

    // 1. Subida necessária caso o drone esteja mais baixo que a altitude de RTH (e longe do Home)
    final double climbNeeded = (currentD > 6.0 && currentH < targetRthAlt)
        ? (targetRthAlt - currentH)
        : 0.0;
    final double cruiseAlt = math.max(currentH, climbNeeded > 0 ? targetRthAlt : currentH);

    // 2. Tempo estimado de retorno (subida + cruzeiro horizontal + descida)
    final double climbTimeSec = climbNeeded / defaultClimbSpeedMs;
    final double cruiseTimeSec = currentD / defaultReturnCruiseSpeedMs;
    final double descentTimeSec = cruiseAlt / defaultDescentSpeedMs;

    // Margem de vento contrário (+25% sobre trajeto, mínimo 12s quando em voo)
    final double rawFlightReturnSec = climbTimeSec + cruiseTimeSec + descentTimeSec;
    final double windBufferSec = telemetry.inFlight ? math.max(12.0, rawFlightReturnSec * 0.25) : 0.0;
    final double totalReturnSeconds = rawFlightReturnSec + windBufferSec;

    // 3. Porcentagem de bateria exigida para retornar + reserva mínima configurada
    final double returnFlightBatteryPct = totalReturnSeconds * drainRate;
    final double requiredPct =
        (returnFlightBatteryPct + settings.rthSafetyReservePercent).clamp(settings.rthSafetyReservePercent, 98.0);

    // Tempo total restante estimado até zerar a reserva mínima
    final double usablePct = math.max(0.0, telemetry.batteryPercent - 5.0);
    final double totalRemainingSeconds = usablePct / drainRate;

    // Margem líquida além do necessário para voltar com segurança
    final double marginPct = telemetry.batteryPercent - requiredPct;

    // Verificação complementar de queda crítica de tensão da bateria 2S (7.4V)
    final bool voltageCritical = telemetry.batteryVoltage > 1.0 && telemetry.batteryVoltage <= 6.95;
    final bool voltageLow = telemetry.batteryVoltage > 1.0 && telemetry.batteryVoltage <= 7.18;

    BatteryRthLevel level;
    String title;
    String desc;

    if (!telemetry.inFlight && currentD < 3.0) {
      if (telemetry.batteryPercent <= settings.rthSafetyReservePercent + 5.0) {
        level = BatteryRthLevel.warning;
        title = 'Bateria baixa para decolar';
        desc = 'Recarregue a bateria 2S (${telemetry.batteryVoltage.toStringAsFixed(2)}V) antes de iniciar novo voo.';
      } else {
        level = BatteryRthLevel.safe;
        title = 'Pronto para voo';
        desc = 'Reserva RTH configurada em ${settings.rthSafetyReservePercent.toStringAsFixed(0)}%.';
      }
    } else if (marginPct <= 0.0 || voltageCritical) {
      level = BatteryRthLevel.critical;
      title = 'Retorno Imediato Necessário';
      desc =
          'Distância ${currentD.toStringAsFixed(0)}m + Altura ${currentH.toStringAsFixed(0)}m exigem ${requiredPct.toStringAsFixed(0)}% para voltar com segurança.';
    } else if (marginPct <= 8.5 || voltageLow) {
      level = BatteryRthLevel.warning;
      title = 'No Limite de Alcance RTH';
      desc =
          'Restam apenas +${marginPct.toStringAsFixed(1)}% de folga além dos ${requiredPct.toStringAsFixed(0)}% exigidos para retorno.';
    } else {
      level = BatteryRthLevel.safe;
      title = 'Energia Saudável para Retorno';
      desc =
          'Retorno estimado em ${_formatDuration(totalReturnSeconds)} (${requiredPct.toStringAsFixed(0)}%). Folga segura de +${marginPct.toStringAsFixed(0)}%.';
    }

    return BatteryRthAssessment(
      totalRemainingSeconds: totalRemainingSeconds,
      returnRequiredSeconds: totalReturnSeconds,
      requiredBatteryPercentForReturn: requiredPct,
      reserveMarginPercent: marginPct,
      climbMetersNeeded: climbNeeded,
      descentMetersNeeded: cruiseAlt,
      level: level,
      statusTitle: title,
      statusDescription: desc,
    );
  }

  static String _formatDuration(double seconds) {
    final s = seconds.round().clamp(0, 5999);
    final m = s ~/ 60;
    final rem = s % 60;
    return '${m}m${rem.toString().padLeft(2, '0')}s';
  }
}
