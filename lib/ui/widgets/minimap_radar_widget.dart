import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/models/drone_telemetry.dart';
import '../../core/theme/dji_theme.dart';

class MinimapRadarWidget extends StatefulWidget {
  final DroneTelemetry telemetry;
  final VoidCallback onExpandMap;

  const MinimapRadarWidget({
    super.key,
    required this.telemetry,
    required this.onExpandMap,
  });

  @override
  State<MinimapRadarWidget> createState() => _MinimapRadarWidgetState();
}

class _MinimapRadarWidgetState extends State<MinimapRadarWidget> {
  bool _radarMode = false;
  bool _minimized = false;

  @override
  Widget build(BuildContext context) {
    if (_minimized) {
      return GestureDetector(
        onTap: () => setState(() => _minimized = false),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: DjiTheme.hudPanel,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white24),
          ),
          child: const Icon(Icons.explore, color: DjiTheme.djiCyan, size: 22),
        ),
      );
    }

    return Container(
      width: 144,
      height: 108,
      decoration: BoxDecoration(
        color: const Color(0xDD0B1524),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24, width: 1),
        boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 8)],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: widget.onExpandMap,
              child: CustomPaint(
                painter: _radarMode
                    ? _AttitudeRadarPainter(widget.telemetry)
                    : _MinimapPainter(widget.telemetry),
              ),
            ),
          ),
          // Botão minimizar (canto inferior esquerdo)
          Positioned(
            left: 4,
            bottom: 4,
            child: _tinyBtn(
              icon: Icons.close_fullscreen,
              onTap: () => setState(() => _minimized = true),
            ),
          ),
          // Botão alternar Mapa / Indicador de Atitude (canto inferior direito)
          Positioned(
            right: 4,
            bottom: 4,
            child: _tinyBtn(
              icon: _radarMode ? Icons.map_outlined : Icons.radar,
              onTap: () => setState(() => _radarMode = !_radarMode),
            ),
          ),
          // Rótulo N / Modo
          Positioned(
            top: 4,
            left: 6,
            child: Text(
              _radarMode ? 'ATITUDE' : 'MAPA',
              style: const TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.w700,
                color: Colors.white60,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tinyBtn({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, size: 13, color: Colors.white),
      ),
    );
  }
}

class _MinimapPainter extends CustomPainter {
  final DroneTelemetry telemetry;
  _MinimapPainter(this.telemetry);

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFF162235);
    canvas.drawRect(Offset.zero & size, bg);

    // Grid cartográfico sutil
    final gridPaint = Paint()
      ..color = Colors.white10
      ..strokeWidth = 0.7;
    for (double x = 18; x < size.width; x += 22) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 18; y < size.height; y += 22) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final center = Offset(size.width / 2, size.height / 2);

    // Escala dinâmica conforme distância atual
    final maxSpanMeters = math.max(50.0, telemetry.distanceToHomeMeters * 1.45);
    final pxPerMeter = (math.min(size.width, size.height) * 0.42) / maxSpanMeters;

    // Rastro de voo
    if (telemetry.flightTrailMeters.length > 1) {
      final path = Path();
      for (int i = 0; i < telemetry.flightTrailMeters.length; i++) {
        final pt = telemetry.flightTrailMeters[i];
        final p = Offset(
          center.dx + pt.eastMeters * pxPerMeter,
          center.dy - pt.northMeters * pxPerMeter,
        );
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = DjiTheme.djiCyan.withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // Ponto Home (H amarelo)
    canvas.drawCircle(center, 7, Paint()..color = const Color(0xFFFACC15));
    final tp = TextPainter(
      text: const TextSpan(
        text: 'H',
        style: TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));

    // Posição do Drone
    final dEast = (telemetry.droneLng - telemetry.homeLng) *
        111320 *
        math.cos(telemetry.homeLat * math.pi / 180);
    final dNorth = (telemetry.droneLat - telemetry.homeLat) * 111320;
    final dronePos = Offset(
      (center.dx + dEast * pxPerMeter).clamp(12.0, size.width - 12),
      (center.dy - dNorth * pxPerMeter).clamp(12.0, size.height - 12),
    );

    // Linha Home -> Drone
    canvas.drawLine(
      center,
      dronePos,
      Paint()
        ..color = Colors.white24
        ..strokeWidth = 1.0,
    );

    // Seta azul do drone rotacionada pelo heading
    canvas.save();
    canvas.translate(dronePos.dx, dronePos.dy);
    canvas.rotate(telemetry.headingRadians);
    final arrow = Path()
      ..moveTo(0, -7)
      ..lineTo(5.5, 6)
      ..lineTo(0, 3)
      ..lineTo(-5.5, 6)
      ..close();
    canvas.drawPath(arrow, Paint()..color = DjiTheme.djiCyan);
    canvas.drawPath(
      arrow,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MinimapPainter oldDelegate) => true;
}

class _AttitudeRadarPainter extends CustomPainter {
  final DroneTelemetry telemetry;
  _AttitudeRadarPainter(this.telemetry);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) * 0.41;

    // Horizonte artificial verde inclinado (pitch/roll)
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-telemetry.rollDeg * math.pi / 180);
    final pitchOffset = (telemetry.pitchDeg / 25.0) * r;
    canvas.drawRect(
      Rect.fromLTRB(-r * 1.5, pitchOffset, r * 1.5, r * 1.5),
      Paint()..color = const Color(0x5510B981),
    );
    canvas.restore();

    // Anel externo
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = Colors.white24
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Cone FOV verde da câmera
    final conePaint = Paint()..color = const Color(0x4434D399);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      telemetry.headingRadians - math.pi / 2 - 0.45,
      0.9,
      true,
      conePaint,
    );

    // Marcador H no centro
    canvas.drawCircle(c, 5.5, Paint()..color = const Color(0xFFFACC15));
    final tp = TextPainter(
      text: const TextSpan(
        text: 'H',
        style: TextStyle(color: Colors.black, fontSize: 7.5, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));

    // Letras N / E / S / W
    void drawDir(String txt, Offset pos) {
      final p = TextPainter(
        text: TextSpan(text: txt, style: const TextStyle(color: Colors.white54, fontSize: 7.5)),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(canvas, pos - Offset(p.width / 2, p.height / 2));
    }

    drawDir('N', Offset(c.dx, c.dy - r + 7));
    drawDir('S', Offset(c.dx, c.dy + r - 7));
    drawDir('E', Offset(c.dx + r - 7, c.dy));
    drawDir('W', Offset(c.dx - r + 7, c.dy));
  }

  @override
  bool shouldRepaint(covariant _AttitudeRadarPainter oldDelegate) => true;
}
