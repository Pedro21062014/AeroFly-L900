import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/flight_log.dart';
import '../models/flight_settings.dart';
import '../protocol/l900_protocol_config.dart';

class StorageManager {
  static const _kSettingsKey = 'aerofly_settings_v1';
  static const _kProtocolKey = 'aerofly_protocol_v1';
  static const _kLogsKey = 'aerofly_flight_logs_v1';
  static const _kAlbumKey = 'aerofly_album_v1';

  Future<FlightSettings> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kSettingsKey);
      if (raw == null) return const FlightSettings();
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return FlightSettings(
        obstacleAction: ObstacleAvoidanceAction.values[(m['obsAct'] as int? ?? 0).clamp(0, 2)],
        bypassOption: BypassingOption.values[(m['bypOpt'] as int? ?? 0).clamp(0, 1)],
        autoRthAltitudeMeters: (m['rthAlt'] as num?)?.toDouble() ?? 35.0,
        smartBatteryRthEnabled: m['smartRth'] as bool? ?? true,
        rthSafetyReservePercent: (m['rthRes'] as num?)?.toDouble() ?? 15.0,
        maxAltitudeMeters: (m['maxAlt'] as num?)?.toDouble() ?? 120.0,
        maxDistanceMeters: (m['maxDist'] as num?)?.toDouble() ?? 800.0,
        useMetricUnits: m['metric'] as bool? ?? true,
        stickMode: m['stickMode'] as int? ?? 2,
        showVirtualJoysticks: m['vSticks'] as bool? ?? true,
        subjectScanning: m['subjScan'] as bool? ?? true,
        cineGain: (m['cineG'] as num?)?.toDouble() ?? 0.35,
        normalGain: (m['normG'] as num?)?.toDouble() ?? 0.65,
        sportGain: (m['sprtG'] as num?)?.toDouble() ?? 1.0,
        videoResolution: m['vidRes'] as String? ?? '4K',
        videoFps: m['vidFps'] as int? ?? 25,
        videoCodec: m['codec'] as String? ?? 'H.265',
        antiFlicker: m['antiFlicker'] as String? ?? '60Hz',
        showHistogram: m['hist'] as bool? ?? true,
        showGridlines: m['grid'] as bool? ?? true,
        show916Guide: m['g916'] as bool? ?? false,
        saveSrtTelemetry: m['srt'] as bool? ?? true,
        frequencyBand: m['freq'] as String? ?? '5.8G',
        useSimulator: m['sim'] as bool? ?? true,
      );
    } catch (_) {
      return const FlightSettings();
    }
  }

  Future<void> saveSettings(FlightSettings s) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kSettingsKey,
        jsonEncode({
          'obsAct': s.obstacleAction.index,
          'bypOpt': s.bypassOption.index,
          'rthAlt': s.autoRthAltitudeMeters,
          'smartRth': s.smartBatteryRthEnabled,
          'rthRes': s.rthSafetyReservePercent,
          'maxAlt': s.maxAltitudeMeters,
          'maxDist': s.maxDistanceMeters,
          'metric': s.useMetricUnits,
          'stickMode': s.stickMode,
          'vSticks': s.showVirtualJoysticks,
          'subjScan': s.subjectScanning,
          'cineG': s.cineGain,
          'normG': s.normalGain,
          'sprtG': s.sportGain,
          'vidRes': s.videoResolution,
          'vidFps': s.videoFps,
          'codec': s.videoCodec,
          'antiFlicker': s.antiFlicker,
          'hist': s.showHistogram,
          'grid': s.showGridlines,
          'g916': s.show916Guide,
          'srt': s.saveSrtTelemetry,
          'freq': s.frequencyBand,
          'sim': s.useSimulator,
        }),
      );
    } catch (_) {}
  }

  Future<L900ProtocolConfig> loadProtocolConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kProtocolKey);
      if (raw == null) return const L900ProtocolConfig();
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return L900ProtocolConfig(
        profileName: m['name'] as String? ?? 'L900 Pro Personalizado',
        droneIp: m['ip'] as String? ?? '192.168.4.153',
        controlPort: m['cPort'] as int? ?? 8090,
        videoPort: m['vPort'] as int? ?? 8080,
        connectHandshakeHex: m['hs'] as String? ?? '42 76',
        disconnectHandshakeHex: m['bye'] as String? ?? '42 77',
        startVideoHex: m['vid'] as String? ?? 'EF 00 04 00',
        keepaliveHex: m['ka'] as String? ?? 'AA 80 80 00 80 00 80 55',
      );
    } catch (_) {
      return const L900ProtocolConfig();
    }
  }

  Future<void> saveProtocolConfig(L900ProtocolConfig c) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kProtocolKey,
        jsonEncode({
          'name': c.profileName,
          'ip': c.droneIp,
          'cPort': c.controlPort,
          'vPort': c.videoPort,
          'hs': c.connectHandshakeHex,
          'bye': c.disconnectHandshakeHex,
          'vid': c.startVideoHex,
          'ka': c.keepaliveHex,
        }),
      );
    } catch (_) {}
  }

  Future<List<FlightLogEntry>> loadFlightLogs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kLogsKey);
      if (raw == null) return _defaultDemoLogs();
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => FlightLogEntry.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return _defaultDemoLogs();
    }
  }

  Future<void> saveFlightLogs(List<FlightLogEntry> logs) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLogsKey, jsonEncode(logs.map((e) => e.toJson()).toList()));
    } catch (_) {}
  }

  Future<List<AlbumMediaItem>> loadAlbum() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kAlbumKey);
      if (raw == null) return _defaultAlbumItems();
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => AlbumMediaItem.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return _defaultAlbumItems();
    }
  }

  Future<void> saveAlbum(List<AlbumMediaItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kAlbumKey, jsonEncode(items.map((e) => e.toJson()).toList()));
    } catch (_) {}
  }

  List<FlightLogEntry> _defaultDemoLogs() => [
        FlightLogEntry(
          id: 'log-1',
          timestamp: DateTime.now().subtract(const Duration(days: 1, hours: 3)),
          durationSeconds: 742,
          maxDistanceMeters: 218.4,
          maxAltitudeMeters: 54.0,
          endBatteryPercent: 26.0,
          lastLat: -22.5762,
          lastLng: -44.9628,
          triggeredAutoRth: true,
          modeLabel: 'L900 Pro • RTH Preditivo',
        ),
      ];

  List<AlbumMediaItem> _defaultAlbumItems() => [
        AlbumMediaItem(
          id: 'med-1',
          isVideo: true,
          capturedAt: DateTime.now().subtract(const Duration(hours: 6)),
          durationSeconds: 38,
          resolution: '4K 25fps H.265',
          isFavorite: true,
          altitudeMeters: 42.5,
          distanceMeters: 115.0,
          srtPreview: '00:00:12 H:42.5m D:115m BAT:74% (7.86V) GPS:20',
        ),
        AlbumMediaItem(
          id: 'med-2',
          isVideo: false,
          capturedAt: DateTime.now().subtract(const Duration(days: 1)),
          resolution: '4096×2160 JPEG',
          altitudeMeters: 61.0,
          distanceMeters: 184.0,
          srtPreview: 'H:61.0m D:184m ISO:100 S:1/500 EV:0.0',
        ),
      ];
}
