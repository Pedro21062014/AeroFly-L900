import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' show Offset;
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../models/drone_telemetry.dart';
import '../models/flight_log.dart';
import '../models/flight_settings.dart';
import '../models/waypoint_model.dart';
import '../protocol/drone_protocol_adapter.dart';
import '../protocol/l900_protocol_config.dart';
import '../protocol/l900_udp_adapter.dart';
import '../protocol/simulator_drone_adapter.dart';
import 'smart_battery_rth_manager.dart';
import 'storage_manager.dart';

class DroneController extends ChangeNotifier {
  final StorageManager _storage = StorageManager();
  final SmartBatteryRthManager _rthManager = SmartBatteryRthManager();

  late SimulatorDroneAdapter _simAdapter;
  late L900UdpAdapter _udpAdapter;
  late DroneProtocolAdapter _activeAdapter;

  DroneTelemetry _telemetry = const DroneTelemetry();
  FlightSettings _settings = const FlightSettings();
  L900ProtocolConfig _protocolConfig = const L900ProtocolConfig();
  late BatteryRthAssessment _batteryAssessment;

  List<FlightLogEntry> _flightLogs = [];
  List<AlbumMediaItem> _albumItems = [];
  final List<ProtocolLogItem> _protocolLogs = [];
  List<WaypointItem> _waypoints = [];

  Uint8List? _latestVideoFrame;
  StreamSubscription<DroneTelemetry>? _telSub;
  StreamSubscription<Uint8List>? _vidSub;
  StreamSubscription<ProtocolLogItem>? _logSub;
  StreamSubscription<Position>? _gpsSub;

  // Contagem regressiva de Auto-RTH preditivo
  int? _autoRthCountdownSec;
  bool _autoRthSuppressedThisFlight = false;
  Timer? _countdownTimer;

  // Estatísticas do voo atual
  DateTime? _currentFlightStart;
  double _currentMaxDist = 0.0;
  double _currentMaxAlt = 0.0;
  bool _currentFlightHadAutoRth = false;

  // FocusTrack box normalizada
  Offset? _focusTrackBoxNormalized;

  DroneController() {
    _simAdapter = SimulatorDroneAdapter();
    _udpAdapter = L900UdpAdapter();
    _activeAdapter = _simAdapter;
    _batteryAssessment = _rthManager.evaluate(telemetry: _telemetry, settings: _settings);
  }

  DroneTelemetry get telemetry => _telemetry;
  FlightSettings get settings => _settings;
  L900ProtocolConfig get protocolConfig => _protocolConfig;
  BatteryRthAssessment get batteryAssessment => _batteryAssessment;
  List<FlightLogEntry> get flightLogs => List.unmodifiable(_flightLogs);
  List<AlbumMediaItem> get albumItems => List.unmodifiable(_albumItems);
  List<ProtocolLogItem> get protocolLogs => List.unmodifiable(_protocolLogs);
  List<WaypointItem> get waypoints => List.unmodifiable(_waypoints);
  Uint8List? get latestVideoFrame => _latestVideoFrame;
  int? get autoRthCountdownSec => _autoRthCountdownSec;
  Offset? get focusTrackBoxNormalized => _focusTrackBoxNormalized;

  Future<void> initialize() async {
    _settings = await _storage.loadSettings();
    _protocolConfig = await _storage.loadProtocolConfig();
    _udpAdapter.updateConfig(_protocolConfig);
    _flightLogs = await _storage.loadFlightLogs();
    _albumItems = await _storage.loadAlbum();

    _bindAdapter(_settings.useSimulator ? _simAdapter : _udpAdapter);
    await _activeAdapter.connect();
    _startPilotGpsListener();
    notifyListeners();
  }

  void _bindAdapter(DroneProtocolAdapter adapter) {
    _telSub?.cancel();
    _vidSub?.cancel();
    _logSub?.cancel();

    _activeAdapter = adapter;
    _telSub = adapter.telemetryStream.listen(_onTelemetry);
    _vidSub = adapter.videoFrameStream.listen((frame) {
      _latestVideoFrame = frame;
      notifyListeners();
    });
    _logSub = adapter.logStream.listen((entry) {
      _protocolLogs.insert(0, entry);
      if (_protocolLogs.length > 80) _protocolLogs.removeLast();
      notifyListeners();
    });
  }

  void _onTelemetry(DroneTelemetry t) {
    final wasInFlight = _telemetry.inFlight;
    _telemetry = t;

    if (!wasInFlight && t.inFlight) {
      _currentFlightStart = DateTime.now();
      _currentMaxDist = 0.0;
      _currentMaxAlt = 0.0;
      _currentFlightHadAutoRth = false;
      _autoRthSuppressedThisFlight = false;
    }

    if (t.inFlight) {
      if (t.distanceToHomeMeters > _currentMaxDist) _currentMaxDist = t.distanceToHomeMeters;
      if (t.altitudeMeters > _currentMaxAlt) _currentMaxAlt = t.altitudeMeters;
    }

    if (wasInFlight && !t.inFlight && _currentFlightStart != null) {
      _recordCompletedFlight();
      _cancelAutoRthCountdown();
    }

    _batteryAssessment = _rthManager.evaluate(telemetry: _telemetry, settings: _settings);

    // Gatilho automático inteligente de RTH (Bateria x Distância x Altura)
    if (_settings.smartBatteryRthEnabled &&
        _telemetry.inFlight &&
        _telemetry.activeAutoMode != AutoFlightMode.rth &&
        _telemetry.activeAutoMode != AutoFlightMode.landing &&
        !_autoRthSuppressedThisFlight &&
        _batteryAssessment.level == BatteryRthLevel.critical) {
      _startAutoRthCountdown();
    } else if (_batteryAssessment.level != BatteryRthLevel.critical && _autoRthCountdownSec != null) {
      _cancelAutoRthCountdown();
    }

    notifyListeners();
  }

  void _startAutoRthCountdown() {
    if (_autoRthCountdownSec != null) return;
    _autoRthCountdownSec = 5;
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_autoRthCountdownSec == null) {
        timer.cancel();
        return;
      }
      if (_autoRthCountdownSec! <= 1) {
        timer.cancel();
        _autoRthCountdownSec = null;
        _currentFlightHadAutoRth = true;
        triggerReturnToHome();
      } else {
        _autoRthCountdownSec = _autoRthCountdownSec! - 1;
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void cancelAutoRthCountdown() {
    _autoRthSuppressedThisFlight = true;
    _cancelAutoRthCountdown();
    notifyListeners();
  }

  void _cancelAutoRthCountdown() {
    _countdownTimer?.cancel();
    _autoRthCountdownSec = null;
  }

  Future<void> _recordCompletedFlight() async {
    final start = _currentFlightStart;
    _currentFlightStart = null;
    if (start == null) return;
    final dur = DateTime.now().difference(start).inSeconds.clamp(1, 7200);
    final log = FlightLogEntry(
      id: 'log-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      durationSeconds: dur,
      maxDistanceMeters: _currentMaxDist,
      maxAltitudeMeters: _currentMaxAlt,
      endBatteryPercent: _telemetry.batteryPercent,
      lastLat: _telemetry.droneLat,
      lastLng: _telemetry.droneLng,
      triggeredAutoRth: _currentFlightHadAutoRth,
      modeLabel: _telemetry.isSimulator ? 'Simulador L900' : 'L900 Pro Wi-Fi',
    );
    _flightLogs.insert(0, log);
    if (_flightLogs.length > 50) _flightLogs.removeLast();
    await _storage.saveFlightLogs(_flightLogs);
  }

  Future<void> _startPilotGpsListener() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      _activeAdapter.updatePilotLocation(pos.latitude, pos.longitude);
      _gpsSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 2,
        ),
      ).listen((p) {
        _activeAdapter.updatePilotLocation(p.latitude, p.longitude);
      });
    } catch (_) {
      // Sem permissão ou emulador: mantém coordenadas padrão com segurança
    }
  }

  Future<void> switchConnectionMode({required bool useSimulator}) async {
    updateSettings(_settings.copyWith(useSimulator: useSimulator));
    await _activeAdapter.disconnect();
    _latestVideoFrame = null;
    _bindAdapter(useSimulator ? _simAdapter : _udpAdapter);
    await _activeAdapter.connect();
    notifyListeners();
  }

  Future<void> reconnect() async {
    await _activeAdapter.disconnect();
    await _activeAdapter.connect();
    notifyListeners();
  }

  void updateSettings(FlightSettings newSettings) {
    _settings = newSettings;
    _storage.saveSettings(newSettings);
    _batteryAssessment = _rthManager.evaluate(telemetry: _telemetry, settings: _settings);
    notifyListeners();
  }

  void updateProtocolConfig(L900ProtocolConfig newConfig) {
    _protocolConfig = newConfig;
    _udpAdapter.updateConfig(newConfig);
    _storage.saveProtocolConfig(newConfig);
    notifyListeners();
  }

  // Comandos de Pilotagem & Modos
  void sendSticks(StickInput input) => _activeAdapter.sendStickInput(input, _settings);

  void setSpeedMode(FlightSpeedMode mode) => _activeAdapter.setSpeedMode(mode);

  void triggerTakeoff() => _activeAdapter.sendTakeoff();

  void triggerLand() => _activeAdapter.sendLand();

  void triggerReturnToHome() {
    _currentFlightHadAutoRth = true;
    _activeAdapter.sendReturnToHome(rthAltitudeMeters: _settings.autoRthAltitudeMeters);
  }

  void triggerEmergencyStop() => _activeAdapter.sendEmergencyStop();

  void stopAutoMode() {
    _focusTrackBoxNormalized = null;
    _activeAdapter.setAutoMode(AutoFlightMode.manual, settings: _settings);
  }

  void startFollowGps() {
    _activeAdapter.setAutoMode(AutoFlightMode.followGps, settings: _settings);
  }

  void startOrbit360() {
    _activeAdapter.startOrbit(
      radiusMeters: _settings.orbitRadiusMeters,
      speedMs: _settings.orbitSpeedMs,
      clockwise: _settings.orbitClockwise,
    );
  }

  void startQuickShot(AutoFlightMode quickShotMode) {
    _activeAdapter.setAutoMode(quickShotMode, settings: _settings);
  }

  void setFocusTrackTarget(Offset? normPos) {
    _focusTrackBoxNormalized = normPos;
    _activeAdapter.setFocusTrackTarget(normPos?.dx, normPos?.dy);
    notifyListeners();
  }

  void setWaypoints(List<WaypointItem> list) {
    _waypoints = List.of(list);
    notifyListeners();
  }

  void launchWaypointMission() {
    if (_waypoints.isEmpty) return;
    _activeAdapter.startWaypointMission(_waypoints);
  }

  void calibrateGyro() => _activeAdapter.sendCalibrateGyro();
  void calibrateCompass() => _activeAdapter.sendCalibrateCompass();
  void setGimbalTilt(double deg) => _activeAdapter.sendGimbalTilt(deg);
  void setCameraZoom(double z) => _activeAdapter.setCameraZoom(z);
  void switchCameraLens() => _activeAdapter.switchCameraLens();
  void toggleHeadless() => _activeAdapter.toggleHeadlessMode();
  void toggleGesture() => _activeAdapter.toggleGestureMode();

  void updateHomeToCurrentDrone() => _activeAdapter.updateHomePointToCurrentDrone();
  void updateHomeToPilot() => _activeAdapter.updateHomePointToPilot(_telemetry.pilotLat, _telemetry.pilotLng);

  void capturePhoto() {
    _activeAdapter.triggerPhotoSnapshot();
    final item = AlbumMediaItem(
      id: 'photo-${DateTime.now().millisecondsSinceEpoch}',
      isVideo: false,
      capturedAt: DateTime.now(),
      resolution: '${_settings.photoAspect} ${_settings.photoFormat}',
      altitudeMeters: _telemetry.altitudeMeters,
      distanceMeters: _telemetry.distanceToHomeMeters,
      srtPreview:
          'H:${_telemetry.altitudeMeters.toStringAsFixed(1)}m D:${_telemetry.distanceToHomeMeters.toStringAsFixed(0)}m BAT:${_telemetry.batteryPercent.toStringAsFixed(0)}% (${_telemetry.batteryVoltage.toStringAsFixed(2)}V)',
    );
    _albumItems.insert(0, item);
    _storage.saveAlbum(_albumItems);
    notifyListeners();
  }

  void toggleRecording() {
    final starting = !_telemetry.isRecording;
    final recSec = _telemetry.recordingSeconds;
    _activeAdapter.toggleRecording(starting);
    if (!starting) {
      final item = AlbumMediaItem(
        id: 'vid-${DateTime.now().millisecondsSinceEpoch}',
        isVideo: true,
        capturedAt: DateTime.now(),
        durationSeconds: recSec < 1 ? 1 : recSec,
        resolution: '${_settings.videoResolution} ${_settings.videoFps}fps ${_settings.videoCodec}',
        altitudeMeters: _telemetry.altitudeMeters,
        distanceMeters: _telemetry.distanceToHomeMeters,
        srtPreview:
            '00:00:${recSec.toString().padLeft(2, '0')} H:${_telemetry.altitudeMeters.toStringAsFixed(1)}m D:${_telemetry.distanceToHomeMeters.toStringAsFixed(0)}m BAT:${_telemetry.batteryPercent.toStringAsFixed(0)}% GPS:${_telemetry.satellites}',
      );
      _albumItems.insert(0, item);
      _storage.saveAlbum(_albumItems);
    }
    notifyListeners();
  }

  void toggleFavoriteMedia(String id) {
    _albumItems = _albumItems
        .map((e) => e.id == id ? e.copyWith(isFavorite: !e.isFavorite) : e)
        .toList();
    _storage.saveAlbum(_albumItems);
    notifyListeners();
  }

  void deleteMedia(String id) {
    _albumItems.removeWhere((e) => e.id == id);
    _storage.saveAlbum(_albumItems);
    notifyListeners();
  }

  void clearAlbumCacheDemo() {
    _protocolLogs.clear();
    notifyListeners();
  }

  void debugDrainBattery(double percent) {
    _activeAdapter.debugSetBatteryPercent(percent);
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _gpsSub?.cancel();
    _telSub?.cancel();
    _vidSub?.cancel();
    _logSub?.cancel();
    _simAdapter.dispose();
    _udpAdapter.dispose();
    super.dispose();
  }
}
