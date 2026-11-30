class FlightLogEntry {
  final String id;
  final DateTime timestamp;
  final int durationSeconds;
  final double maxDistanceMeters;
  final double maxAltitudeMeters;
  final double endBatteryPercent;
  final double lastLat;
  final double lastLng;
  final bool triggeredAutoRth;
  final String modeLabel;

  const FlightLogEntry({
    required this.id,
    required this.timestamp,
    required this.durationSeconds,
    required this.maxDistanceMeters,
    required this.maxAltitudeMeters,
    required this.endBatteryPercent,
    required this.lastLat,
    required this.lastLng,
    this.triggeredAutoRth = false,
    this.modeLabel = 'Simulador L900',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'ts': timestamp.toIso8601String(),
        'dur': durationSeconds,
        'maxD': maxDistanceMeters,
        'maxH': maxAltitudeMeters,
        'bat': endBatteryPercent,
        'lat': lastLat,
        'lng': lastLng,
        'rth': triggeredAutoRth,
        'mode': modeLabel,
      };

  factory FlightLogEntry.fromJson(Map<String, dynamic> m) => FlightLogEntry(
        id: m['id'] as String? ?? '',
        timestamp: DateTime.tryParse(m['ts'] as String? ?? '') ?? DateTime.now(),
        durationSeconds: (m['dur'] as num?)?.toInt() ?? 0,
        maxDistanceMeters: (m['maxD'] as num?)?.toDouble() ?? 0,
        maxAltitudeMeters: (m['maxH'] as num?)?.toDouble() ?? 0,
        endBatteryPercent: (m['bat'] as num?)?.toDouble() ?? 0,
        lastLat: (m['lat'] as num?)?.toDouble() ?? -22.5762,
        lastLng: (m['lng'] as num?)?.toDouble() ?? -44.9628,
        triggeredAutoRth: m['rth'] as bool? ?? false,
        modeLabel: m['mode'] as String? ?? 'L900 Pro',
      );
}

class AlbumMediaItem {
  final String id;
  final bool isVideo;
  final DateTime capturedAt;
  final int durationSeconds;
  final String resolution;
  final bool isFavorite;
  final String srtPreview;
  final double altitudeMeters;
  final double distanceMeters;

  const AlbumMediaItem({
    required this.id,
    required this.isVideo,
    required this.capturedAt,
    this.durationSeconds = 0,
    this.resolution = '4K 25fps',
    this.isFavorite = false,
    this.srtPreview = '',
    this.altitudeMeters = 0,
    this.distanceMeters = 0,
  });

  AlbumMediaItem copyWith({bool? isFavorite}) => AlbumMediaItem(
        id: id,
        isVideo: isVideo,
        capturedAt: capturedAt,
        durationSeconds: durationSeconds,
        resolution: resolution,
        isFavorite: isFavorite ?? this.isFavorite,
        srtPreview: srtPreview,
        altitudeMeters: altitudeMeters,
        distanceMeters: distanceMeters,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'vid': isVideo,
        'ts': capturedAt.toIso8601String(),
        'dur': durationSeconds,
        'res': resolution,
        'fav': isFavorite,
        'srt': srtPreview,
        'h': altitudeMeters,
        'd': distanceMeters,
      };

  factory AlbumMediaItem.fromJson(Map<String, dynamic> m) => AlbumMediaItem(
        id: m['id'] as String? ?? '',
        isVideo: m['vid'] as bool? ?? false,
        capturedAt: DateTime.tryParse(m['ts'] as String? ?? '') ?? DateTime.now(),
        durationSeconds: (m['dur'] as num?)?.toInt() ?? 0,
        resolution: m['res'] as String? ?? '4K 25fps',
        isFavorite: m['fav'] as bool? ?? false,
        srtPreview: m['srt'] as String? ?? '',
        altitudeMeters: (m['h'] as num?)?.toDouble() ?? 0,
        distanceMeters: (m['d'] as num?)?.toDouble() ?? 0,
      );
}
