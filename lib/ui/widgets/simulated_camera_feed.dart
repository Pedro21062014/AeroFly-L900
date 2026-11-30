import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';

import '../../core/models/drone_telemetry.dart';
import '../../core/models/flight_settings.dart';
import '../../core/theme/dji_theme.dart';

class SimulatedCameraFeed extends StatelessWidget {
  final DroneTelemetry telemetry;
  final FlightSettings settings;
  final Uint8List? liveUdpFrame;
  final Offset? focusTrackNormalized;
  final void Function(Offset? normPos)? onTapFocusTrack;

  const SimulatedCameraFeed({
    super.key,
    required this.telemetry,
    required this.settings,
    this.liveUdpFrame,
    this.focusTrackNormalized,
    this.onTapFocusTrack,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          onTapUp: (details) {
            if (onTapFocusTrack == null) return;
            final nx = (details.localPosition.dx / constraints.maxWidth).clamp(0.1, 0.9);
            final ny = (details.localPosition.dy / constraints.maxHeight).clamp(0.15, 0.85);
            onTapFocusTrack!(Offset(nx, ny));
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Feed Real UDP (MJPEG) se houver quadros recebidos do L900, senão Simulador 3D
              if (!telemetry.isSimulator && liveUdpFrame != null)
                Transform.scale(
                  scale: telemetry.cameraZoom.clamp(1.0, 6.0),
                  child: Image.memory(
                    liveUdpFrame!,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                  ),
                )
              else
                Transform.scale(
                  scale: 1.0 + ((telemetry.cameraZoom - 1.0) / 12.0).clamp(0.0, 2.5),
                  child: CustomPaint(
                    painter: _ScenicAerialPainter(
                      telemetry: telemetry,
                      evCompensation: settings.evCompensation,
                    ),
                  ),
                ),

              // Banner discreto quando aguardando stream Wi-Fi real do L900
              if (!telemetry.isSimulator && liveUdpFrame == null)
                Positioned(
                  top: 56,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xBB09111E),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: DjiTheme.djiBlue.withValues(alpha: 0.6)),
                      ),
                      child: Text(
                        telemetry.isConnected
                            ? 'Conectado ao L900 • Aguardando stream de vídeo UDP...'
                            : 'Conecte o Wi-Fi do celular na rede do L900 Pro',
                        style: const TextStyle(fontSize: 11, color: Colors.white),
                      ),
                    ),
                  ),
                ),

              // Grade dos terços + diagonais (igual ao HUD DJI Fly)
              if (settings.showGridlines)
                IgnorePointer(
                  child: CustomPaint(painter: _GridlinesPainter()),
                ),

              // Máscara vertical 9:16
              if (settings.show916Guide)
                IgnorePointer(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 9 / 16,
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white54, width: 1.2),
                        ),
                      ),
                    ),
                  ),
                ),

              // Zebra de superexposição
              if (settings.showOverexposureZebra && settings.evCompensation > 0.7)
                IgnorePointer(
                  child: CustomPaint(painter: _ZebraOverlayPainter()),
                ),

              // Caixa verde FocusTrack (igual Página 7 do PDF)
              if (focusTrackNormalized != null)
                Positioned(
                  left: focusTrackNormalized!.dx * constraints.maxWidth - 44,
                  top: focusTrackNormalized!.dy * constraints.maxHeight - 54,
                  child: Container(
                    width: 88,
                    height: 108,
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFF22C55E), width: 2.2),
                      borderRadius: BorderRadius.circular(6),
                      color: const Color(0x1822C55E),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          top: -12,
                          left: 31,
                          child: GestureDetector(
                            onTap: () => onTapFocusTrack?.call(null),
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: const BoxDecoration(
                                color: Color(0xFF22C55E),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close, size: 15, color: Colors.black),
                            ),
                          ),
                        ),
                        const Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: EdgeInsets.only(bottom: 4),
                            child: Text(
                              'ALVO TRAVADO',
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF22C55E),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Barra de aviso de proximidade do sensor inferior
              if (telemetry.inFlight && telemetry.downwardProximityMeters < 4.5)
                Positioned(
                  bottom: 58,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(10),
                        border: const Border(
                          bottom: BorderSide(color: DjiTheme.amberWarn, width: 2.5),
                        ),
                      ),
                      child: Text(
                        'Sensor Inferior ${telemetry.downwardProximityMeters.toStringAsFixed(1)}m',
                        style: const TextStyle(
                          fontSize: 10,
                          color: DjiTheme.amberWarn,
                          fontWeight: FontWeight.w700,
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
}

class _ScenicAerialPainter extends CustomPainter {
  final DroneTelemetry telemetry;
  final double evCompensation;

  _ScenicAerialPainter({required this.telemetry, required this.evCompensation});

  @override
  void paint(Canvas canvas, Size size) {
    if (!telemetry.frontCameraActive) {
      // Câmera inferior (fluxo óptico): visão top-down do terreno
      _paintBottomOpticalCamera(canvas, size);
      return;
    }

    final horizonBase = 0.42 - (telemetry.gimbalTiltDeg / 140.0) - (telemetry.pitchDeg / 90.0);
    final horizonY = (size.height * horizonBase).clamp(size.height * 0.12, size.height * 0.92);

    canvas.save();
    canvas.translate(size.width / 2, horizonY);
    canvas.rotate(-telemetry.rollDeg * 0.65 * math.pi / 180);
    canvas.translate(-size.width / 2, -horizonY);

    // Céu (gradiente azul crepúsculo/dia)
    final skyRect = Rect.fromLTRB(-size.width * 0.3, -size.height, size.width * 1.3, horizonY);
    final brightnessBoost = (evCompensation * 16).round().clamp(-35, 35);
    final skyTop = Color.fromARGB(
      255,
      (16 + brightnessBoost).clamp(0, 255),
      (68 + brightnessBoost).clamp(0, 255),
      (132 + brightnessBoost).clamp(0, 255),
    );
    const skyBot = Color(0xFF60A5FA);
    canvas.drawRect(
      skyRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [skyTop, skyBot],
        ).createShader(skyRect),
    );

    // Sol / brilho deslocado pelo heading
    final sunX = size.width * (0.72 - ((telemetry.headingDeg % 360) - 180) / 520.0);
    canvas.drawCircle(
      Offset(sunX, horizonY - size.height * 0.16),
      44,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xCCFEF08A),
            const Color(0x3338BDF8),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: Offset(sunX, horizonY - size.height * 0.16), radius: 56)),
    );

    // Montanhas distantes
    final mtnPath = Path()..moveTo(-size.width * 0.2, horizonY);
    for (int i = 0; i <= 14; i++) {
      final x = -size.width * 0.2 + (size.width * 1.4) * (i / 14);
      final h = 14 + 26 * math.sin(i * 1.3 + telemetry.headingDeg * 0.012).abs();
      mtnPath.lineTo(x, horizonY - h);
    }
    mtnPath.lineTo(size.width * 1.2, horizonY);
    mtnPath.close();
    canvas.drawPath(mtnPath, Paint()..color = const Color(0xFF1E3A5F));

    // Solo / vale verde + rio azulado estilo imagem HUD real
    final groundRect = Rect.fromLTRB(-size.width * 0.3, horizonY, size.width * 1.3, size.height * 1.6);
    canvas.drawRect(
      groundRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF14532D), Color(0xFF064E3B), Color(0xFF052E16)],
        ).createShader(groundRect),
    );

    // Rio central em perspectiva
    final riverShift = ((telemetry.droneLng + 44.9628) * 14000).clamp(-180.0, 180.0);
    final river = Path()
      ..moveTo(size.width * 0.48 - 10 + riverShift * 0.2, horizonY)
      ..quadraticBezierTo(
        size.width * 0.44 + riverShift * 0.5,
        horizonY + (size.height - horizonY) * 0.5,
        size.width * 0.36 + riverShift,
        size.height * 1.2,
      )
      ..lineTo(size.width * 0.64 + riverShift, size.height * 1.2)
      ..quadraticBezierTo(
        size.width * 0.54 + riverShift * 0.5,
        horizonY + (size.height - horizonY) * 0.5,
        size.width * 0.52 + 10 + riverShift * 0.2,
        horizonY,
      )
      ..close();
    canvas.drawPath(
      river,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF38BDF8), Color(0xFF0369A1)],
        ).createShader(groundRect),
    );

    // Linhas sutis de elevação do terreno reagindo à altitude
    final gridScale = (30.0 / math.max(5.0, telemetry.altitudeMeters + 12.0)).clamp(0.4, 2.2);
    final terrainLines = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 1.0;
    for (int i = 1; i <= 7; i++) {
      final y = horizonY + math.pow(i / 7.0, 1.8) * (size.height - horizonY) * gridScale.clamp(0.7, 1.3);
      if (y < size.height * 1.2) {
        canvas.drawLine(Offset(-size.width * 0.2, y), Offset(size.width * 1.2, y), terrainLines);
      }
    }

    canvas.restore();
  }

  void _paintBottomOpticalCamera(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF0F291E));
    final grid = Paint()
      ..color = Colors.white12
      ..strokeWidth = 1.0;
    final step = (44.0 - telemetry.altitudeMeters * 0.5).clamp(18.0, 48.0);
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final tp = TextPainter(
      text: const TextSpan(
        text: 'CÂMERA INFERIOR • FLUXO ÓPTICO',
        style: TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(size.width / 2 - tp.width / 2, 62));
  }

  @override
  bool shouldRepaint(covariant _ScenicAerialPainter oldDelegate) => true;
}

class _GridlinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white24
      ..strokeWidth = 0.7;
    // Regra dos terços
    canvas.drawLine(Offset(size.width / 3, 0), Offset(size.width / 3, size.height), p);
    canvas.drawLine(Offset(size.width * 2 / 3, 0), Offset(size.width * 2 / 3, size.height), p);
    canvas.drawLine(Offset(0, size.height / 3), Offset(size.width, size.height / 3), p);
    canvas.drawLine(Offset(0, size.height * 2 / 3), Offset(size.width, size.height * 2 / 3), p);
    // Diagonais sutis
    final d = Paint()
      ..color = Colors.white12
      ..strokeWidth = 0.6;
    canvas.drawLine(Offset.zero, Offset(size.width, size.height), d);
    canvas.drawLine(Offset(size.width, 0), Offset(0, size.height), d);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ZebraOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x44EF4444)
      ..strokeWidth = 1.5;
    for (double i = -size.height; i < size.width * 0.45; i += 10) {
      canvas.drawLine(Offset(i + size.width * 0.55, 40), Offset(i + size.width * 0.62, 130), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class LiveHistogramWidget extends StatelessWidget {
  final double ev;
  final VoidCallback onClose;

  const LiveHistogramWidget({super.key, required this.ev, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 144,
      height: 54,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xBA09111E),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white24),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _HistogramPainter(ev)),
          ),
          Positioned(
            top: 0,
            left: 0,
            child: GestureDetector(
              onTap: onClose,
              child: const Icon(Icons.close, size: 13, color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistogramPainter extends CustomPainter {
  final double ev;
  _HistogramPainter(this.ev);

  @override
  void paint(Canvas canvas, Size size) {
    final shift = ev * 0.15;
    final path = Path()..moveTo(0, size.height);
    const bars = 26;
    for (int i = 0; i <= bars; i++) {
      final t = i / bars;
      final x = t * size.width;
      final bell1 = math.exp(-math.pow((t - (0.35 + shift)) * 5.2, 2));
      final bell2 = 0.7 * math.exp(-math.pow((t - (0.68 + shift)) * 6.5, 2));
      final h = (bell1 + bell2).clamp(0.05, 1.0) * (size.height - 6);
      path.lineTo(x, size.height - h);
    }
    path.lineTo(size.width, size.height);
    path.close();
    canvas.drawPath(path, Paint()..color = Colors.white70);
  }

  @override
  bool shouldRepaint(covariant _HistogramPainter oldDelegate) => oldDelegate.ev != ev;
}
