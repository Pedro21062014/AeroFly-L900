import 'package:flutter_test/flutter_test.dart';
import 'package:aerofly_l900/core/managers/smart_battery_rth_manager.dart';
import 'package:aerofly_l900/core/models/drone_telemetry.dart';
import 'package:aerofly_l900/core/models/flight_settings.dart';

void main() {
  group('SmartBatteryRthManager (Bateria × Distância × Altura)', () {
    test('retorna estado seguro quando drone está próximo com bateria cheia', () {
      final manager = SmartBatteryRthManager();
      const telemetry = DroneTelemetry(
        isConnected: true,
        inFlight: true,
        altitudeMeters: 15,
        distanceToHomeMeters: 20,
        batteryPercent: 86,
        batteryVoltage: 8.15,
      );
      const settings = FlightSettings(rthSafetyReservePercent: 15, autoRthAltitudeMeters: 35);

      final res = manager.evaluate(telemetry: telemetry, settings: settings);
      expect(res.level, BatteryRthLevel.safe);
      expect(res.reserveMarginPercent, greaterThan(45));
    });

    test('aumenta carga exigida com maior distância e altura e aciona crítico quando insuficiente', () {
      final manager = SmartBatteryRthManager();
      const nearTelemetry = DroneTelemetry(
        isConnected: true,
        inFlight: true,
        altitudeMeters: 25,
        distanceToHomeMeters: 40,
        batteryPercent: 28,
        batteryVoltage: 7.35,
      );
      const farTelemetry = DroneTelemetry(
        isConnected: true,
        inFlight: true,
        altitudeMeters: 95,
        distanceToHomeMeters: 520,
        batteryPercent: 28,
        batteryVoltage: 7.22,
      );
      const settings = FlightSettings(rthSafetyReservePercent: 15, autoRthAltitudeMeters: 35);

      final nearRes = manager.evaluate(telemetry: nearTelemetry, settings: settings);
      final farRes = manager.evaluate(telemetry: farTelemetry, settings: settings);

      expect(farRes.requiredBatteryPercentForReturn, greaterThan(nearRes.requiredBatteryPercentForReturn));
      expect(farRes.level, BatteryRthLevel.critical);
    });

    test('aciona nível crítico em queda de tensão 2S <= 6.95V mesmo perto de casa', () {
      final manager = SmartBatteryRthManager();
      const lowVolt = DroneTelemetry(
        isConnected: true,
        inFlight: true,
        altitudeMeters: 12,
        distanceToHomeMeters: 15,
        batteryPercent: 32,
        batteryVoltage: 6.90,
      );
      const settings = FlightSettings();

      final res = manager.evaluate(telemetry: lowVolt, settings: settings);
      expect(res.level, BatteryRthLevel.critical);
    });
  });
}
