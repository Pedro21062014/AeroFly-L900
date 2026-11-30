import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/managers/drone_controller.dart';
import '../../core/managers/smart_battery_rth_manager.dart';
import '../../core/models/drone_telemetry.dart';
import '../../core/models/flight_settings.dart';
import '../../core/protocol/drone_protocol_adapter.dart';
import '../../core/theme/dji_theme.dart';
import '../widgets/minimap_radar_widget.dart';
import '../widgets/settings_drawer.dart';
import '../widgets/simulated_camera_feed.dart';
import '../widgets/smart_battery_pill.dart';
import '../widgets/smart_modes_panel.dart';
import '../widgets/virtual_joystick.dart';
import 'album_screen.dart';
import 'preflight_map_screen.dart';
import 'waypoints_map_screen.dart';

class FlightHudScreen extends StatefulWidget {
  final DroneController controller;

  const FlightHudScreen({super.key, required this.controller});

  @override
  State<FlightHudScreen> createState() => _FlightHudScreenState();
}

class _FlightHudScreenState extends State<FlightHudScreen> {
  bool _settingsOpen = false;
  bool _smartModesOpen = false;
  bool _batteryPopupOpen = false;
  CaptureCategory _captureCat = CaptureCategory.video;

  double _leftX = 0.0;
  double _leftY = 0.0;
  double _rightX = 0.0;
  double _rightY = 0.0;
  Timer? _stickSendTimer;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _stickSendTimer = Timer.periodic(const Duration(milliseconds: 40), (_) {
      _dispatchSticks();
    });
  }

  @override
  void dispose() {
    _stickSendTimer?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    super.dispose();
  }

  void _dispatchSticks() {
    final mode = widget.controller.settings.stickMode;
    double throttle = 0;
    double yaw = 0;
    double pitch = 0;
    double roll = 0;

    if (mode == 2) {
      throttle = _leftY;
      yaw = _leftX;
      pitch = _rightY;
      roll = _rightX;
    } else if (mode == 1) {
      pitch = _leftY;
      yaw = _leftX;
      throttle = _rightY;
      roll = _rightX;
    } else {
      // Mode 3
      throttle = _leftY;
      roll = _leftX;
      pitch = _rightY;
      yaw = _rightX;
    }

    widget.controller.sendSticks(
      StickInput(throttle: throttle, yaw: yaw, pitch: pitch, roll: roll),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final t = c.telemetry;
        final s = c.settings;
        final bat = c.batteryAssessment;

        final screenSize = MediaQuery.of(context).size;
        final joySize = (screenSize.height * 0.30).clamp(96.0, 128.0);

        return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Feed da câmera (Simulador 3D ou MJPEG UDP real) + FocusTrack + Grade
          SimulatedCameraFeed(
            telemetry: t,
            settings: s,
            liveUdpFrame: c.latestVideoFrame,
            focusTrackNormalized: c.focusTrackBoxNormalized,
            onTapFocusTrack: (pos) => c.setFocusTrackTarget(pos),
          ),

          // 2. Top Status Bar estilo DJI Fly
          Positioned(
            top: 8,
            left: 12,
            right: 12,
            child: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  // Botão Voltar Home
                  _hudPillBtn(
                    icon: Icons.home_outlined,
                    onTap: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 6),

                  // Seletor Modo de Voo (C / N / S)
                  PopupMenuButton<FlightSpeedMode>(
                    color: DjiTheme.bgSurface,
                    onSelected: c.setSpeedMode,
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: FlightSpeedMode.cine, child: Text('C Mode (Cine - Suave)')),
                      PopupMenuItem(value: FlightSpeedMode.normal, child: Text('N Mode (Normal)')),
                      PopupMenuItem(value: FlightSpeedMode.sport, child: Text('S Mode (Sport - Rápido)')),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: DjiTheme.hudPanel,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Row(
                        children: [
                          Text(
                            t.modeBadge,
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                          ),
                          const Icon(Icons.arrow_drop_down, size: 15),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),

                  // Status Pill (Verde / Âmbar / Vermelho)
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _statusColor(t, bat).withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              t.flightStatusLabel,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          if (t.activeAutoMode != AutoFlightMode.manual) ...[
                            const Spacer(),
                            GestureDetector(
                              onTap: c.stopAutoMode,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.black45,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  'PARAR',
                                  style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Smart Battery Pill (Bateria x Distância x Altura)
                  SmartBatteryPill(
                    telemetry: t,
                    assessment: bat,
                    onTap: () => setState(() => _batteryPopupOpen = !_batteryPopupOpen),
                  ),
                  const SizedBox(width: 6),

                  // Sinal Wi-Fi + Satélites GPS
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: DjiTheme.hudPanel,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.wifi, size: 14, color: DjiTheme.greenSafe),
                        const SizedBox(width: 3),
                        Text(
                          '${t.wifiQualityPercent}%',
                          style: DjiTheme.tabularMono.copyWith(fontSize: 10.5),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.satellite_alt,
                          size: 13,
                          color: t.satellites >= 10 ? DjiTheme.greenSafe : DjiTheme.amberWarn,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${t.satellites}',
                          style: DjiTheme.tabularMono.copyWith(fontSize: 10.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),

                  // Botão ••• Configurações
                  _hudPillBtn(
                    icon: Icons.more_horiz,
                    onTap: () => setState(() {
                      _settingsOpen = true;
                      _smartModesOpen = false;
                      _batteryPopupOpen = false;
                    }),
                  ),
                ],
              ),
            ),
          ),

          // 3. Histograma ao vivo (abaixo da barra esquerda)
          if (s.showHistogram && !_batteryPopupOpen)
            Positioned(
              top: 56,
              left: 64,
              child: LiveHistogramWidget(
                ev: s.evCompensation,
                onClose: () => c.updateSettings(s.copyWith(showHistogram: false)),
              ),
            ),

          // 4. Barra Lateral Esquerda (Takeoff/Land, RTH, Câmera Inf., Modos Inteligentes)
          Positioned(
            left: 12,
            top: 58,
            child: Column(
              children: [
                _sideCircleBtn(
                  icon: t.inFlight ? Icons.flight_land : Icons.flight_takeoff,
                  label: t.inFlight ? 'Pousar' : 'Decolar',
                  color: t.inFlight ? DjiTheme.amberWarn : DjiTheme.djiBlue,
                  onTap: () => _confirmFlightAction(
                    title: t.inFlight ? 'Confirmar Pouso Automático?' : 'Confirmar Decolagem Automática?',
                    desc: t.inFlight
                        ? 'O drone L900 descerá verticalmente até tocar o solo.'
                        : 'O drone subirá automaticamente para ~1.5 m em voo estacionário.',
                    onConfirm: t.inFlight ? c.triggerLand : c.triggerTakeoff,
                  ),
                ),
                const SizedBox(height: 8),
                _sideCircleBtn(
                  icon: Icons.home_filled,
                  label: 'RTH',
                  color: t.activeAutoMode == AutoFlightMode.rth ? DjiTheme.amberWarn : DjiTheme.hudPanel,
                  onTap: () => _confirmFlightAction(
                    title: 'Iniciar Retorno ao Ponto Home (RTH)?',
                    desc: 'O drone subirá até ${s.autoRthAltitudeMeters.toStringAsFixed(0)}m, voará até Home e pousará.',
                    onConfirm: c.triggerReturnToHome,
                  ),
                ),
                const SizedBox(height: 8),
                _sideCircleBtn(
                  icon: Icons.flip_camera_android,
                  label: t.frontCameraActive ? 'Frontal' : 'Inferior',
                  color: DjiTheme.hudPanel,
                  onTap: c.switchCameraLens,
                ),
                const SizedBox(height: 8),
                _sideCircleBtn(
                  icon: Icons.auto_awesome,
                  label: 'Modos',
                  color: _smartModesOpen ? DjiTheme.djiBlue : DjiTheme.hudPanel,
                  onTap: () => setState(() {
                    _smartModesOpen = !_smartModesOpen;
                    _batteryPopupOpen = false;
                  }),
                ),
              ],
            ),
          ),

          // 5. Barra Lateral Direita (Zoom, Foto/Vídeo, Obturador, Álbum, PRO, Gimbal)
          Positioned(
            right: 12,
            top: 54,
            bottom: 84,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Slider compacto de Gimbal
                SizedBox(
                  height: 150,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.videocam_outlined, size: 12, color: Colors.white60),
                      Expanded(
                        child: RotatedBox(
                          quarterTurns: 3,
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 2.5,
                              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                            ),
                            child: Slider(
                              value: t.gimbalTiltDeg.clamp(-90.0, 0.0),
                              min: -90,
                              max: 0,
                              activeColor: DjiTheme.djiCyan,
                              onChanged: c.setGimbalTilt,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        '${t.gimbalTiltDeg.toStringAsFixed(0)}°',
                        style: DjiTheme.tabularMono.copyWith(fontSize: 9.5, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),

                // Coluna Principal da Câmera
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Zoom Pill
                    GestureDetector(
                      onTap: () {
                        final nextZoom = t.cameraZoom < 2.0 ? 2.0 : (t.cameraZoom < 5.0 ? 5.0 : 1.0);
                        c.setCameraZoom(nextZoom);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: DjiTheme.hudPanel,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Text(
                          '${t.cameraZoom.toStringAsFixed(0)}x',
                          style: DjiTheme.tabularMono.copyWith(fontSize: 10.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Alternador Foto / Vídeo
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: DjiTheme.hudPanel,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          _camCatBtn(Icons.photo_camera, _captureCat == CaptureCategory.photo, () {
                            setState(() => _captureCat = CaptureCategory.photo);
                          }),
                          _camCatBtn(Icons.videocam, _captureCat == CaptureCategory.video, () {
                            setState(() => _captureCat = CaptureCategory.video);
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Botão Obturador / REC
                    GestureDetector(
                      onTap: () {
                        if (_captureCat == CaptureCategory.photo) {
                          c.capturePhoto();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Foto capturada e salva no Álbum!'),
                              duration: Duration(milliseconds: 900),
                            ),
                          );
                        } else {
                          c.toggleRecording();
                        }
                      },
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          color: Colors.black38,
                        ),
                        alignment: Alignment.center,
                        child: _captureCat == CaptureCategory.photo
                            ? Container(
                                width: 42,
                                height: 42,
                                decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                              )
                            : AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                width: t.isRecording ? 22 : 40,
                                height: t.isRecording ? 22 : 40,
                                decoration: BoxDecoration(
                                  color: DjiTheme.redCritical,
                                  borderRadius: BorderRadius.circular(t.isRecording ? 5 : 22),
                                ),
                              ),
                      ),
                    ),
                    if (t.isRecording)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: DjiTheme.redCritical,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _fmtRec(t.recordingSeconds),
                            style: DjiTheme.tabularMono.copyWith(fontSize: 10),
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),

                    // Atalho Álbum + PRO
                    Row(
                      children: [
                        _hudPillBtn(
                          icon: Icons.play_arrow_outlined,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => AlbumScreen(controller: c)),
                          ),
                        ),
                        const SizedBox(width: 5),
                        GestureDetector(
                          onTap: () => c.updateSettings(
                            s.copyWith(proExposureEnabled: !s.proExposureEnabled),
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                              color: s.proExposureEnabled ? DjiTheme.djiCyan : DjiTheme.hudPanel,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              s.proExposureEnabled ? 'PRO' : 'AUTO',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: s.proExposureEnabled ? Colors.black : Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 6. Joysticks Virtuais (quando habilitados)
          if (s.showVirtualJoysticks) ...[
            Positioned(
              left: 162,
              bottom: 12,
              child: VirtualJoystick(
                size: joySize,
                topLabel: s.stickMode == 1 ? 'Frente' : 'Subir',
                bottomLabel: s.stickMode == 1 ? 'Trás' : 'Descer',
                leftLabel: s.stickMode == 3 ? 'Esq' : 'Girar←',
                rightLabel: s.stickMode == 3 ? 'Dir' : '→Girar',
                onChanged: (x, y) {
                  _leftX = x;
                  _leftY = y;
                },
              ),
            ),
            Positioned(
              right: 118,
              bottom: 12,
              child: VirtualJoystick(
                size: joySize,
                topLabel: s.stickMode == 1 ? 'Subir' : 'Frente',
                bottomLabel: s.stickMode == 1 ? 'Descer' : 'Trás',
                leftLabel: s.stickMode == 3 ? 'Girar←' : 'Esq',
                rightLabel: s.stickMode == 3 ? '→Girar' : 'Dir',
                onChanged: (x, y) {
                  _rightX = x;
                  _rightY = y;
                },
              ),
            ),
          ],

          // 7. Barra Inferior: Minimapa/Radar à Esquerda + Telemetria Central + Barra PRO
          Positioned(
            left: 12,
            bottom: 10,
            child: MinimapRadarWidget(
              telemetry: t,
              onExpandMap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => PreflightMapScreen(controller: c)),
              ),
            ),
          ),

          // Telemetria Central (H, D, H.S, V.S)
          Positioned(
            bottom: 10,
            left: 0,
            right: 0,
            child: IgnorePointer(
              ignoring: !s.proExposureEnabled,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (s.proExposureEnabled) _proExposureStrip(c, s),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: DjiTheme.hudPanel,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _telItem('D', _fmtDist(t.distanceToHomeMeters, s.useMetricUnits)),
                          const SizedBox(width: 12),
                          _telItem('H', _fmtDist(t.altitudeMeters, s.useMetricUnits)),
                          const SizedBox(width: 12),
                          _telItem('H.S', _fmtSpeed(t.horizontalSpeedMs, s.useMetricUnits)),
                          const SizedBox(width: 12),
                          _telItem('V.S', _fmtSpeed(t.verticalSpeedMs, s.useMetricUnits)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Badge discreto de armazenamento / SRT à direita inferior
          Positioned(
            right: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: DjiTheme.hudPanel,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: Text(
                '${s.videoResolution} ${s.videoFps}fps\n${s.photoFormat} • SRT ${s.saveSrtTelemetry ? "ON" : "OFF"}',
                textAlign: TextAlign.right,
                style: DjiTheme.tabularMono.copyWith(fontSize: 9.5, color: Colors.white70),
              ),
            ),
          ),

          // 8. Popover detalhado de Bateria Preditiva RTH
          if (_batteryPopupOpen)
            Positioned(
              top: 56,
              right: 84,
              child: _buildBatteryBreakdownPopover(c, t, bat),
            ),

          // 9. Painel Modos Inteligentes (Follow / Órbita / Waypoints / QuickShots)
          if (_smartModesOpen)
            Positioned(
              left: 72,
              top: 58,
              bottom: 24,
              child: SmartModesPanel(
                controller: c,
                onOpenWaypoints: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => WaypointsMapScreen(controller: c)),
                ),
                onClose: () => setState(() => _smartModesOpen = false),
              ),
            ),

          // 10. Alerta de Contagem Regressiva Auto-RTH (5s)
          if (c.autoRthCountdownSec != null)
            Positioned(
              top: 64,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: 390,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xF07F1D1D),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: DjiTheme.redCritical, width: 1.5),
                    boxShadow: const [BoxShadow(color: Colors.black87, blurRadius: 16)],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 28),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Auto-RTH Preditivo em ${c.autoRthCountdownSec}s',
                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900),
                            ),
                            Text(
                              'Bateria no limite para retornar de ${t.distanceToHomeMeters.toStringAsFixed(0)}m / H ${t.altitudeMeters.toStringAsFixed(0)}m.',
                              style: const TextStyle(fontSize: 10.5, color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: c.cancelAutoRthCountdown,
                        child: const Text('CANCELAR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 11. Drawer Direito de Configurações (5 Abas DJI Fly)
          if (_settingsOpen)
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _settingsOpen = false),
                child: Container(
                  color: Colors.black45,
                  alignment: Alignment.centerRight,
                  child: GestureDetector(
                    onTap: () {}, // absorve toque interno
                    child: SettingsDrawer(
                      controller: c,
                      onClose: () => setState(() => _settingsOpen = false),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
      },
    );
  }

  Widget _buildBatteryBreakdownPopover(
    DroneController c,
    DroneTelemetry t,
    BatteryRthAssessment bat,
  ) {
    return Container(
      width: 285,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xEC0B1322),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
        boxShadow: const [BoxShadow(color: Colors.black87, blurRadius: 18)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.battery_charging_full, color: DjiTheme.djiCyan, size: 17),
              const SizedBox(width: 6),
              Expanded(
                child: Text(bat.statusTitle, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
              ),
              GestureDetector(
                onTap: () => setState(() => _batteryPopupOpen = false),
                child: const Icon(Icons.close, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(bat.statusDescription, style: const TextStyle(fontSize: 10.5, color: Colors.white70)),
          const Divider(color: Colors.white12, height: 14),
          _kv('Carga Atual / Tensão 2S', '${t.batteryPercent.toStringAsFixed(0)}% • ${t.batteryVoltage.toStringAsFixed(2)}V'),
          _kv('Exigido p/ Voltar (D+H)', '${bat.requiredBatteryPercentForReturn.toStringAsFixed(1)}%'),
          _kv('Folga de Segurança', '${bat.reserveMarginPercent >= 0 ? "+" : ""}${bat.reserveMarginPercent.toStringAsFixed(1)}%'),
          _kv('Tempo Estimado Volta', '${bat.returnRequiredSeconds.toStringAsFixed(0)} s'),
          if (t.isSimulator) ...[
            const Divider(color: Colors.white12, height: 14),
            const Text('Simular Nível de Bateria (Teste RTH)', style: TextStyle(fontSize: 10, color: DjiTheme.djiCyan)),
            Slider(
              value: t.batteryPercent.clamp(5.0, 100.0),
              min: 5,
              max: 100,
              activeColor: DjiTheme.amberWarn,
              onChanged: c.debugDrainBattery,
            ),
          ],
        ],
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: const TextStyle(fontSize: 10.5, color: DjiTheme.textSecondary)),
            Text(v, style: DjiTheme.tabularMono.copyWith(fontSize: 10.5)),
          ],
        ),
      );

  Widget _proExposureStrip(DroneController c, FlightSettings s) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xCC09111E),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: DjiTheme.djiCyan.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _proPill('ISO ${s.isoValue}', () {
            const vals = ['Auto', '100', '200', '400', '800'];
            final next = vals[(vals.indexOf(s.isoValue) + 1) % vals.length];
            c.updateSettings(s.copyWith(isoValue: next));
          }),
          const SizedBox(width: 8),
          _proPill('S ${s.shutterSpeed}', () {
            const vals = ['Auto', '1/30', '1/60', '1/120', '1/500'];
            final next = vals[(vals.indexOf(s.shutterSpeed) + 1) % vals.length];
            c.updateSettings(s.copyWith(shutterSpeed: next));
          }),
          const SizedBox(width: 8),
          _proPill('EV ${s.evCompensation >= 0 ? "+" : ""}${s.evCompensation.toStringAsFixed(1)}', () {
            const vals = [-1.0, -0.5, 0.0, 0.5, 1.0];
            final idx = vals.indexWhere((e) => (e - s.evCompensation).abs() < 0.15);
            final next = vals[(idx + 1) % vals.length];
            c.updateSettings(s.copyWith(evCompensation: next));
          }),
          const SizedBox(width: 8),
          _proPill('WB ${s.whiteBalanceK}K', () {
            const vals = [4500, 5500, 6500];
            final next = vals[(vals.indexOf(s.whiteBalanceK) + 1) % vals.length];
            c.updateSettings(s.copyWith(whiteBalanceK: next));
          }),
        ],
      ),
    );
  }

  Widget _proPill(String label, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.white10,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(label, style: DjiTheme.tabularMono.copyWith(fontSize: 10, color: DjiTheme.djiCyan)),
        ),
      );

  Widget _hudPillBtn({required IconData icon, required VoidCallback onTap}) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: DjiTheme.hudPanel,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white24),
          ),
          child: Icon(icon, size: 17, color: Colors.white),
        ),
      );

  Widget _sideCircleBtn({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24),
            ),
            child: Icon(icon, size: 20, color: Colors.white),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              shadows: [Shadow(color: Colors.black, blurRadius: 4)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _camCatBtn(IconData icon, bool active, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 15, color: active ? Colors.black : Colors.white70),
        ),
      );

  Widget _telItem(String label, String val) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label ', style: const TextStyle(fontSize: 10.5, color: DjiTheme.textSecondary)),
          Text(val, style: DjiTheme.tabularMono.copyWith(fontSize: 12.5)),
        ],
      );

  Color _statusColor(DroneTelemetry t, BatteryRthAssessment bat) {
    if (!t.isConnected) return DjiTheme.redCritical;
    if (bat.level == BatteryRthLevel.critical) return DjiTheme.redCritical;
    if (t.activeAutoMode == AutoFlightMode.rth || bat.level == BatteryRthLevel.warning) {
      return DjiTheme.amberWarn;
    }
    return t.inFlight ? DjiTheme.djiBlue : DjiTheme.greenSafe;
  }

  String _fmtDist(double meters, bool metric) {
    if (metric) return '${meters.toStringAsFixed(1)}m';
    return '${(meters * 3.28084).toStringAsFixed(0)}ft';
  }

  String _fmtSpeed(double ms, bool metric) {
    if (metric) return '${ms.toStringAsFixed(1)}m/s';
    return '${(ms * 2.23694).toStringAsFixed(1)}mph';
  }

  String _fmtRec(int secs) {
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _confirmFlightAction({
    required String title,
    required String desc,
    required VoidCallback onConfirm,
  }) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: DjiTheme.bgSurface,
        title: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        content: Text(desc, style: const TextStyle(fontSize: 12.5, color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: DjiTheme.djiBlue),
            onPressed: () {
              Navigator.pop(context);
              onConfirm();
            },
            child: const Text('Confirmar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
