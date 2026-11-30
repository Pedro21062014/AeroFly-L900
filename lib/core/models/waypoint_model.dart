enum WaypointAction { none, takePhoto, startVideo, stopVideo, hover3s }

class WaypointItem {
  final int index;
  final double eastMeters;
  final double northMeters;
  final double altitudeMeters;
  final double speedMs;
  final int hoverSeconds;
  final double gimbalTiltDeg;
  final WaypointAction action;

  const WaypointItem({
    required this.index,
    required this.eastMeters,
    required this.northMeters,
    this.altitudeMeters = 30.0,
    this.speedMs = 4.5,
    this.hoverSeconds = 2,
    this.gimbalTiltDeg = -18.0,
    this.action = WaypointAction.none,
  });

  WaypointItem copyWith({
    int? index,
    double? eastMeters,
    double? northMeters,
    double? altitudeMeters,
    double? speedMs,
    int? hoverSeconds,
    double? gimbalTiltDeg,
    WaypointAction? action,
  }) {
    return WaypointItem(
      index: index ?? this.index,
      eastMeters: eastMeters ?? this.eastMeters,
      northMeters: northMeters ?? this.northMeters,
      altitudeMeters: altitudeMeters ?? this.altitudeMeters,
      speedMs: speedMs ?? this.speedMs,
      hoverSeconds: hoverSeconds ?? this.hoverSeconds,
      gimbalTiltDeg: gimbalTiltDeg ?? this.gimbalTiltDeg,
      action: action ?? this.action,
    );
  }
}
