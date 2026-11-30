import 'package:flutter/material.dart';
import '../../core/managers/drone_controller.dart';
import '../../core/theme/dji_theme.dart';
import 'flight_hud_screen.dart';

class PreflightMapScreen extends StatelessWidget {
  final DroneController controller;

  const PreflightMapScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final t = controller.telemetry;

        return Scaffold(
          backgroundColor: DjiTheme.bgPrimary,
          appBar: AppBar(
            backgroundColor: DjiTheme.bgSurface,
            title: const Text('Fly Spots & Zonas GEO', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: DjiTheme.djiBlue),
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => FlightHudScreen(controller: controller)),
                    );
                  },
                  child: const Text('GO FLY', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
          body: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _GeoMapCanvasPainter(t.pilotLat, t.pilotLng)),
              ),
              // Barra lateral direita com legenda GEO e Clima/Vento
              Positioned(
                top: 14,
                right: 14,
                child: Container(
                  width: 220,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xDF0B1322),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Status Local do Espaço Aéreo',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text(
                        'GPS Piloto: ${t.pilotLat.toStringAsFixed(4)}, ${t.pilotLng.toStringAsFixed(4)}',
                        style: DjiTheme.tabularMono.copyWith(fontSize: 10.5, color: DjiTheme.djiCyan),
                      ),
                      const SizedBox(height: 8),
                      _legend(DjiTheme.greenSafe, 'Área Livre (Decolagem OK)'),
                      _legend(DjiTheme.djiBlue, 'Zona de Autorização (120m)'),
                      _legend(DjiTheme.amberWarn, 'Zona de Atenção / Altitude'),
                      _legend(DjiTheme.redCritical, 'Zona Restrita (Aeroporto)'),
                      const Divider(color: Colors.white12, height: 14),
                      const Text('Vento: 8 km/h NE  •  Índice Kp: 2 (Ótimo)',
                          style: TextStyle(fontSize: 10.5, color: Colors.white70)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _legend(Color c, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
            const SizedBox(width: 7),
            Expanded(child: Text(label, style: const TextStyle(fontSize: 10.5, color: Colors.white70))),
          ],
        ),
      );
}

class _GeoMapCanvasPainter extends CustomPainter {
  final double lat;
  final double lng;
  _GeoMapCanvasPainter(this.lat, this.lng);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF0E1B2E));

    final grid = Paint()
      ..color = Colors.white10
      ..strokeWidth = 0.8;
    for (double x = 0; x < size.width; x += 48) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += 48) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final c = Offset(size.width * 0.42, size.height * 0.54);
    // Zonas ilustrativas ao redor
    canvas.drawCircle(
      Offset(size.width * 0.16, size.height * 0.28),
      65,
      Paint()..color = DjiTheme.redCritical.withValues(alpha: 0.18),
    );
    canvas.drawCircle(
      Offset(size.width * 0.16, size.height * 0.28),
      65,
      Paint()
        ..color = DjiTheme.redCritical
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawCircle(
      Offset(size.width * 0.58, size.height * 0.72),
      80,
      Paint()..color = DjiTheme.amberWarn.withValues(alpha: 0.12),
    );
    canvas.drawCircle(
      c,
      110,
      Paint()..color = DjiTheme.greenSafe.withValues(alpha: 0.10),
    );
    canvas.drawCircle(
      c,
      110,
      Paint()
        ..color = DjiTheme.greenSafe.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Marcador do Piloto
    canvas.drawCircle(c, 8, Paint()..color = DjiTheme.djiCyan);
    canvas.drawCircle(
      c,
      14,
      Paint()
        ..color = DjiTheme.djiCyan.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final tp = TextPainter(
      text: const TextSpan(
        text: 'SUA POSIÇÃO (HOME)',
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: DjiTheme.djiCyan),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(c.dx - tp.width / 2, c.dy + 16));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
