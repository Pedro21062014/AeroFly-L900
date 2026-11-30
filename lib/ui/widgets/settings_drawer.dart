import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/managers/drone_controller.dart';
import '../../core/models/flight_settings.dart';
import '../../core/protocol/l900_protocol_config.dart';
import '../../core/theme/dji_theme.dart';
import 'calibration_dialog.dart';

class SettingsDrawer extends StatefulWidget {
  final DroneController controller;
  final VoidCallback onClose;

  const SettingsDrawer({
    super.key,
    required this.controller,
    required this.onClose,
  });

  @override
  State<SettingsDrawer> createState() => _SettingsDrawerState();
}

class _SettingsDrawerState extends State<SettingsDrawer> {
  int _tabIndex = 0; // 0: Safety, 1: Control, 2: Camera, 3: Transmission, 4: About

  late TextEditingController _ipCtrl;
  late TextEditingController _cPortCtrl;
  late TextEditingController _vPortCtrl;
  late TextEditingController _hsCtrl;

  @override
  void initState() {
    super.initState();
    final c = widget.controller.protocolConfig;
    _ipCtrl = TextEditingController(text: c.droneIp);
    _cPortCtrl = TextEditingController(text: '${c.controlPort}');
    _vPortCtrl = TextEditingController(text: '${c.videoPort}');
    _hsCtrl = TextEditingController(text: c.connectHandshakeHex);
  }

  @override
  void dispose() {
    _ipCtrl.dispose();
    _cPortCtrl.dispose();
    _vPortCtrl.dispose();
    _hsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tabs = ['Safety', 'Control', 'Camera', 'Transmission', 'About'];
    final tabsPt = ['Segurança', 'Controle', 'Câmera', 'Transmissão', 'Sobre'];

    return Container(
      width: math.min(MediaQuery.of(context).size.width * 0.62, 520),
      height: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xF00B1322),
        border: Border(left: BorderSide(color: Colors.white24, width: 1)),
        boxShadow: [BoxShadow(color: Colors.black87, blurRadius: 24)],
      ),
      child: SafeArea(
        child: Column(
          children: [
            // Barra de Abas estilo DJI Fly
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.white12)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: List.generate(tabs.length, (i) {
                          final active = _tabIndex == i;
                          return GestureDetector(
                            onTap: () => setState(() => _tabIndex = i),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                              margin: const EdgeInsets.only(right: 4),
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                    color: active ? Colors.white : Colors.transparent,
                                    width: 2.2,
                                  ),
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    tabs[i],
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                                      color: active ? Colors.white : DjiTheme.textSecondary,
                                    ),
                                  ),
                                  Text(
                                    tabsPt[i],
                                    style: TextStyle(
                                      fontSize: 8.5,
                                      color: active ? DjiTheme.djiCyan : DjiTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                    onPressed: widget.onClose,
                  ),
                ],
              ),
            ),

            // Conteúdo rolável da aba ativa
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  if (_tabIndex == 0) _buildSafetyTab(),
                  if (_tabIndex == 1) _buildControlTab(),
                  if (_tabIndex == 2) _buildCameraTab(),
                  if (_tabIndex == 3) _buildTransmissionTab(),
                  if (_tabIndex == 4) _buildAboutTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== ABA 1: SAFETY ====================
  Widget _buildSafetyTab() {
    final s = widget.controller.settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _groupTitle('Assistência de Voo & Obstáculos'),
        _segmentedRow<ObstacleAvoidanceAction>(
          label: 'Ação de Desvio (L900 Laser / Sim)',
          value: s.obstacleAction,
          options: const {
            ObstacleAvoidanceAction.bypass: 'Bypass',
            ObstacleAvoidanceAction.brake: 'Frear',
            ObstacleAvoidanceAction.off: 'Desligado',
          },
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(obstacleAction: v)),
        ),
        _segmentedRow<BypassingOption>(
          label: 'Margem de Desvio',
          value: s.bypassOption,
          options: const {
            BypassingOption.normal: 'Normal',
            BypassingOption.nifty: 'Ágil (Nifty)',
          },
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(bypassOption: v)),
        ),
        const Divider(color: Colors.white12, height: 22),

        _groupTitle('Retorno Inteligente (Bateria × Distância × Altura)'),
        _switchTile(
          title: 'Auto-RTH Preditivo Inteligente',
          subtitle: 'Compara distância e altura com a carga restante e aciona RTH automático.',
          value: s.smartBatteryRthEnabled,
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(smartBatteryRthEnabled: v)),
        ),
        _sliderTile(
          label: 'Reserva Mínima de Pouso',
          valueLabel: '${s.rthSafetyReservePercent.toStringAsFixed(0)}%',
          value: s.rthSafetyReservePercent,
          min: 10,
          max: 35,
          divisions: 25,
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(rthSafetyReservePercent: v)),
        ),
        _sliderTile(
          label: 'Altitude Automática de RTH',
          valueLabel: '${s.autoRthAltitudeMeters.toStringAsFixed(0)} m',
          value: s.autoRthAltitudeMeters,
          min: 15,
          max: 120,
          divisions: 21,
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(autoRthAltitudeMeters: v)),
        ),

        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.my_location, size: 15),
                label: const Text('Home = Piloto', style: TextStyle(fontSize: 11)),
                onPressed: widget.controller.updateHomeToPilot,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.flight_land, size: 15),
                label: const Text('Home = Drone', style: TextStyle(fontSize: 11)),
                onPressed: widget.controller.updateHomeToCurrentDrone,
              ),
            ),
          ],
        ),

        const Divider(color: Colors.white12, height: 22),
        _groupTitle('Limites de Voo & Calibração'),
        _sliderTile(
          label: 'Altitude Máxima (Cerca Virtual)',
          valueLabel: '${s.maxAltitudeMeters.toStringAsFixed(0)} m',
          value: s.maxAltitudeMeters,
          min: 30,
          max: 300,
          divisions: 27,
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(maxAltitudeMeters: v)),
        ),
        _sliderTile(
          label: 'Distância Máxima',
          valueLabel: '${s.maxDistanceMeters.toStringAsFixed(0)} m',
          value: s.maxDistanceMeters,
          min: 100,
          max: 1200,
          divisions: 22,
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(maxDistanceMeters: v)),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: DjiTheme.bgCard),
                icon: const Icon(Icons.explore, size: 16, color: DjiTheme.djiCyan),
                label: const Text('Calibrar Bússola', style: TextStyle(fontSize: 11.5, color: Colors.white)),
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => CalibrationDialog(controller: widget.controller, isCompass: true),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: DjiTheme.bgCard),
                icon: const Icon(Icons.straighten, size: 16, color: DjiTheme.djiCyan),
                label: const Text('Calibrar Giroscópio', style: TextStyle(fontSize: 11.5, color: Colors.white)),
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => CalibrationDialog(controller: widget.controller, isCompass: false),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ==================== ABA 2: CONTROL ====================
  Widget _buildControlTab() {
    final s = widget.controller.settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _groupTitle('Unidades & Assistência'),
        _segmentedRow<bool>(
          label: 'Unidades de Telemetria',
          value: s.useMetricUnits,
          options: const {true: 'Métrico (m/km)', false: 'Imperial (ft/mph)'},
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(useMetricUnits: v)),
        ),
        _switchTile(
          title: 'Subject Scanning (FocusTrack)',
          subtitle: 'Permite travar alvos na tela ao tocar no feed da câmera.',
          value: s.subjectScanning,
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(subjectScanning: v)),
        ),
        _switchTile(
          title: 'Exibir Joysticks Virtuais no HUD',
          subtitle: 'Controle completo pelo celular sem precisar do rádio físico.',
          value: s.showVirtualJoysticks,
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(showVirtualJoysticks: v)),
        ),

        const Divider(color: Colors.white12, height: 22),
        _groupTitle('Modo dos Sticks (Stick Mode)'),
        _segmentedRow<int>(
          label: 'Mapeamento dos Joysticks',
          value: s.stickMode,
          options: const {1: 'Mode 1', 2: 'Mode 2 (Padrão)', 3: 'Mode 3'},
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(stickMode: v)),
        ),
        Container(
          padding: const EdgeInsets.all(10),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: DjiTheme.bgCard,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _stickDiagram(
                title: 'Stick Esquerdo',
                up: s.stickMode == 1 ? 'Frente' : 'Subir',
                down: s.stickMode == 1 ? 'Trás' : 'Descer',
                lr: s.stickMode == 3 ? 'Esq / Dir' : 'Girar (Yaw)',
              ),
              Container(width: 1, height: 48, color: Colors.white12),
              _stickDiagram(
                title: 'Stick Direito',
                up: s.stickMode == 1 ? 'Subir' : 'Frente',
                down: s.stickMode == 1 ? 'Descer' : 'Trás',
                lr: s.stickMode == 3 ? 'Girar (Yaw)' : 'Esq / Dir',
              ),
            ],
          ),
        ),

        _groupTitle('Gain & Sensibilidade por Modo'),
        _sliderTile(
          label: 'Modo Cine (Suave)',
          valueLabel: '${(s.cineGain * 100).round()}%',
          value: s.cineGain,
          min: 0.2,
          max: 0.6,
          divisions: 8,
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(cineGain: v)),
        ),
        _sliderTile(
          label: 'Modo Normal',
          valueLabel: '${(s.normalGain * 100).round()}%',
          value: s.normalGain,
          min: 0.4,
          max: 0.9,
          divisions: 10,
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(normalGain: v)),
        ),
        _sliderTile(
          label: 'Modo Sport',
          valueLabel: '${(s.sportGain * 100).round()}%',
          value: s.sportGain,
          min: 0.7,
          max: 1.0,
          divisions: 6,
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(sportGain: v)),
        ),

        const Divider(color: Colors.white12, height: 22),
        _groupTitle('Trim Fino (Compensação de Deriva L900)'),
        _sliderTile(
          label: 'Trim Lateral (Roll)',
          valueLabel: '${s.trimRoll}',
          value: s.trimRoll.toDouble(),
          min: -12,
          max: 12,
          divisions: 24,
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(trimRoll: v.round())),
        ),
        _sliderTile(
          label: 'Trim Longitudinal (Pitch)',
          valueLabel: '${s.trimPitch}',
          value: s.trimPitch.toDouble(),
          min: -12,
          max: 12,
          divisions: 24,
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(trimPitch: v.round())),
        ),
      ],
    );
  }

  Widget _stickDiagram({
    required String title,
    required String up,
    required String down,
    required String lr,
  }) {
    return Column(
      children: [
        Text(title, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: DjiTheme.djiCyan)),
        const SizedBox(height: 3),
        Text('↑ $up  •  ↓ $down', style: const TextStyle(fontSize: 10, color: Colors.white70)),
        Text('← → $lr', style: const TextStyle(fontSize: 10, color: DjiTheme.textSecondary)),
      ],
    );
  }

  // ==================== ABA 3: CAMERA ====================
  Widget _buildCameraTab() {
    final s = widget.controller.settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _groupTitle('Parâmetros de Foto & Vídeo'),
        _segmentedRow<String>(
          label: 'Resolução de Vídeo',
          value: s.videoResolution,
          options: const {'4K': '4K UHD', '1080p': '1080p HD'},
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(videoResolution: v)),
        ),
        _segmentedRow<int>(
          label: 'Taxa de Quadros (FPS)',
          value: s.videoFps,
          options: const {25: '25 fps', 30: '30 fps'},
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(videoFps: v)),
        ),
        _segmentedRow<String>(
          label: 'Codec de Vídeo',
          value: s.videoCodec,
          options: const {'H.264': 'H.264', 'H.265': 'H.265'},
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(videoCodec: v)),
        ),
        _segmentedRow<String>(
          label: 'Proporção da Foto',
          value: s.photoAspect,
          options: const {'4:3': '4:3', '16:9': '16:9'},
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(photoAspect: v)),
        ),
        _segmentedRow<String>(
          label: 'Anti-Flicker',
          value: s.antiFlicker,
          options: const {'Auto': 'Auto', '50Hz': '50 Hz', '60Hz': '60 Hz (BR)'},
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(antiFlicker: v)),
        ),

        const Divider(color: Colors.white12, height: 22),
        _groupTitle('Assistentes Visuais & Telemetria'),
        _switchTile(
          title: 'Histograma no HUD',
          subtitle: 'Gráfico em tempo real de distribuição de luz.',
          value: s.showHistogram,
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(showHistogram: v)),
        ),
        _switchTile(
          title: 'Linhas de Grade (Terços + Diagonais)',
          subtitle: 'Auxílio de composição no enquadramento.',
          value: s.showGridlines,
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(showGridlines: v)),
        ),
        _switchTile(
          title: 'Guia Vertical 9:16 (Reels / TikTok)',
          subtitle: 'Exibe moldura vertical central para redes sociais.',
          value: s.show916Guide,
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(show916Guide: v)),
        ),
        _switchTile(
          title: 'Alerta de Superexposição (Zebra)',
          subtitle: 'Listras vermelhas em áreas estouradas quando EV alto.',
          value: s.showOverexposureZebra,
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(showOverexposureZebra: v)),
        ),
        _switchTile(
          title: 'Legendas de Telemetria (.SRT)',
          subtitle: 'Registra altura, distância e bateria junto aos vídeos.',
          value: s.saveSrtTelemetry,
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(saveSrtTelemetry: v)),
        ),
      ],
    );
  }

  // ==================== ABA 4: TRANSMISSION & L900 PROTOCOL ====================
  Widget _buildTransmissionTab() {
    final s = widget.controller.settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _groupTitle('Modo de Operação (Simulador vs. Drone Real)'),
        _segmentedRow<bool>(
          label: 'Fonte de Comunicação',
          value: s.useSimulator,
          options: const {
            true: 'Simulador 3D',
            false: 'Wi-Fi L900 Real (UDP)',
          },
          onChanged: (v) => widget.controller.switchConnectionMode(useSimulator: v),
        ),
        _segmentedRow<TransmissionDef>(
          label: 'Definição do Feed FPV',
          value: s.liveDefinition,
          options: const {
            TransmissionDef.hd: 'HD',
            TransmissionDef.smooth: 'Fluidez (Smooth)',
          },
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(liveDefinition: v)),
        ),
        _segmentedRow<String>(
          label: 'Banda Wi-Fi',
          value: s.frequencyBand,
          options: const {'Dual': 'Dual', '2.4G': '2.4 GHz', '5.8G': '5.8 GHz'},
          onChanged: (v) => widget.controller.updateSettings(s.copyWith(frequencyBand: v)),
        ),

        const SizedBox(height: 8),
        _groupTitle('Espectro de Canais (dBm / MHz)'),
        Container(
          height: 98,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: DjiTheme.bgCard,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white12),
          ),
          child: CustomPaint(painter: _ChannelSpectrumPainter()),
        ),

        const Divider(color: Colors.white12, height: 22),
        _groupTitle('Adaptador RX Drone / L900 UDP (Editável)'),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: L900ProtocolConfig.presets.map((preset) {
            final selected = widget.controller.protocolConfig.droneIp == preset.droneIp &&
                widget.controller.protocolConfig.controlPort == preset.controlPort;
            return ChoiceChip(
              label: Text(preset.profileName, style: const TextStyle(fontSize: 10)),
              selected: selected,
              selectedColor: DjiTheme.djiBlue,
              onSelected: (_) {
                widget.controller.updateProtocolConfig(preset);
                setState(() {
                  _ipCtrl.text = preset.droneIp;
                  _cPortCtrl.text = '${preset.controlPort}';
                  _vPortCtrl.text = '${preset.videoPort}';
                  _hsCtrl.text = preset.connectHandshakeHex;
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(flex: 2, child: _textField('IP do Drone', _ipCtrl)),
            const SizedBox(width: 6),
            Expanded(child: _textField('Porta Ctrl', _cPortCtrl)),
            const SizedBox(width: 6),
            Expanded(child: _textField('Porta Vídeo', _vPortCtrl)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _textField('Handshake Hex (ex: 42 76)', _hsCtrl)),
            const SizedBox(width: 8),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: DjiTheme.djiBlue),
              onPressed: () {
                final updated = widget.controller.protocolConfig.copyWith(
                  droneIp: _ipCtrl.text.trim(),
                  controlPort: int.tryParse(_cPortCtrl.text.trim()) ?? 8090,
                  videoPort: int.tryParse(_vPortCtrl.text.trim()) ?? 8080,
                  connectHandshakeHex: _hsCtrl.text.trim(),
                );
                widget.controller.updateProtocolConfig(updated);
                if (!s.useSimulator) widget.controller.reconnect();
              },
              child: const Text('Aplicar', style: TextStyle(color: Colors.white, fontSize: 11.5)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _textField(String label, TextEditingController ctrl) {
    return TextField(
      controller: ctrl,
      style: const TextStyle(fontSize: 11.5, color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 10, color: DjiTheme.textSecondary),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        filled: true,
        fillColor: DjiTheme.bgCard,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(7)),
      ),
    );
  }

  // ==================== ABA 5: ABOUT ====================
  Widget _buildAboutTab() {
    final t = widget.controller.telemetry;
    final logs = widget.controller.protocolLogs;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: DjiTheme.bgCard,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset('assets/icon/app_icon.png', width: 46, height: 46),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('AeroFly L900 Pro', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                    Text('Interface DJI Fly • Compatível RX Drone',
                        style: TextStyle(fontSize: 11, color: DjiTheme.djiCyan)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _infoRow('Modelo Aeronave', 'LYZRC L900 / L900 Pro (2S 7.4V)'),
        _infoRow('Versão do App', '1.0.0 (Build CI)'),
        _infoRow('Modo Atual', t.isSimulator ? 'Simulador Físico 25 Hz' : 'UDP Real (${widget.controller.protocolConfig.droneIp})'),
        _infoRow('Pacotes TX / RX', '${t.packetsSent} / ${t.packetsReceived}'),
        _infoRow('Último Frame Hex', t.lastPacketHex),
        const Divider(color: Colors.white12, height: 22),

        _groupTitle('Monitor de Pacotes & Eventos (Log)'),
        Container(
          height: 145,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF070C15),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white12),
          ),
          child: logs.isEmpty
              ? const Center(
                  child: Text('Nenhum evento registrado ainda.',
                      style: TextStyle(fontSize: 11, color: DjiTheme.textMuted)),
                )
              : ListView.builder(
                  itemCount: logs.length,
                  itemBuilder: (_, i) {
                    final item = logs[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        '[${item.direction}] ${item.summary} ${item.hexPayload.isNotEmpty ? "• ${item.hexPayload}" : ""}',
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 9.5,
                          color: Colors.white70,
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _groupTitle(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text.toUpperCase(),
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: DjiTheme.djiCyan,
            letterSpacing: 0.7,
          ),
        ),
      );

  Widget _switchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                Text(subtitle, style: const TextStyle(fontSize: 10, color: DjiTheme.textSecondary)),
              ],
            ),
          ),
          Switch(value: value, activeThumbColor: DjiTheme.djiBlue, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _sliderTile({
    required String label,
    required String valueLabel,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 11.5, color: Colors.white)),
            Text(valueLabel, style: DjiTheme.tabularMono.copyWith(fontSize: 11.5, color: DjiTheme.djiCyan)),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          activeColor: DjiTheme.djiBlue,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _segmentedRow<T>({
    required String label,
    required T value,
    required Map<T, String> options,
    required ValueChanged<T> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11.5, color: DjiTheme.textSecondary)),
          const SizedBox(height: 5),
          Row(
            children: options.entries.map((e) {
              final active = e.key == value;
              return Expanded(
                child: GestureDetector(
                  onTap: () => onChanged(e.key),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    margin: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                      color: active ? Colors.white : DjiTheme.bgCard,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: active ? Colors.white : Colors.white12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      e.value,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: active ? Colors.black : Colors.white70,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: const TextStyle(fontSize: 11.5, color: DjiTheme.textSecondary)),
            Flexible(
              child: Text(
                v,
                textAlign: TextAlign.right,
                style: DjiTheme.tabularMono.copyWith(fontSize: 11.5),
              ),
            ),
          ],
        ),
      );
}

class _ChannelSpectrumPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = Colors.white10
      ..strokeWidth = 0.7;
    for (int i = 1; i <= 4; i++) {
      final y = size.height * (i / 5);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    const barCount = 24;
    final barW = (size.width / barCount) * 0.65;
    for (int i = 0; i < barCount; i++) {
      final x = (i + 0.2) * (size.width / barCount);
      final noisy = (i == 5 || i == 6 || i == 14);
      final h = noisy ? size.height * 0.72 : size.height * (0.18 + 0.14 * ((i * 7) % 3));
      final color = noisy ? DjiTheme.redCritical : DjiTheme.greenSafe;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, size.height - h - 10, barW, h),
          const Radius.circular(2),
        ),
        Paint()..color = color,
      );
    }

    final tp = TextPainter(
      text: const TextSpan(
        text: 'Verde: Estável (-95 dBm)   •   Vermelho: Interferência',
        style: TextStyle(fontSize: 8.5, color: Colors.white60),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(2, size.height - 10));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
