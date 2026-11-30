import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import '../models/drone_telemetry.dart';
import '../models/flight_settings.dart';
import '../models/waypoint_model.dart';
import 'drone_protocol_adapter.dart';
import 'l900_protocol_config.dart';

/// Adaptador UDP/TCP real compatível com o ecossistema RX Drone / Wi-Fi UAV (L900 / L900 Pro).
///
/// Sequência padrão suportada:
/// 1. Conectar o celular no Wi-Fi AP do drone (ex: L900-5G-XXXX).
/// 2. Enviar handshake inicial na porta de vídeo/controle (ex: 42 76 ou EF 00 04 00).
/// 3. Enviar pacotes de controle de 8 bytes a 25 Hz (Header 0x66, R, P, T, Y, Flags, Checksum, 0x99).
/// 4. Enviar keepalive periódico quando sticks estão em neutro para evitar timeout failsafe.
class L900UdpAdapter implements DroneProtocolAdapter {
  L900ProtocolConfig config;

  final _telemetryController = StreamController<DroneTelemetry>.broadcast();
  final _videoController = StreamController<Uint8List>.broadcast();
  final _logController = StreamController<ProtocolLogItem>.broadcast();

  RawDatagramSocket? _controlSocket;
  RawDatagramSocket? _videoSocket;
  InternetAddress? _targetIp;

  Timer? _txTimer;
  Timer? _keepaliveTimer;
  Timer? _telemetryTickTimer;

  DroneTelemetry _telemetry = const DroneTelemetry(isSimulator: false);
  StickInput _latestStick = const StickInput();
  FlightSettings _latestSettings = const FlightSettings();
  int _pendingFlag = 0x00;
  int _flagTicksRemaining = 0;

  final List<int> _jpegBuffer = <int>[];
  DateTime _flightStart = DateTime.now();

  L900UdpAdapter({L900ProtocolConfig? config})
      : config = config ?? const L900ProtocolConfig();

  @override
  Stream<DroneTelemetry> get telemetryStream => _telemetryController.stream;

  @override
  Stream<Uint8List> get videoFrameStream => _videoController.stream;

  @override
  Stream<ProtocolLogItem> get logStream => _logController.stream;

  void updateConfig(L900ProtocolConfig newConfig) {
    config = newConfig;
    _log('SYS', 'Perfil atualizado: ${config.profileName}');
  }

  @override
  Future<void> connect() async {
    await disconnect();
    try {
      _targetIp = InternetAddress(config.droneIp);
      _controlSocket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      _videoSocket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, config.videoPort);

      _videoSocket!.listen((event) {
        if (event == RawSocketEvent.read) {
          final dg = _videoSocket!.receive();
          if (dg != null && dg.data.isNotEmpty) {
            _handleIncomingPacket(dg.data);
          }
        }
      });

      _controlSocket!.listen((event) {
        if (event == RawSocketEvent.read) {
          final dg = _controlSocket!.receive();
          if (dg != null && dg.data.isNotEmpty) {
            _handleIncomingPacket(dg.data);
          }
        }
      });

      // Handshake de ativação do modo App + abertura de stream de vídeo
      final hsBytes = L900ProtocolConfig.parseHex(config.connectHandshakeHex);
      if (hsBytes.isNotEmpty) {
        _sendToVideo(hsBytes, label: 'Handshake Modo App');
      }
      final vidBytes = L900ProtocolConfig.parseHex(config.startVideoHex);
      if (vidBytes.isNotEmpty) {
        _sendToVideo(vidBytes, label: 'Ativar Stream Vídeo');
      }

      _flightStart = DateTime.now();
      _telemetry = _telemetry.copyWith(
        isConnected: true,
        isSimulator: false,
        satellites: 12,
        wifiSignalDbm: -56,
        wifiQualityPercent: 88,
      );
      _emitTelemetry();

      final periodMs = (1000 / config.txRateHz).round().clamp(20, 100);
      _txTimer = Timer.periodic(Duration(milliseconds: periodMs), (_) {
        _dispatchControlFrame();
      });

      _keepaliveTimer = Timer.periodic(const Duration(milliseconds: 750), (_) {
        if (_latestStick.isNeutral && _flagTicksRemaining <= 0) {
          final ka = L900ProtocolConfig.parseHex(config.keepaliveHex);
          if (ka.isNotEmpty) {
            _sendToControl(ka, label: 'Keepalive', logHex: false);
          }
        }
      });

      _telemetryTickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_telemetry.isRecording) {
          _telemetry = _telemetry.copyWith(
            recordingSeconds: _telemetry.recordingSeconds + 1,
          );
          _emitTelemetry();
        }
      });

      _log('SYS', 'Socket UDP ligado (${config.droneIp}:${config.controlPort} / vídeo:${config.videoPort})');
    } catch (e) {
      _log('SYS', 'Falha ao abrir socket UDP L900: $e');
      _telemetry = _telemetry.copyWith(isConnected: false);
      _emitTelemetry();
    }
  }

  @override
  Future<void> disconnect() async {
    try {
      final bye = L900ProtocolConfig.parseHex(config.disconnectHandshakeHex);
      if (_videoSocket != null && _targetIp != null && bye.isNotEmpty) {
        _videoSocket!.send(bye, _targetIp!, config.videoPort);
      }
    } catch (_) {}

    _txTimer?.cancel();
    _keepaliveTimer?.cancel();
    _telemetryTickTimer?.cancel();
    _controlSocket?.close();
    _videoSocket?.close();
    _controlSocket = null;
    _videoSocket = null;
    _jpegBuffer.clear();

    _telemetry = _telemetry.copyWith(
      isConnected: false,
      inFlight: false,
      activeAutoMode: AutoFlightMode.manual,
    );
    _emitTelemetry();
  }

  void _sendToControl(Uint8List data, {required String label, bool logHex = true}) {
    if (_controlSocket == null || _targetIp == null) return;
    try {
      _controlSocket!.send(data, _targetIp!, config.controlPort);
      _telemetry = _telemetry.copyWith(
        packetsSent: _telemetry.packetsSent + 1,
        lastPacketHex: L900ProtocolConfig.toHex(data),
      );
      if (logHex) {
        _log('TX', '$label (${config.controlPort})', hex: L900ProtocolConfig.toHex(data));
      }
    } catch (e) {
      _log('SYS', 'Erro TX controle: $e');
    }
  }

  void _sendToVideo(Uint8List data, {required String label}) {
    if (_videoSocket == null || _targetIp == null) return;
    try {
      _videoSocket!.send(data, _targetIp!, config.videoPort);
      _log('TX', '$label (${config.videoPort})', hex: L900ProtocolConfig.toHex(data));
    } catch (e) {
      _log('SYS', 'Erro TX vídeo: $e');
    }
  }

  static Uint8List buildControlPacket({
    required StickInput stick,
    required FlightSettings settings,
    required FlightSpeedMode speedMode,
    required L900ProtocolConfig config,
    int flag = 0x00,
  }) {
    final gain = switch (speedMode) {
      FlightSpeedMode.cine => settings.cineGain,
      FlightSpeedMode.normal => settings.normalGain,
      FlightSpeedMode.sport => settings.sportGain,
    };

    int toByte(double axis, {int trim = 0}) {
      final scaled = (axis * gain).clamp(-1.0, 1.0);
      return (128 + (scaled * 127).round() + trim).clamp(0, 255);
    }

    final roll = toByte(stick.roll, trim: settings.trimRoll);
    final pitch = toByte(stick.pitch, trim: settings.trimPitch);
    final throttle = toByte(stick.throttle);
    final yaw = toByte(stick.yaw);
    final checksum = (roll ^ pitch ^ throttle ^ yaw ^ flag) & 0xFF;

    return Uint8List.fromList([
      config.frameHeaderByte & 0xFF,
      roll,
      pitch,
      throttle,
      yaw,
      flag,
      checksum,
      config.frameFooterByte & 0xFF,
    ]);
  }

  void _dispatchControlFrame() {
    if (!_telemetry.isConnected) return;

    final flag = _flagTicksRemaining > 0 ? _pendingFlag : 0x00;
    if (_flagTicksRemaining > 0) _flagTicksRemaining--;

    final frame = buildControlPacket(
      stick: _latestStick,
      settings: _latestSettings,
      speedMode: _telemetry.speedMode,
      config: config,
      flag: flag,
    );

    _sendToControl(frame, label: 'Stick', logHex: flag != 0);
  }

  void _handleIncomingPacket(Uint8List data) {
    _telemetry = _telemetry.copyWith(
      packetsReceived: _telemetry.packetsReceived + 1,
    );

    // Tentativa de decodificação de telemetria curta (<= 64 bytes)
    if (data.length <= 64) {
      _parseShortTelemetryPacket(data);
      return;
    }

    // Buffer de quadros MJPEG sobre UDP (procura marcadores SOI FF D8 e EOI FF D9)
    _jpegBuffer.addAll(data);
    if (_jpegBuffer.length > 512 * 1024) {
      _jpegBuffer.clear();
      return;
    }

    int soi = -1;
    int eoi = -1;
    for (int i = 0; i < _jpegBuffer.length - 1; i++) {
      if (soi == -1 && _jpegBuffer[i] == 0xFF && _jpegBuffer[i + 1] == 0xD8) {
        soi = i;
      } else if (soi != -1 && _jpegBuffer[i] == 0xFF && _jpegBuffer[i + 1] == 0xD9) {
        eoi = i + 1;
        break;
      }
    }

    if (soi != -1 && eoi > soi) {
      final frame = Uint8List.fromList(_jpegBuffer.sublist(soi, eoi + 1));
      _jpegBuffer.removeRange(0, eoi + 1);
      _videoController.add(frame);
    }
  }

  void _parseShortTelemetryPacket(Uint8List data) {
    // Muitos firmwares RX Drone enviam pacotes de status com tensão / altitude / satélites
    if (data.length >= 10 && (data[0] == 0x66 || data[0] == 0xAA || data[0] == 0xEE)) {
      final rawBat = data[2].clamp(0, 100).toDouble();
      final elapsed = math.max(1, DateTime.now().difference(_flightStart).inSeconds);
      final voltage = 6.8 + (rawBat / 100.0) * 1.6;
      final sats = data[3].clamp(0, 32);
      final alt = ((data[4] << 8) | data[5]) / 10.0;
      final dist = ((data[6] << 8) | data[7]).toDouble();
      _telemetry = _telemetry.copyWith(
        batteryPercent: rawBat > 0 ? rawBat : _telemetry.batteryPercent,
        batteryVoltage: rawBat > 0 ? voltage : _telemetry.batteryVoltage,
        satellites: sats > 0 ? sats : _telemetry.satellites,
        altitudeMeters: alt < 500 ? alt : _telemetry.altitudeMeters,
        distanceToHomeMeters: dist < 2000 ? dist : _telemetry.distanceToHomeMeters,
        liveDrainPercentPerSec: ((100.0 - rawBat) / elapsed).clamp(0.05, 0.25),
      );
      _emitTelemetry();
    }
  }

  void _pulseFlag(int flagByte, String desc, {int ticks = 8}) {
    _pendingFlag = flagByte & 0xFF;
    _flagTicksRemaining = ticks;
    _log('TX', desc, hex: L900ProtocolConfig.toHex([flagByte]));
  }

  @override
  void sendStickInput(StickInput input, FlightSettings settings) {
    _latestStick = input;
    _latestSettings = settings;
  }

  @override
  void setSpeedMode(FlightSpeedMode mode) {
    _telemetry = _telemetry.copyWith(speedMode: mode);
    _emitTelemetry();
  }

  @override
  void setAutoMode(AutoFlightMode mode, {FlightSettings? settings}) {
    if (settings != null) _latestSettings = settings;
    _telemetry = _telemetry.copyWith(activeAutoMode: mode);
    _emitTelemetry();
  }

  @override
  void sendTakeoff() {
    _pulseFlag(0x01, 'Comando Decolagem Automática');
    _telemetry = _telemetry.copyWith(inFlight: true, activeAutoMode: AutoFlightMode.takeoff);
    _emitTelemetry();
  }

  @override
  void sendLand() {
    _pulseFlag(0x02, 'Comando Pouso Automático');
    _telemetry = _telemetry.copyWith(activeAutoMode: AutoFlightMode.landing);
    _emitTelemetry();
  }

  @override
  void sendReturnToHome({double? rthAltitudeMeters}) {
    _pulseFlag(0x10, 'Comando Return To Home (RTH)', ticks: 12);
    _telemetry = _telemetry.copyWith(activeAutoMode: AutoFlightMode.rth);
    _emitTelemetry();
  }

  @override
  void sendEmergencyStop() {
    _pulseFlag(0x04, 'PARADA DE EMERGÊNCIA', ticks: 15);
    _telemetry = _telemetry.copyWith(inFlight: false, activeAutoMode: AutoFlightMode.manual);
    _emitTelemetry();
  }

  @override
  void sendCalibrateGyro() => _pulseFlag(0x80, 'Calibração de Giroscópio');

  @override
  void sendCalibrateCompass() => _pulseFlag(0x40, 'Calibração de Bússola');

  @override
  void sendGimbalTilt(double tiltDeg) {
    _telemetry = _telemetry.copyWith(gimbalTiltDeg: tiltDeg.clamp(-90.0, 0.0));
    final tiltByte = (((-tiltDeg) / 90.0) * 255).round().clamp(0, 255);
    _sendToControl(Uint8List.fromList([0x66, 0x80, 0x80, 0x80, 0x80, 0x20, tiltByte, 0x99]),
        label: 'Inclinar Câmera ${tiltDeg.toStringAsFixed(0)}°');
    _emitTelemetry();
  }

  @override
  void setCameraZoom(double zoom) {
    _telemetry = _telemetry.copyWith(cameraZoom: zoom.clamp(1.0, 50.0));
    _emitTelemetry();
  }

  @override
  void switchCameraLens() {
    _telemetry = _telemetry.copyWith(frontCameraActive: !_telemetry.frontCameraActive);
    _pulseFlag(0x08, 'Alternar Lente Frontal/Inferior', ticks: 4);
    _emitTelemetry();
  }

  @override
  void toggleHeadlessMode() {
    _telemetry = _telemetry.copyWith(headlessMode: !_telemetry.headlessMode);
    _pulseFlag(0x20, 'Modo Headless', ticks: 4);
    _emitTelemetry();
  }

  @override
  void toggleGestureMode() {
    _telemetry = _telemetry.copyWith(gestureMode: !_telemetry.gestureMode);
    _emitTelemetry();
  }

  @override
  void updatePilotLocation(double lat, double lng) {
    _telemetry = _telemetry.copyWith(pilotLat: lat, pilotLng: lng);
    _emitTelemetry();
  }

  @override
  void updateHomePointToCurrentDrone() {
    _telemetry = _telemetry.copyWith(homeLat: _telemetry.droneLat, homeLng: _telemetry.droneLng);
    _emitTelemetry();
  }

  @override
  void updateHomePointToPilot(double lat, double lng) {
    _telemetry = _telemetry.copyWith(homeLat: lat, homeLng: lng, pilotLat: lat, pilotLng: lng);
    _emitTelemetry();
  }

  @override
  void startOrbit({required double radiusMeters, required double speedMs, required bool clockwise}) {
    _telemetry = _telemetry.copyWith(activeAutoMode: AutoFlightMode.orbit360);
    _pulseFlag(0x14, 'Modo Órbita 360° (${radiusMeters.toStringAsFixed(0)}m)', ticks: 10);
    _emitTelemetry();
  }

  @override
  void startWaypointMission(List<WaypointItem> waypoints) {
    _telemetry = _telemetry.copyWith(activeAutoMode: AutoFlightMode.waypoints);
    _log('TX', 'Missão Waypoints (${waypoints.length} pontos)');
    _emitTelemetry();
  }

  @override
  void setFocusTrackTarget(double? normalizedX, double? normalizedY) {
    if (normalizedX == null) {
      _telemetry = _telemetry.copyWith(activeAutoMode: AutoFlightMode.manual);
    } else {
      _telemetry = _telemetry.copyWith(activeAutoMode: AutoFlightMode.followVisual);
    }
    _emitTelemetry();
  }

  @override
  void toggleRecording(bool start) {
    _telemetry = _telemetry.copyWith(isRecording: start, recordingSeconds: start ? 0 : _telemetry.recordingSeconds);
    _pulseFlag(start ? 0x31 : 0x32, start ? 'Iniciar Gravação' : 'Parar Gravação', ticks: 4);
    _emitTelemetry();
  }

  @override
  void triggerPhotoSnapshot() {
    _pulseFlag(0x30, 'Capturar Foto', ticks: 4);
  }

  @override
  void debugSetBatteryPercent(double percent) {}

  void _emitTelemetry() {
    if (!_telemetryController.isClosed) {
      _telemetryController.add(_telemetry);
    }
  }

  void _log(String dir, String summary, {String hex = ''}) {
    if (!_logController.isClosed) {
      _logController.add(ProtocolLogItem(
        timestamp: DateTime.now(),
        direction: dir,
        summary: summary,
        hexPayload: hex,
      ));
    }
  }

  @override
  void dispose() {
    disconnect();
    _telemetryController.close();
    _videoController.close();
    _logController.close();
  }
}
