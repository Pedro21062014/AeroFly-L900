import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import '../models/drone_telemetry.dart';
import '../models/flight_settings.dart';
import '../models/waypoint_model.dart';
import 'drone_protocol_adapter.dart';
import 'l900_protocol_config.dart';

/// Simulador físico completo a 25 Hz do LYZRC L900 Pro:
/// - Simula dinâmica de voo (Roll/Pitch/Throttle/Yaw), vento leve, bateria 2S 7.4V
/// - Executa fisicamente Auto-Takeoff, Pouso, RTH (subida -> retorno -> descida),
///   Follow GPS, Órbita 360°, QuickShots (Dronie/Rocket/Helix) e Waypoints!
class SimulatorDroneAdapter implements DroneProtocolAdapter {
  final _telemetryController = StreamController<DroneTelemetry>.broadcast();
  final _videoController = StreamController<Uint8List>.broadcast();
  final _logController = StreamController<ProtocolLogItem>.broadcast();

  Timer? _physicsTimer;
  Timer? _recTimer;

  DroneTelemetry _telemetry = const DroneTelemetry(
    isConnected: false,
    isSimulator: true,
    batteryPercent: 94.0,
    batteryVoltage: 8.28,
    satellites: 21,
    wifiSignalDbm: -48,
    wifiQualityPercent: 96,
  );

  StickInput _stick = const StickInput();
  FlightSettings _settings = const FlightSettings();

  double _eastMeters = 0.0;
  double _northMeters = 0.0;
  double _velEast = 0.0;
  double _velNorth = 0.0;
  double _velUp = 0.0;

  double _rthTargetAlt = 35.0;
  double _orbitRadius = 12.0;
  double _orbitSpeed = 3.0;
  bool _orbitClockwise = true;
  double _orbitAngleRad = 0.0;
  double _orbitCenterEast = 0.0;
  double _orbitCenterNorth = 0.0;

  List<WaypointItem> _waypoints = const [];
  int _wpIndex = 0;
  double _wpHoverTimer = 0.0;
  double _quickShotTimer = 0.0;
  int _tickCount = 0;

  final List<OffsetPoint> _trail = <OffsetPoint>[];

  @override
  Stream<DroneTelemetry> get telemetryStream => _telemetryController.stream;

  @override
  Stream<Uint8List> get videoFrameStream => _videoController.stream;

  @override
  Stream<ProtocolLogItem> get logStream => _logController.stream;

  @override
  Future<void> connect() async {
    await disconnect();
    _telemetry = _telemetry.copyWith(
      isConnected: true,
      isSimulator: true,
      satellites: 22,
      wifiSignalDbm: -46,
      wifiQualityPercent: 98,
    );
    _emit();
    _log('SYS', 'Simulador L900 Pro conectado (25 Hz • 2S 2200mAh)');

    _physicsTimer = Timer.periodic(const Duration(milliseconds: 40), (_) => _step(0.04));
    _recTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_telemetry.isRecording) {
        _telemetry = _telemetry.copyWith(recordingSeconds: _telemetry.recordingSeconds + 1);
        _emit();
      }
    });
  }

  @override
  Future<void> disconnect() async {
    _physicsTimer?.cancel();
    _recTimer?.cancel();
    _telemetry = _telemetry.copyWith(
      isConnected: false,
      inFlight: false,
      activeAutoMode: AutoFlightMode.manual,
    );
    _emit();
  }

  void _step(double dt) {
    if (!_telemetry.isConnected) return;
    _tickCount++;

    final gain = switch (_telemetry.speedMode) {
      FlightSpeedMode.cine => _settings.cineGain,
      FlightSpeedMode.normal => _settings.normalGain,
      FlightSpeedMode.sport => _settings.sportGain,
    };
    final maxHoriz = 12.0 * gain;
    final maxVert = 4.5 * gain;

    double targetAlt = _telemetry.altitudeMeters;
    double desiredEastVel = 0.0;
    double desiredNorthVel = 0.0;
    double desiredUpVel = 0.0;
    double headingDeg = _telemetry.headingDeg;
    double pitchVisual = 0.0;
    double rollVisual = 0.0;
    bool inFlight = _telemetry.inFlight;
    var mode = _telemetry.activeAutoMode;

    // Se o piloto mexer os sticks durante modos autônomos (exceto decolagem), volta para manual
    if (!_stick.isNeutral && mode != AutoFlightMode.manual && mode != AutoFlightMode.takeoff) {
      if (mode == AutoFlightMode.rth && _stick.throttle.abs() > 0.35 ||
          _stick.pitch.abs() > 0.35 ||
          _stick.roll.abs() > 0.35) {
        mode = AutoFlightMode.manual;
        _log('SYS', 'Piloto assumiu controle manual');
      }
    }

    switch (mode) {
      case AutoFlightMode.takeoff:
        inFlight = true;
        desiredUpVel = 1.8;
        if (_telemetry.altitudeMeters >= 2.2) {
          mode = AutoFlightMode.manual;
          desiredUpVel = 0.0;
          _log('SYS', 'Decolagem concluída (pairado a 2.2m)');
        }
        break;

      case AutoFlightMode.landing:
        desiredUpVel = -1.6;
        if (_telemetry.altitudeMeters <= 0.08) {
          targetAlt = 0.0;
          desiredUpVel = 0.0;
          inFlight = false;
          mode = AutoFlightMode.manual;
          _log('SYS', 'Pouso concluído com segurança');
        }
        break;

      case AutoFlightMode.rth:
        inFlight = true;
        final dist = math.sqrt(_eastMeters * _eastMeters + _northMeters * _northMeters);
        if (dist > 2.0) {
          final safeAlt = math.max(_rthTargetAlt, _telemetry.altitudeMeters);
          if (_telemetry.altitudeMeters < safeAlt - 0.8 && dist > 6.0) {
            desiredUpVel = 2.6;
          } else {
            final dirE = -_eastMeters / dist;
            final dirN = -_northMeters / dist;
            final cruise = math.min(7.5, math.max(2.5, dist * 0.8));
            desiredEastVel = dirE * cruise;
            desiredNorthVel = dirN * cruise;
            headingDeg = (math.atan2(dirE, dirN) * 180 / math.pi) % 360;
          }
        } else {
          // Sobre o ponto Home: desce e pousa
          desiredEastVel = -_eastMeters * 1.5;
          desiredNorthVel = -_northMeters * 1.5;
          desiredUpVel = -1.8;
          if (_telemetry.altitudeMeters <= 0.12) {
            targetAlt = 0.0;
            inFlight = false;
            mode = AutoFlightMode.manual;
            _log('SYS', 'RTH concluído: aeronave pousada no ponto Home');
          }
        }
        break;

      case AutoFlightMode.orbit360:
        inFlight = true;
        final angularSpeed = (_orbitSpeed / math.max(4.0, _orbitRadius)) * (_orbitClockwise ? 1 : -1);
        _orbitAngleRad += angularSpeed * dt;
        final tgtE = _orbitCenterEast + _orbitRadius * math.cos(_orbitAngleRad);
        final tgtN = _orbitCenterNorth + _orbitRadius * math.sin(_orbitAngleRad);
        desiredEastVel = (tgtE - _eastMeters) * 2.2;
        desiredNorthVel = (tgtN - _northMeters) * 2.2;
        headingDeg = (math.atan2(_orbitCenterEast - _eastMeters, _orbitCenterNorth - _northMeters) * 180 / math.pi) % 360;
        break;

      case AutoFlightMode.followGps:
      case AutoFlightMode.followVisual:
        inFlight = true;
        final pilotE = (_telemetry.pilotLng - _telemetry.homeLng) * 111320 * math.cos(_telemetry.homeLat * math.pi / 180);
        final pilotN = (_telemetry.pilotLat - _telemetry.homeLat) * 111320;
        final targetE = pilotE - _settings.followDistanceMeters * math.sin(headingDeg * math.pi / 180);
        final targetN = pilotN - _settings.followDistanceMeters * math.cos(headingDeg * math.pi / 180);
        desiredEastVel = ((targetE - _eastMeters) * 1.2).clamp(-6.0, 6.0);
        desiredNorthVel = ((targetN - _northMeters) * 1.2).clamp(-6.0, 6.0);
        desiredUpVel = ((_settings.followAltitudeMeters - _telemetry.altitudeMeters) * 1.2).clamp(-2.0, 2.0);
        break;

      case AutoFlightMode.waypoints:
        inFlight = true;
        if (_waypoints.isEmpty || _wpIndex >= _waypoints.length) {
          mode = AutoFlightMode.manual;
          _log('SYS', 'Missão de Waypoints finalizada');
        } else {
          final wp = _waypoints[_wpIndex];
          final dE = wp.eastMeters - _eastMeters;
          final dN = wp.northMeters - _northMeters;
          final dH = wp.altitudeMeters - _telemetry.altitudeMeters;
          final dist = math.sqrt(dE * dE + dN * dN);
          if (dist < 1.5 && dH.abs() < 0.8) {
            _wpHoverTimer += dt;
            if (_wpHoverTimer >= wp.hoverSeconds) {
              _wpHoverTimer = 0.0;
              _wpIndex++;
            }
          } else {
            final spd = wp.speedMs.clamp(1.5, 10.0);
            if (dist > 0.2) {
              desiredEastVel = (dE / dist) * math.min(spd, dist * 1.5);
              desiredNorthVel = (dN / dist) * math.min(spd, dist * 1.5);
              headingDeg = (math.atan2(dE, dN) * 180 / math.pi) % 360;
            }
            desiredUpVel = (dH * 1.4).clamp(-2.5, 2.5);
          }
        }
        break;

      case AutoFlightMode.dronie:
        inFlight = true;
        _quickShotTimer += dt;
        final rad = headingDeg * math.pi / 180;
        desiredEastVel = -math.sin(rad) * 3.8;
        desiredNorthVel = -math.cos(rad) * 3.8;
        desiredUpVel = 2.0;
        if (_quickShotTimer > 7.0) {
          mode = AutoFlightMode.manual;
          _quickShotTimer = 0.0;
          _log('SYS', 'QuickShot Dronie concluído');
        }
        break;

      case AutoFlightMode.rocket:
        inFlight = true;
        _quickShotTimer += dt;
        desiredUpVel = 3.2;
        if (_quickShotTimer > 6.0) {
          mode = AutoFlightMode.manual;
          _quickShotTimer = 0.0;
          _log('SYS', 'QuickShot Rocket concluído');
        }
        break;

      case AutoFlightMode.helix:
        inFlight = true;
        _quickShotTimer += dt;
        _orbitAngleRad += 0.65 * dt;
        final growingR = 6.0 + _quickShotTimer * 2.2;
        final tgtE = _orbitCenterEast + growingR * math.cos(_orbitAngleRad);
        final tgtN = _orbitCenterNorth + growingR * math.sin(_orbitAngleRad);
        desiredEastVel = (tgtE - _eastMeters) * 2.0;
        desiredNorthVel = (tgtN - _northMeters) * 2.0;
        desiredUpVel = 1.3;
        if (_quickShotTimer > 9.0) {
          mode = AutoFlightMode.manual;
          _quickShotTimer = 0.0;
          _log('SYS', 'QuickShot Helix concluído');
        }
        break;

      case AutoFlightMode.manual:
        if (!inFlight) {
          if (_stick.throttle > 0.45) {
            inFlight = true;
            desiredUpVel = 1.6;
          }
        } else {
          headingDeg = (headingDeg + _stick.yaw * 110.0 * dt) % 360;
          if (headingDeg < 0) headingDeg += 360;
          final refHeading = _telemetry.headlessMode ? 0.0 : headingDeg * math.pi / 180.0;
          final fwd = _stick.pitch * maxHoriz;
          final right = _stick.roll * maxHoriz;
          desiredEastVel = fwd * math.sin(refHeading) + right * math.cos(refHeading);
          desiredNorthVel = fwd * math.cos(refHeading) - right * math.sin(refHeading);
          desiredUpVel = _stick.throttle * maxVert;
          pitchVisual = _stick.pitch * 18.0;
          rollVisual = _stick.roll * 18.0;
        }
        break;
    }

    // Suavização por inércia
    _velEast += (desiredEastVel - _velEast) * 0.22;
    _velNorth += (desiredNorthVel - _velNorth) * 0.22;
    _velUp += (desiredUpVel - _velUp) * 0.25;

    if (inFlight) {
      _eastMeters += _velEast * dt;
      _northMeters += _velNorth * dt;
      targetAlt = (_telemetry.altitudeMeters + _velUp * dt).clamp(0.0, _settings.maxAltitudeMeters);

      // Limite de cerca virtual
      final curDist = math.sqrt(_eastMeters * _eastMeters + _northMeters * _northMeters);
      if (curDist > _settings.maxDistanceMeters) {
        final scale = _settings.maxDistanceMeters / curDist;
        _eastMeters *= scale;
        _northMeters *= scale;
      }

      if (targetAlt <= 0.01 && desiredUpVel < -0.5) {
        inFlight = false;
        targetAlt = 0.0;
      }
    }

    final distToHome = math.sqrt(_eastMeters * _eastMeters + _northMeters * _northMeters);
    final horizSpeed = math.sqrt(_velEast * _velEast + _velNorth * _velNorth);

    // Consumo realístico de bateria 2S 2200mAh (~0.08%/s pairado, maior com velocidade/subida)
    final loadFactor = inFlight
        ? (1.0 + (horizSpeed / 12.0) * 0.45 + (_velUp > 0 ? _velUp * 0.12 : 0.0))
        : 0.12;
    final drainPerSec = 0.092 * loadFactor;
    final newBat = (_telemetry.batteryPercent - drainPerSec * dt).clamp(0.0, 100.0);
    final sag = inFlight ? 0.14 : 0.0;
    final voltage = (6.80 + (newBat / 100.0) * 1.60 - sag).clamp(6.50, 8.40);

    // Atualiza lat/lng
    final dLat = _northMeters / 111320.0;
    final dLng = _eastMeters / (111320.0 * math.cos(_telemetry.homeLat * math.pi / 180.0));

    // Grava rastro a cada 10 ticks
    if (inFlight && _tickCount % 10 == 0) {
      if (_trail.isEmpty ||
          (OffsetPoint(_eastMeters, _northMeters).eastMeters - _trail.last.eastMeters).abs() > 1.2 ||
          (OffsetPoint(_eastMeters, _northMeters).northMeters - _trail.last.northMeters).abs() > 1.2) {
        _trail.add(OffsetPoint(_eastMeters, _northMeters));
        if (_trail.length > 180) _trail.removeAt(0);
      }
    }

    // Atenuação simulada de sinal Wi-Fi pela distância
    final wifiDbm = (-45 - (distToHome / 25.0)).round().clamp(-94, -42);
    final wifiPct = ((wifiDbm + 96) * 100 / 54).round().clamp(8, 100);

    final simHex = L900ProtocolConfig.toHex([
      0x66,
      (128 + _stick.roll * 127).round().clamp(0, 255),
      (128 + _stick.pitch * 127).round().clamp(0, 255),
      (128 + _stick.throttle * 127).round().clamp(0, 255),
      (128 + _stick.yaw * 127).round().clamp(0, 255),
      mode == AutoFlightMode.rth ? 0x10 : 0x00,
      0x2A,
      0x99,
    ]);

    _telemetry = _telemetry.copyWith(
      inFlight: inFlight,
      isArmed: inFlight,
      activeAutoMode: mode,
      altitudeMeters: targetAlt,
      distanceToHomeMeters: distToHome,
      horizontalSpeedMs: horizSpeed,
      verticalSpeedMs: _velUp,
      batteryPercent: newBat,
      batteryVoltage: voltage,
      liveDrainPercentPerSec: drainPerSec,
      droneLat: _telemetry.homeLat + dLat,
      droneLng: _telemetry.homeLng + dLng,
      headingDeg: headingDeg,
      pitchDeg: pitchVisual,
      rollDeg: rollVisual,
      wifiSignalDbm: wifiDbm,
      wifiQualityPercent: wifiPct,
      downwardProximityMeters: targetAlt.clamp(0.1, 12.0),
      packetsSent: _telemetry.packetsSent + 1,
      packetsReceived: _telemetry.packetsReceived + 1,
      lastPacketHex: simHex,
      flightTrailMeters: List.unmodifiable(_trail),
    );
    _emit();
  }

  @override
  void sendStickInput(StickInput input, FlightSettings settings) {
    _stick = input;
    _settings = settings;
  }

  @override
  void setSpeedMode(FlightSpeedMode mode) {
    _telemetry = _telemetry.copyWith(speedMode: mode);
    _emit();
  }

  @override
  void setAutoMode(AutoFlightMode mode, {FlightSettings? settings}) {
    if (settings != null) _settings = settings;
    _telemetry = _telemetry.copyWith(activeAutoMode: mode);
    if (mode == AutoFlightMode.dronie || mode == AutoFlightMode.rocket || mode == AutoFlightMode.helix) {
      _quickShotTimer = 0.0;
      _orbitCenterEast = _eastMeters;
      _orbitCenterNorth = _northMeters;
      _orbitAngleRad = 0.0;
    }
    _emit();
  }

  @override
  void sendTakeoff() {
    if (!_telemetry.inFlight) {
      _telemetry = _telemetry.copyWith(activeAutoMode: AutoFlightMode.takeoff, inFlight: true);
      _log('TX', 'Decolagem automática iniciada');
      _emit();
    }
  }

  @override
  void sendLand() {
    _telemetry = _telemetry.copyWith(activeAutoMode: AutoFlightMode.landing);
    _log('TX', 'Pouso automático iniciado');
    _emit();
  }

  @override
  void sendReturnToHome({double? rthAltitudeMeters}) {
    _rthTargetAlt = rthAltitudeMeters ?? _settings.autoRthAltitudeMeters;
    _telemetry = _telemetry.copyWith(activeAutoMode: AutoFlightMode.rth, inFlight: true);
    _log('TX', 'RTH iniciado (Altitude alvo: ${_rthTargetAlt.toStringAsFixed(0)}m)');
    _emit();
  }

  @override
  void sendEmergencyStop() {
    _velEast = 0;
    _velNorth = 0;
    _velUp = 0;
    _telemetry = _telemetry.copyWith(
      inFlight: false,
      isArmed: false,
      activeAutoMode: AutoFlightMode.manual,
      altitudeMeters: 0.0,
      horizontalSpeedMs: 0.0,
      verticalSpeedMs: 0.0,
    );
    _log('TX', 'PARADA DE EMERGÊNCIA acionada');
    _emit();
  }

  @override
  void sendCalibrateGyro() => _log('TX', 'Giroscópio calibrado com sucesso');

  @override
  void sendCalibrateCompass() => _log('TX', 'Bússola calibrada (360° Horizontal + Vertical)');

  @override
  void sendGimbalTilt(double tiltDeg) {
    _telemetry = _telemetry.copyWith(gimbalTiltDeg: tiltDeg.clamp(-90.0, 0.0));
    _emit();
  }

  @override
  void setCameraZoom(double zoom) {
    _telemetry = _telemetry.copyWith(cameraZoom: zoom.clamp(1.0, 50.0));
    _emit();
  }

  @override
  void switchCameraLens() {
    _telemetry = _telemetry.copyWith(frontCameraActive: !_telemetry.frontCameraActive);
    _log('TX', _telemetry.frontCameraActive ? 'Câmera Frontal 4K ativada' : 'Câmera Inferior Fluxo Óptico ativada');
    _emit();
  }

  @override
  void toggleHeadlessMode() {
    _telemetry = _telemetry.copyWith(headlessMode: !_telemetry.headlessMode);
    _log('TX', 'Modo Headless: ${_telemetry.headlessMode ? "ON" : "OFF"}');
    _emit();
  }

  @override
  void toggleGestureMode() {
    _telemetry = _telemetry.copyWith(gestureMode: !_telemetry.gestureMode);
    _log('TX', 'Reconhecimento por Gestos: ${_telemetry.gestureMode ? "ON" : "OFF"}');
    _emit();
  }

  @override
  void updatePilotLocation(double lat, double lng) {
    _telemetry = _telemetry.copyWith(pilotLat: lat, pilotLng: lng);
    _emit();
  }

  @override
  void updateHomePointToCurrentDrone() {
    _eastMeters = 0;
    _northMeters = 0;
    _trail.clear();
    _telemetry = _telemetry.copyWith(
      homeLat: _telemetry.droneLat,
      homeLng: _telemetry.droneLng,
      distanceToHomeMeters: 0.0,
      flightTrailMeters: const [],
    );
    _log('SYS', 'Ponto Home atualizado para posição atual do drone');
    _emit();
  }

  @override
  void updateHomePointToPilot(double lat, double lng) {
    _telemetry = _telemetry.copyWith(homeLat: lat, homeLng: lng, pilotLat: lat, pilotLng: lng);
    _log('SYS', 'Ponto Home atualizado para posição do piloto');
    _emit();
  }

  @override
  void startOrbit({required double radiusMeters, required double speedMs, required bool clockwise}) {
    _orbitRadius = radiusMeters;
    _orbitSpeed = speedMs;
    _orbitClockwise = clockwise;
    final rad = _telemetry.headingDeg * math.pi / 180.0;
    _orbitCenterEast = _eastMeters + radiusMeters * math.sin(rad);
    _orbitCenterNorth = _northMeters + radiusMeters * math.cos(rad);
    _orbitAngleRad = math.atan2(_northMeters - _orbitCenterNorth, _eastMeters - _orbitCenterEast);
    _telemetry = _telemetry.copyWith(activeAutoMode: AutoFlightMode.orbit360, inFlight: true);
    _log('TX', 'Órbita 360° iniciada (Raio ${radiusMeters.toStringAsFixed(0)}m)');
    _emit();
  }

  @override
  void startWaypointMission(List<WaypointItem> waypoints) {
    _waypoints = List.of(waypoints);
    _wpIndex = 0;
    _wpHoverTimer = 0.0;
    _telemetry = _telemetry.copyWith(activeAutoMode: AutoFlightMode.waypoints, inFlight: true);
    _log('TX', 'Missão Waypoints iniciada (${waypoints.length} pontos)');
    _emit();
  }

  @override
  void setFocusTrackTarget(double? normalizedX, double? normalizedY) {
    _telemetry = _telemetry.copyWith(
      activeAutoMode: normalizedX == null ? AutoFlightMode.manual : AutoFlightMode.followVisual,
    );
    _emit();
  }

  @override
  void toggleRecording(bool start) {
    _telemetry = _telemetry.copyWith(
      isRecording: start,
      recordingSeconds: start ? 0 : _telemetry.recordingSeconds,
    );
    _log('TX', start ? 'Gravação de vídeo iniciada' : 'Gravação salva no Álbum');
    _emit();
  }

  @override
  void triggerPhotoSnapshot() {
    _log('TX', 'Foto capturada em ${_telemetry.altitudeMeters.toStringAsFixed(1)}m');
  }

  @override
  void debugSetBatteryPercent(double percent) {
    final p = percent.clamp(2.0, 100.0);
    _telemetry = _telemetry.copyWith(
      batteryPercent: p,
      batteryVoltage: 6.80 + (p / 100.0) * 1.60,
    );
    _emit();
  }

  void _emit() {
    if (!_telemetryController.isClosed) _telemetryController.add(_telemetry);
  }

  void _log(String dir, String summary) {
    if (!_logController.isClosed) {
      _logController.add(ProtocolLogItem(
        timestamp: DateTime.now(),
        direction: dir,
        summary: summary,
      ));
    }
  }

  @override
  void dispose() {
    _physicsTimer?.cancel();
    _recTimer?.cancel();
    _telemetryController.close();
    _videoController.close();
    _logController.close();
  }
}
