enum ObstacleAvoidanceAction { bypass, brake, off }
enum BypassingOption { normal, nifty }
enum GimbalModeOption { follow, fpv }
enum TransmissionDef { hd, smooth }

class FlightSettings {
  // Safety
  final ObstacleAvoidanceAction obstacleAction;
  final BypassingOption bypassOption;
  final double autoRthAltitudeMeters;
  final bool smartBatteryRthEnabled;
  final double rthSafetyReservePercent;
  final double maxAltitudeMeters;
  final double maxDistanceMeters;
  final bool gpsLockRequiredForTakeoff;

  // Control
  final bool useMetricUnits;
  final int stickMode; // 1, 2, 3
  final bool showVirtualJoysticks;
  final bool subjectScanning;
  final GimbalModeOption gimbalMode;
  final double cineGain;
  final double normalGain;
  final double sportGain;
  final int trimRoll; // -16 to +16
  final int trimPitch; // -16 to +16

  // Camera
  final String photoFormat; // JPEG, JPEG+RAW
  final String photoAspect; // 4:3, 16:9
  final String videoResolution; // 4K, 1080p
  final int videoFps; // 25, 30
  final String videoCodec; // H.264, H.265
  final String antiFlicker; // 60Hz, 50Hz, Auto
  final bool showHistogram;
  final bool showGridlines;
  final bool show916Guide;
  final bool showOverexposureZebra;
  final bool saveSrtTelemetry;
  final bool proExposureEnabled;
  final String isoValue; // Auto, 100, 200, 400, 800
  final String shutterSpeed; // Auto, 1/30, 1/60, 1/120, 1/500
  final double evCompensation;
  final int whiteBalanceK;

  // Transmission
  final TransmissionDef liveDefinition;
  final String frequencyBand; // Dual, 2.4G, 5.8G
  final bool autoChannel;
  final int manualChannel;

  // Orbit & Follow defaults
  final double orbitRadiusMeters;
  final double orbitSpeedMs;
  final bool orbitClockwise;
  final double followDistanceMeters;
  final double followAltitudeMeters;

  // App
  final bool useSimulator;
  final String language;

  const FlightSettings({
    this.obstacleAction = ObstacleAvoidanceAction.bypass,
    this.bypassOption = BypassingOption.normal,
    this.autoRthAltitudeMeters = 35.0,
    this.smartBatteryRthEnabled = true,
    this.rthSafetyReservePercent = 15.0,
    this.maxAltitudeMeters = 120.0,
    this.maxDistanceMeters = 800.0,
    this.gpsLockRequiredForTakeoff = false,
    this.useMetricUnits = true,
    this.stickMode = 2,
    this.showVirtualJoysticks = true,
    this.subjectScanning = true,
    this.gimbalMode = GimbalModeOption.follow,
    this.cineGain = 0.35,
    this.normalGain = 0.65,
    this.sportGain = 1.0,
    this.trimRoll = 0,
    this.trimPitch = 0,
    this.photoFormat = 'JPEG',
    this.photoAspect = '16:9',
    this.videoResolution = '4K',
    this.videoFps = 25,
    this.videoCodec = 'H.265',
    this.antiFlicker = '60Hz',
    this.showHistogram = true,
    this.showGridlines = true,
    this.show916Guide = false,
    this.showOverexposureZebra = false,
    this.saveSrtTelemetry = true,
    this.proExposureEnabled = false,
    this.isoValue = 'Auto',
    this.shutterSpeed = 'Auto',
    this.evCompensation = 0.0,
    this.whiteBalanceK = 5500,
    this.liveDefinition = TransmissionDef.hd,
    this.frequencyBand = '5.8G',
    this.autoChannel = true,
    this.manualChannel = 149,
    this.orbitRadiusMeters = 12.0,
    this.orbitSpeedMs = 3.0,
    this.orbitClockwise = true,
    this.followDistanceMeters = 8.0,
    this.followAltitudeMeters = 6.0,
    this.useSimulator = true,
    this.language = 'PT-BR',
  });

  FlightSettings copyWith({
    ObstacleAvoidanceAction? obstacleAction,
    BypassingOption? bypassOption,
    double? autoRthAltitudeMeters,
    bool? smartBatteryRthEnabled,
    double? rthSafetyReservePercent,
    double? maxAltitudeMeters,
    double? maxDistanceMeters,
    bool? gpsLockRequiredForTakeoff,
    bool? useMetricUnits,
    int? stickMode,
    bool? showVirtualJoysticks,
    bool? subjectScanning,
    GimbalModeOption? gimbalMode,
    double? cineGain,
    double? normalGain,
    double? sportGain,
    int? trimRoll,
    int? trimPitch,
    String? photoFormat,
    String? photoAspect,
    String? videoResolution,
    int? videoFps,
    String? videoCodec,
    String? antiFlicker,
    bool? showHistogram,
    bool? showGridlines,
    bool? show916Guide,
    bool? showOverexposureZebra,
    bool? saveSrtTelemetry,
    bool? proExposureEnabled,
    String? isoValue,
    String? shutterSpeed,
    double? evCompensation,
    int? whiteBalanceK,
    TransmissionDef? liveDefinition,
    String? frequencyBand,
    bool? autoChannel,
    int? manualChannel,
    double? orbitRadiusMeters,
    double? orbitSpeedMs,
    bool? orbitClockwise,
    double? followDistanceMeters,
    double? followAltitudeMeters,
    bool? useSimulator,
    String? language,
  }) {
    return FlightSettings(
      obstacleAction: obstacleAction ?? this.obstacleAction,
      bypassOption: bypassOption ?? this.bypassOption,
      autoRthAltitudeMeters: autoRthAltitudeMeters ?? this.autoRthAltitudeMeters,
      smartBatteryRthEnabled: smartBatteryRthEnabled ?? this.smartBatteryRthEnabled,
      rthSafetyReservePercent: rthSafetyReservePercent ?? this.rthSafetyReservePercent,
      maxAltitudeMeters: maxAltitudeMeters ?? this.maxAltitudeMeters,
      maxDistanceMeters: maxDistanceMeters ?? this.maxDistanceMeters,
      gpsLockRequiredForTakeoff: gpsLockRequiredForTakeoff ?? this.gpsLockRequiredForTakeoff,
      useMetricUnits: useMetricUnits ?? this.useMetricUnits,
      stickMode: stickMode ?? this.stickMode,
      showVirtualJoysticks: showVirtualJoysticks ?? this.showVirtualJoysticks,
      subjectScanning: subjectScanning ?? this.subjectScanning,
      gimbalMode: gimbalMode ?? this.gimbalMode,
      cineGain: cineGain ?? this.cineGain,
      normalGain: normalGain ?? this.normalGain,
      sportGain: sportGain ?? this.sportGain,
      trimRoll: trimRoll ?? this.trimRoll,
      trimPitch: trimPitch ?? this.trimPitch,
      photoFormat: photoFormat ?? this.photoFormat,
      photoAspect: photoAspect ?? this.photoAspect,
      videoResolution: videoResolution ?? this.videoResolution,
      videoFps: videoFps ?? this.videoFps,
      videoCodec: videoCodec ?? this.videoCodec,
      antiFlicker: antiFlicker ?? this.antiFlicker,
      showHistogram: showHistogram ?? this.showHistogram,
      showGridlines: showGridlines ?? this.showGridlines,
      show916Guide: show916Guide ?? this.show916Guide,
      showOverexposureZebra: showOverexposureZebra ?? this.showOverexposureZebra,
      saveSrtTelemetry: saveSrtTelemetry ?? this.saveSrtTelemetry,
      proExposureEnabled: proExposureEnabled ?? this.proExposureEnabled,
      isoValue: isoValue ?? this.isoValue,
      shutterSpeed: shutterSpeed ?? this.shutterSpeed,
      evCompensation: evCompensation ?? this.evCompensation,
      whiteBalanceK: whiteBalanceK ?? this.whiteBalanceK,
      liveDefinition: liveDefinition ?? this.liveDefinition,
      frequencyBand: frequencyBand ?? this.frequencyBand,
      autoChannel: autoChannel ?? this.autoChannel,
      manualChannel: manualChannel ?? this.manualChannel,
      orbitRadiusMeters: orbitRadiusMeters ?? this.orbitRadiusMeters,
      orbitSpeedMs: orbitSpeedMs ?? this.orbitSpeedMs,
      orbitClockwise: orbitClockwise ?? this.orbitClockwise,
      followDistanceMeters: followDistanceMeters ?? this.followDistanceMeters,
      followAltitudeMeters: followAltitudeMeters ?? this.followAltitudeMeters,
      useSimulator: useSimulator ?? this.useSimulator,
      language: language ?? this.language,
    );
  }
}
