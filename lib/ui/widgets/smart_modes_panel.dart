import 'package:flutter/material.dart';
import '../../core/managers/drone_controller.dart';
import '../../core/models/drone_telemetry.dart';
import '../../core/theme/dji_theme.dart';

class SmartModesPanel extends StatelessWidget {
  final DroneController controller;
  final VoidCallback onOpenWaypoints;
  final VoidCallback onClose;

  const SmartModesPanel({
    super.key,
    required this.controller,
    required this.onOpenWaypoints,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final t = controller.telemetry;
    final s = controller.settings;

    return Container(
      width: 315,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xEB0B1322),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white24),
        boxShadow: const [BoxShadow(color: Colors.black87, blurRadius: 18)],
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome, color: DjiTheme.djiCyan, size: 18),
                    SizedBox(width: 7),
                    Text(
                      'Modos Inteligentes L900',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: onClose,
                  icon: const Icon(Icons.close, size: 18),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Seguir (Follow Me GPS & Visual)
            _sectionLabel('Seguir & Rastreamento'),
            Row(
              children: [
                Expanded(
                  child: _modeBtn(
                    icon: Icons.person_pin_circle,
                    title: 'Follow GPS',
                    sub: '${s.followDistanceMeters.toStringAsFixed(0)}m • H ${s.followAltitudeMeters.toStringAsFixed(0)}m',
                    active: t.activeAutoMode == AutoFlightMode.followGps,
                    onTap: () {
                      controller.startFollowGps();
                      onClose();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _modeBtn(
                    icon: Icons.center_focus_strong,
                    title: 'FocusTrack',
                    sub: 'Toque na tela',
                    active: t.activeAutoMode == AutoFlightMode.followVisual,
                    onTap: () {
                      controller.setFocusTrackTarget(const Offset(0.5, 0.5));
                      onClose();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Configuração rápida Follow
            Row(
              children: [
                const Text('Dist. Follow:', style: TextStyle(fontSize: 10.5, color: DjiTheme.textSecondary)),
                Expanded(
                  child: Slider(
                    value: s.followDistanceMeters,
                    min: 4,
                    max: 25,
                    divisions: 21,
                    activeColor: DjiTheme.djiCyan,
                    onChanged: (v) => controller.updateSettings(s.copyWith(followDistanceMeters: v)),
                  ),
                ),
                Text('${s.followDistanceMeters.toStringAsFixed(0)}m', style: DjiTheme.tabularMono.copyWith(fontSize: 10.5)),
              ],
            ),

            const Divider(color: Colors.white12, height: 14),
            _sectionLabel('Órbita 360° (Ponto de Interesse)'),
            Row(
              children: [
                const Text('Raio:', style: TextStyle(fontSize: 10.5, color: DjiTheme.textSecondary)),
                Expanded(
                  child: Slider(
                    value: s.orbitRadiusMeters,
                    min: 5,
                    max: 40,
                    divisions: 35,
                    activeColor: DjiTheme.djiBlue,
                    onChanged: (v) => controller.updateSettings(s.copyWith(orbitRadiusMeters: v)),
                  ),
                ),
                Text('${s.orbitRadiusMeters.toStringAsFixed(0)}m', style: DjiTheme.tabularMono.copyWith(fontSize: 10.5)),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: Text(s.orbitClockwise ? 'Sentido Horário' : 'Anti-Horário',
                        style: const TextStyle(fontSize: 10.5)),
                    selected: true,
                    selectedColor: DjiTheme.bgCard,
                    onSelected: (_) => controller.updateSettings(s.copyWith(orbitClockwise: !s.orbitClockwise)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: DjiTheme.djiBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 9),
                    ),
                    icon: const Icon(Icons.rotate_right, size: 16),
                    label: const Text('Iniciar Órbita', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                    onPressed: () {
                      controller.startOrbit360();
                      onClose();
                    },
                  ),
                ),
              ],
            ),

            const Divider(color: Colors.white12, height: 16),
            _sectionLabel('Rotas & QuickShots'),
            Row(
              children: [
                Expanded(
                  child: _modeBtn(
                    icon: Icons.route,
                    title: 'Waypoints',
                    sub: '${controller.waypoints.length} pontos',
                    active: t.activeAutoMode == AutoFlightMode.waypoints,
                    onTap: () {
                      onClose();
                      onOpenWaypoints();
                    },
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _modeBtn(
                    icon: Icons.north_east,
                    title: 'Dronie',
                    sub: 'Afasta/Sobe',
                    active: t.activeAutoMode == AutoFlightMode.dronie,
                    onTap: () {
                      controller.startQuickShot(AutoFlightMode.dronie);
                      onClose();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _modeBtn(
                    icon: Icons.vertical_align_top,
                    title: 'Rocket',
                    sub: 'Subida vertical',
                    active: t.activeAutoMode == AutoFlightMode.rocket,
                    onTap: () {
                      controller.startQuickShot(AutoFlightMode.rocket);
                      onClose();
                    },
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _modeBtn(
                    icon: Icons.cyclone,
                    title: 'Helix',
                    sub: 'Espiral 360°',
                    active: t.activeAutoMode == AutoFlightMode.helix,
                    onTap: () {
                      controller.startQuickShot(AutoFlightMode.helix);
                      onClose();
                    },
                  ),
                ),
              ],
            ),

            const Divider(color: Colors.white12, height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: controller.toggleHeadless,
                    icon: Icon(
                      Icons.explore_off,
                      size: 15,
                      color: t.headlessMode ? DjiTheme.amberWarn : Colors.white70,
                    ),
                    label: Text(
                      t.headlessMode ? 'Headless ON' : 'Headless',
                      style: TextStyle(
                        fontSize: 11,
                        color: t.headlessMode ? DjiTheme.amberWarn : Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: controller.toggleGesture,
                    icon: Icon(
                      Icons.front_hand,
                      size: 15,
                      color: t.gestureMode ? DjiTheme.greenSafe : Colors.white70,
                    ),
                    label: Text(
                      t.gestureMode ? 'Gestos ON' : 'Gestos',
                      style: TextStyle(
                        fontSize: 11,
                        color: t.gestureMode ? DjiTheme.greenSafe : Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text.toUpperCase(),
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: DjiTheme.textSecondary,
            letterSpacing: 0.7,
          ),
        ),
      );

  Widget _modeBtn({
    required IconData icon,
    required String title,
    required String sub,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
        decoration: BoxDecoration(
          color: active ? DjiTheme.djiBlue.withValues(alpha: 0.28) : DjiTheme.bgCard,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: active ? DjiTheme.djiCyan : Colors.white12,
            width: active ? 1.4 : 0.8,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: active ? DjiTheme.djiCyan : Colors.white),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  Text(sub, style: const TextStyle(fontSize: 9.5, color: DjiTheme.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
