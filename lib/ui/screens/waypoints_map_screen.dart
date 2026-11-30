import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/managers/drone_controller.dart';
import '../../core/models/waypoint_model.dart';
import '../../core/theme/dji_theme.dart';

class WaypointsMapScreen extends StatefulWidget {
  final DroneController controller;

  const WaypointsMapScreen({super.key, required this.controller});

  @override
  State<WaypointsMapScreen> createState() => _WaypointsMapScreenState();
}

class _WaypointsMapScreenState extends State<WaypointsMapScreen> {
  late List<WaypointItem> _points;
  int? _selectedIndex;

  // Escala do canvas: 1 pixel = ~0.55 metros (raio visível ~200m)
  static const double _metersPerPx = 0.6;

  @override
  void initState() {
    super.initState();
    _points = List.of(widget.controller.waypoints);
  }

  void _addWaypointAt(Offset localPos, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final eastM = (localPos.dx - center.dx) * _metersPerPx;
    final northM = -(localPos.dy - center.dy) * _metersPerPx;

    setState(() {
      _points.add(
        WaypointItem(
          index: _points.length + 1,
          eastMeters: eastM,
          northMeters: northM,
          altitudeMeters: 30.0,
          speedMs: 4.5,
        ),
      );
      _selectedIndex = _points.length - 1;
    });
  }

  double _totalDistanceMeters() {
    if (_points.isEmpty) return 0;
    double total = 0;
    double px = 0;
    double py = 0;
    for (final w in _points) {
      total += math.sqrt(math.pow(w.eastMeters - px, 2) + math.pow(w.northMeters - py, 2));
      px = w.eastMeters;
      py = w.northMeters;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final selected = (_selectedIndex != null && _selectedIndex! < _points.length)
        ? _points[_selectedIndex!]
        : null;

    return Scaffold(
      backgroundColor: DjiTheme.bgPrimary,
      appBar: AppBar(
        backgroundColor: DjiTheme.bgSurface,
        title: const Text('Planejador de Missão (Waypoints)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        actions: [
          if (_points.isNotEmpty)
            TextButton.icon(
              icon: const Icon(Icons.delete_outline, color: DjiTheme.redCritical, size: 18),
              label: const Text('Limpar', style: TextStyle(color: DjiTheme.redCritical)),
              onPressed: () => setState(() {
                _points.clear();
                _selectedIndex = null;
              }),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: DjiTheme.djiBlue),
              icon: const Icon(Icons.play_arrow, color: Colors.white, size: 18),
              label: const Text('Voar Rota', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
              onPressed: _points.isEmpty
                  ? null
                  : () {
                      widget.controller.setWaypoints(_points);
                      widget.controller.launchWaypointMission();
                      Navigator.pop(context);
                    },
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, layout) {
          final isCompact = layout.maxWidth < 600;
          final mapArea = LayoutBuilder(
            builder: (context, c) {
              final size = Size(c.maxWidth, c.maxHeight);
              return GestureDetector(
                onTapUp: (d) => _addWaypointAt(d.localPosition, size),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _WaypointCanvasPainter(
                          points: _points,
                          selectedIndex: _selectedIndex,
                          metersPerPx: _metersPerPx,
                        ),
                      ),
                    ),
                    // Chips tocáveis sobre cada waypoint para seleção rápida
                    ...List.generate(_points.length, (i) {
                      final w = _points[i];
                      final x = size.width / 2 + w.eastMeters / _metersPerPx;
                      final y = size.height / 2 - w.northMeters / _metersPerPx;
                      final active = _selectedIndex == i;
                      return Positioned(
                        left: x - 16,
                        top: y - 16,
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedIndex = i),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: active ? DjiTheme.djiCyan : DjiTheme.djiBlue,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 1.8),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: active ? Colors.black : Colors.white,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                    Positioned(
                      top: 12,
                      left: 12,
                      right: 12,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xCC09111E),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Text(
                            'Toque no mapa para adicionar pontos • ${_points.length} pts • ${_totalDistanceMeters().toStringAsFixed(0)} m',
                            style: const TextStyle(fontSize: 11, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );

          final sidePanel = Container(
            width: isCompact ? double.infinity : 265,
            height: isCompact ? 240 : double.infinity,
            color: DjiTheme.bgSurface,
            padding: const EdgeInsets.all(14),
            child: selected == null
                ? const Center(
                    child: Text(
                      'Adicione ou toque em um ponto no mapa para ajustar altitude, velocidade e ação de câmera.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: DjiTheme.textSecondary),
                    ),
                  )
                : ListView(
                    children: [
                      Text(
                        'Waypoint #${selected.index}',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: DjiTheme.djiCyan),
                      ),
                      const SizedBox(height: 10),
                      _slider(
                        'Altitude',
                        '${selected.altitudeMeters.toStringAsFixed(0)} m',
                        selected.altitudeMeters,
                        10,
                        120,
                        (v) => _updatePoint(selected.copyWith(altitudeMeters: v)),
                      ),
                      _slider(
                        'Velocidade',
                        '${selected.speedMs.toStringAsFixed(1)} m/s',
                        selected.speedMs,
                        1.5,
                        10.0,
                        (v) => _updatePoint(selected.copyWith(speedMs: v)),
                      ),
                      _slider(
                        'Parada (Hover)',
                        '${selected.hoverSeconds} s',
                        selected.hoverSeconds.toDouble(),
                        0,
                        10,
                        (v) => _updatePoint(selected.copyWith(hoverSeconds: v.round())),
                      ),
                      const SizedBox(height: 8),
                      const Text('Ação no Ponto', style: TextStyle(fontSize: 11.5, color: DjiTheme.textSecondary)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: WaypointAction.values.map((act) {
                          final active = selected.action == act;
                          final label = switch (act) {
                            WaypointAction.none => 'Nenhuma',
                            WaypointAction.takePhoto => 'Tirar Foto',
                            WaypointAction.startVideo => 'Iniciar Vídeo',
                            WaypointAction.stopVideo => 'Parar Vídeo',
                            WaypointAction.hover3s => 'Hover 3s',
                          };
                          return ChoiceChip(
                            label: Text(label, style: const TextStyle(fontSize: 10.5)),
                            selected: active,
                            selectedColor: DjiTheme.djiBlue,
                            onSelected: (_) => _updatePoint(selected.copyWith(action: act)),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.delete, size: 15, color: DjiTheme.redCritical),
                        label: const Text('Remover Ponto', style: TextStyle(color: DjiTheme.redCritical)),
                        onPressed: () {
                          setState(() {
                            _points.removeAt(_selectedIndex!);
                            for (int i = 0; i < _points.length; i++) {
                              _points[i] = _points[i].copyWith(index: i + 1);
                            }
                            _selectedIndex = _points.isEmpty ? null : 0;
                          });
                        },
                      ),
                    ],
                  ),
          );

          return isCompact
              ? Column(children: [Expanded(child: mapArea), sidePanel])
              : Row(children: [Expanded(flex: 6, child: mapArea), sidePanel]);
        },
      ),
    );
  }

  void _updatePoint(WaypointItem updated) {
    if (_selectedIndex == null) return;
    setState(() {
      _points[_selectedIndex!] = updated;
    });
  }

  Widget _slider(
    String label,
    String val,
    double v,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 11.5)),
            Text(val, style: DjiTheme.tabularMono.copyWith(fontSize: 11.5, color: DjiTheme.djiCyan)),
          ],
        ),
        Slider(value: v.clamp(min, max), min: min, max: max, activeColor: DjiTheme.djiBlue, onChanged: onChanged),
      ],
    );
  }
}

class _WaypointCanvasPainter extends CustomPainter {
  final List<WaypointItem> points;
  final int? selectedIndex;
  final double metersPerPx;

  _WaypointCanvasPainter({
    required this.points,
    required this.selectedIndex,
    required this.metersPerPx,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF0D192B));
    final c = Offset(size.width / 2, size.height / 2);

    // Círculos de raio (50m, 100m, 150m)
    final ringPaint = Paint()
      ..color = Colors.white12
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (final rMeters in [50, 100, 150]) {
      canvas.drawCircle(c, rMeters / metersPerPx, ringPaint);
    }

    // Ponto Home (H)
    canvas.drawCircle(c, 9, Paint()..color = const Color(0xFFFACC15));
    final tp = TextPainter(
      text: const TextSpan(
        text: 'H',
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.black),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));

    // Traçado da rota conectando Home -> WP1 -> WP2...
    if (points.isNotEmpty) {
      final path = Path()..moveTo(c.dx, c.dy);
      for (final w in points) {
        path.lineTo(c.dx + w.eastMeters / metersPerPx, c.dy - w.northMeters / metersPerPx);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = DjiTheme.djiCyan
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaypointCanvasPainter oldDelegate) => true;
}
