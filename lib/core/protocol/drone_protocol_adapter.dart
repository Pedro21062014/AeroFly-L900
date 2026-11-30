import 'dart:async';
import 'dart:typed_data';
import '../models/drone_telemetry.dart';
import '../models/flight_settings.dart';
import '../models/waypoint_model.dart';

class StickInput {
  final double roll; // -1.0 (left) .. +1.0 (right)
  final double pitch; // -1.0 (back) .. +1.0 (forward)
  final double throttle; // -1.0 (down) .. +1.0 (up)
  final double yaw; // -1.0 (ccw) .. +1.0 (cw)

  const StickInput({
    this.roll = 0.0,
    this.pitch = 0.0,
    this.throttle = 0.0,
    this.yaw = 0.0,
  });

  bool get isNeutral =>
      roll.abs() < 0.03 &&
      pitch.abs() < 0.03 &&
      throttle.abs() < 0.03 &&
      yaw.abs() < 0.03;
}

class ProtocolLogItem {
  final DateTime timestamp;
  final String direction; // TX | RX | SYS
  final String summary;
  final String hexPayload;

  const ProtocolLogItem({
    required this.timestamp,
    required this.direction,
    required this.summary,
    this.hexPayload = '',
  });
}

abstract class DroneProtocolAdapter {
  Stream<DroneTelemetry> get telemetryStream;
  Stream<Uint8List> get videoFrameStream;
  Stream<ProtocolLogItem> get logStream;

  Future<void> connect();
  Future<void> disconnect();

  void sendStickInput(StickInput input, FlightSettings settings);
  void setSpeedMode(FlightSpeedMode mode);
  void setAutoMode(AutoFlightMode mode, {FlightSettings? settings});

  void sendTakeoff();
  void sendLand();
  void sendReturnToHome({double? rthAltitudeMeters});
  void sendEmergencyStop();

  void sendCalibrateGyro();
  void sendCalibrateCompass();
  void sendGimbalTilt(double tiltDeg);
  void setCameraZoom(double zoom);
  void switchCameraLens();
  void toggleHeadlessMode();
  void toggleGestureMode();

  void updatePilotLocation(double lat, double lng);
  void updateHomePointToCurrentDrone();
  void updateHomePointToPilot(double lat, double lng);
  void startOrbit({
    required double radiusMeters,
    required double speedMs,
    required bool clockwise,
  });
  void startWaypointMission(List<WaypointItem> waypoints);
  void setFocusTrackTarget(double? normalizedX, double? normalizedY);

  void toggleRecording(bool start);
  void triggerPhotoSnapshot();

  // Simulator helper: allow testing battery drain / RTH thresholds
  void debugSetBatteryPercent(double percent) {}

  void dispose();
}
