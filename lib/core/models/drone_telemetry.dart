import 'dart:math' as math;

enum FlightSpeedMode { cine, normal, sport }

enum AutoFlightMode {
  manual,
  takeoff,
  landing,
  rth,
  followGps,
  followVisual,
  orbit360,
  waypoints,
  dronie,
  rocket,
  helix,
}

enum CaptureCategory { photo, video, quickShots, panorama }

class DroneTelemetry {
  final bool isConnected;
  final bool isSimulator;
  final bool isArmed;
  final bool inFlight;
  final FlightSpeedMode speedMode;
  final AutoFlightMode activeAutoMode;
  final bool headlessMode;
  final bool gestureMode;

  final double altitudeMeters; // H
  final double distanceToHomeMeters; // D
  final double horizontalSpeedMs; // H.S
  final double verticalSpeedMs; // V.S

  final double batteryPercent;
  final double batteryVoltage; // 2S LiPo 7.4V nominal (6.8V - 8.4V)
  final double liveDrainPercentPerSec;

  final int satellites;
  final int wifiSignalDbm;
  final int wifiQualityPercent;

  final double droneLat;
  final double droneLng;
  final double homeLat;
  final double homeLng;
  final double pilotLat;
  final double pilotLng;

  final double headingDeg;
  final double pitchDeg;
  final double rollDeg;
  final double gimbalTiltDeg; // -90 (straight down) to 0 (horizon)

  final double cameraZoom; // 1.0x - 50.0x (L900 digital zoom)
  final bool isRecording;
  final int recordingSeconds;
  final bool frontCameraActive;
  final double downwardProximityMeters;

  final int packetsSent;
  final int packetsReceived;
  final String lastPacketHex;
  final List<OffsetPoint> flightTrailMeters;

  const DroneTelemetry({
    this.isConnected = false,
    this.isSimulator = true,
    this.isArmed = false,
    this.inFlight = false,
    this.speedMode = FlightSpeedMode.normal,
    this.activeAutoMode = AutoFlightMode.manual,
    this.headlessMode = false,
    this.gestureMode = false,
    this.altitudeMeters = 0.0,
    this.distanceToHomeMeters = 0.0,
    this.horizontalSpeedMs = 0.0,
    this.verticalSpeedMs = 0.0,
    this.batteryPercent = 96.0,
    this.batteryVoltage = 8.32,
    this.liveDrainPercentPerSec = 0.085,
    this.satellites = 18,
    this.wifiSignalDbm = -54,
    this.wifiQualityPercent = 92,
    this.droneLat = -22.5762,
    this.droneLng = -44.9628,
    this.homeLat = -22.5762,
    this.homeLng = -44.9628,
    this.pilotLat = -22.5762,
    this.pilotLng = -44.9628,
    this.headingDeg = 0.0,
    this.pitchDeg = 0.0,
    this.rollDeg = 0.0,
    this.gimbalTiltDeg = -12.0,
    this.cameraZoom = 1.0,
    this.isRecording = false,
    this.recordingSeconds = 0,
    this.frontCameraActive = true,
    this.downwardProximityMeters = 0.2,
    this.packetsSent = 0,
    this.packetsReceived = 0,
    this.lastPacketHex = '--',
    this.flightTrailMeters = const [],
  });

  String get modeBadge {
    switch (speedMode) {
      case FlightSpeedMode.cine:
        return 'C Mode';
      case FlightSpeedMode.normal:
        return 'N Mode';
      case FlightSpeedMode.sport:
        return 'S Mode';
    }
  }

  String get flightStatusLabel {
    if (!isConnected) return 'Desconectado';
    switch (activeAutoMode) {
      case AutoFlightMode.rth:
        return 'Retorno (RTH)';
      case AutoFlightMode.takeoff:
        return 'Decolando';
      case AutoFlightMode.landing:
        return 'Pousando';
      case AutoFlightMode.followGps:
        return 'Follow GPS';
      case AutoFlightMode.followVisual:
        return 'FocusTrack';
      case AutoFlightMode.orbit360:
        return 'Órbita 360°';
      case AutoFlightMode.waypoints:
        return 'Waypoints';
      case AutoFlightMode.dronie:
        return 'QuickShot Dronie';
      case AutoFlightMode.rocket:
        return 'QuickShot Rocket';
      case AutoFlightMode.helix:
        return 'QuickShot Helix';
      case AutoFlightMode.manual:
        if (inFlight) return 'Em voo';
        return satellites >= 10 ? 'Decolagem liberada' : 'Aguardando GPS';
    }
  }

  double get headingRadians => headingDeg * math.pi / 180.0;

  DroneTelemetry copyWith({
    bool? isConnected,
    bool? isSimulator,
    bool? isArmed,
    bool? inFlight,
    FlightSpeedMode? speedMode,
    AutoFlightMode? activeAutoMode,
    bool? headlessMode,
    bool? gestureMode,
    double? altitudeMeters,
    double? distanceToHomeMeters,
    double? horizontalSpeedMs,
    double? verticalSpeedMs,
    double? batteryPercent,
    double? batteryVoltage,
    double? liveDrainPercentPerSec,
    int? satellites,
    int? wifiSignalDbm,
    int? wifiQualityPercent,
    double? droneLat,
    double? droneLng,
    double? homeLat,
    double? homeLng,
    double? pilotLat,
    double? pilotLng,
    double? headingDeg,
    double? pitchDeg,
    double? rollDeg,
    double? gimbalTiltDeg,
    double? cameraZoom,
    bool? isRecording,
    int? recordingSeconds,
    bool? frontCameraActive,
    double? downwardProximityMeters,
    int? packetsSent,
    int? packetsReceived,
    String? lastPacketHex,
    List<OffsetPoint>? flightTrailMeters,
  }) {
    return DroneTelemetry(
      isConnected: isConnected ?? this.isConnected,
      isSimulator: isSimulator ?? this.isSimulator,
      isArmed: isArmed ?? this.isArmed,
      inFlight: inFlight ?? this.inFlight,
      speedMode: speedMode ?? this.speedMode,
      activeAutoMode: activeAutoMode ?? this.activeAutoMode,
      headlessMode: headlessMode ?? this.headlessMode,
      gestureMode: gestureMode ?? this.gestureMode,
      altitudeMeters: altitudeMeters ?? this.altitudeMeters,
      distanceToHomeMeters: distanceToHomeMeters ?? this.distanceToHomeMeters,
      horizontalSpeedMs: horizontalSpeedMs ?? this.horizontalSpeedMs,
      verticalSpeedMs: verticalSpeedMs ?? this.verticalSpeedMs,
      batteryPercent: batteryPercent ?? this.batteryPercent,
      batteryVoltage: batteryVoltage ?? this.batteryVoltage,
      liveDrainPercentPerSec: liveDrainPercentPerSec ?? this.liveDrainPercentPerSec,
      satellites: satellites ?? this.satellites,
      wifiSignalDbm: wifiSignalDbm ?? this.wifiSignalDbm,
      wifiQualityPercent: wifiQualityPercent ?? this.wifiQualityPercent,
      droneLat: droneLat ?? this.droneLat,
      droneLng: droneLng ?? this.droneLng,
      homeLat: homeLat ?? this.homeLat,
      homeLng: homeLng ?? this.homeLng,
      pilotLat: pilotLat ?? this.pilotLat,
      pilotLng: pilotLng ?? this.pilotLng,
      headingDeg: headingDeg ?? this.headingDeg,
      pitchDeg: pitchDeg ?? this.pitchDeg,
      rollDeg: rollDeg ?? this.rollDeg,
      gimbalTiltDeg: gimbalTiltDeg ?? this.gimbalTiltDeg,
      cameraZoom: cameraZoom ?? this.cameraZoom,
      isRecording: isRecording ?? this.isRecording,
      recordingSeconds: recordingSeconds ?? this.recordingSeconds,
      frontCameraActive: frontCameraActive ?? this.frontCameraActive,
      downwardProximityMeters: downwardProximityMeters ?? this.downwardProximityMeters,
      packetsSent: packetsSent ?? this.packetsSent,
      packetsReceived: packetsReceived ?? this.packetsReceived,
      lastPacketHex: lastPacketHex ?? this.lastPacketHex,
      flightTrailMeters: flightTrailMeters ?? this.flightTrailMeters,
    );
  }
}

class OffsetPoint {
  final double eastMeters;
  final double northMeters;
  const OffsetPoint(this.eastMeters, this.northMeters);
}
