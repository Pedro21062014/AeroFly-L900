import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/dji_theme.dart';

class VirtualJoystick extends StatefulWidget {
  final double size;
  final String topLabel;
  final String bottomLabel;
  final String leftLabel;
  final String rightLabel;
  final void Function(double x, double y) onChanged;

  const VirtualJoystick({
    super.key,
    this.size = 128,
    required this.topLabel,
    required this.bottomLabel,
    required this.leftLabel,
    required this.rightLabel,
    required this.onChanged,
  });

  @override
  State<VirtualJoystick> createState() => _VirtualJoystickState();
}

class _VirtualJoystickState extends State<VirtualJoystick> {
  Offset _knobOffset = Offset.zero; // normalized -1..1 (x right+, y up+)
  bool _active = false;

  void _updateFromLocal(Offset localPos) {
    final radius = widget.size / 2;
    final knobRadius = widget.size * 0.21;
    final maxTravel = radius - knobRadius;

    final dx = localPos.dx - radius;
    final dy = localPos.dy - radius;
    final dist = math.sqrt(dx * dx + dy * dy);
    final clampedDist = dist.clamp(0.0, maxTravel);
    final angle = math.atan2(dy, dx);

    final normX = maxTravel > 0 ? (clampedDist * math.cos(angle)) / maxTravel : 0.0;
    final normYUp = maxTravel > 0 ? -(clampedDist * math.sin(angle)) / maxTravel : 0.0;

    setState(() {
      _knobOffset = Offset(normX, -normYUp);
    });
    widget.onChanged(normX.clamp(-1.0, 1.0), normYUp.clamp(-1.0, 1.0));
  }

  void _reset() {
    setState(() {
      _active = false;
      _knobOffset = Offset.zero;
    });
    widget.onChanged(0.0, 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.size / 2;
    final knobSize = widget.size * 0.42;
    final maxTravel = radius - knobSize / 2;

    return GestureDetector(
      onPanStart: (d) {
        setState(() => _active = true);
        _updateFromLocal(d.localPosition);
      },
      onPanUpdate: (d) => _updateFromLocal(d.localPosition),
      onPanEnd: (_) => _reset(),
      onPanCancel: _reset,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Base translúcida
            Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _active ? const Color(0x660B1220) : const Color(0x400B1220),
                border: Border.all(
                  color: _active ? DjiTheme.djiCyan : Colors.white24,
                  width: _active ? 1.6 : 1.0,
                ),
              ),
              child: CustomPaint(painter: _JoystickCrosshairPainter()),
            ),
            // Rótulos direcionais sutis
            Positioned(
              top: 5,
              child: Text(widget.topLabel, style: const TextStyle(fontSize: 8, color: Colors.white54)),
            ),
            Positioned(
              bottom: 5,
              child: Text(widget.bottomLabel, style: const TextStyle(fontSize: 8, color: Colors.white54)),
            ),
            Positioned(
              left: 5,
              child: Text(widget.leftLabel, style: const TextStyle(fontSize: 8, color: Colors.white54)),
            ),
            Positioned(
              right: 5,
              child: Text(widget.rightLabel, style: const TextStyle(fontSize: 8, color: Colors.white54)),
            ),
            // Stick móvel
            Transform.translate(
              offset: Offset(_knobOffset.dx * maxTravel, _knobOffset.dy * maxTravel),
              child: Container(
                width: knobSize,
                height: knobSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _active ? DjiTheme.djiCyan : const Color(0xFFE2E8F0),
                      _active ? DjiTheme.djiBlue : const Color(0xFF64748B),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (_active ? DjiTheme.djiCyan : Colors.black).withValues(alpha: 0.45),
                      blurRadius: 8,
                    ),
                  ],
                  border: Border.all(color: Colors.white70, width: 1.2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JoystickCrosshairPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white12
      ..strokeWidth = 0.8;
    final c = Offset(size.width / 2, size.height / 2);
    canvas.drawLine(Offset(14, c.dy), Offset(size.width - 14, c.dy), p);
    canvas.drawLine(Offset(c.dx, 14), Offset(c.dx, size.height - 14), p);
    canvas.drawCircle(c, size.width * 0.25, p..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
