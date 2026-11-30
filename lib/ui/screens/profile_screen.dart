import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/managers/drone_controller.dart';
import '../../core/theme/dji_theme.dart';

class ProfileScreen extends StatefulWidget {
  final DroneController controller;
  final bool openFindDrone;

  const ProfileScreen({
    super.key,
    required this.controller,
    this.openFindDrone = false,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late bool _showFindDrone;
  bool _beepingLedActive = false;

  @override
  void initState() {
    super.initState();
    _showFindDrone = widget.openFindDrone;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final logs = widget.controller.flightLogs;
        final t = widget.controller.telemetry;
        final totalSecs = logs.fold<int>(0, (acc, e) => acc + e.durationSeconds);
        final maxDist = logs.fold<double>(0, (acc, e) => math.max(acc, e.maxDistanceMeters));

        return Scaffold(
          backgroundColor: DjiTheme.bgPrimary,
          appBar: AppBar(
            backgroundColor: DjiTheme.bgSurface,
            title: const Text('Perfil do Piloto & Find My Drone', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            actions: [
              TextButton.icon(
                icon: Icon(
                  _showFindDrone ? Icons.history : Icons.radar,
                  color: DjiTheme.djiCyan,
                  size: 18,
                ),
                label: Text(
                  _showFindDrone ? 'Ver Histórico de Voos' : 'Find My Drone',
                  style: const TextStyle(color: DjiTheme.djiCyan, fontWeight: FontWeight.w700),
                ),
                onPressed: () => setState(() => _showFindDrone = !_showFindDrone),
              ),
            ],
          ),
          body: _showFindDrone ? _buildFindMyDrone(t) : _buildFlightProfile(logs, totalSecs, maxDist),
        );
      },
    );
  }

  Widget _buildFlightProfile(List logs, int totalSecs, double maxDist) {
    final mins = totalSecs ~/ 60;
    final secs = totalSecs % 60;

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              _statCard('Total de Voos', '${logs.length}', Icons.flight_takeoff, DjiTheme.djiCyan),
              const SizedBox(width: 10),
              _statCard('Tempo Acumulado', '${mins}m ${secs}s', Icons.timer_outlined, DjiTheme.greenSafe),
              const SizedBox(width: 10),
              _statCard('Distância Máxima', '${maxDist.toStringAsFixed(0)} m', Icons.straighten, DjiTheme.amberWarn),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: DjiTheme.bgSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
              ),
              child: logs.isEmpty
                  ? const Center(
                      child: Text(
                        'Nenhum voo finalizado ainda. Decole e pouse no Simulador ou no L900 real para registrar o histórico.',
                        style: TextStyle(color: DjiTheme.textSecondary, fontSize: 12),
                      ),
                    )
                  : ListView.separated(
                      itemCount: logs.length,
                      separatorBuilder: (_, __) => const Divider(color: Colors.white12),
                      itemBuilder: (_, i) {
                        final item = logs[i];
                        return ListTile(
                          dense: true,
                          leading: Icon(
                            item.triggeredAutoRth ? Icons.home_filled : Icons.flight,
                            color: item.triggeredAutoRth ? DjiTheme.amberWarn : DjiTheme.djiCyan,
                          ),
                          title: Text(
                            '${item.modeLabel} • Duração ${item.durationSeconds}s',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            'Alt Máx: ${item.maxAltitudeMeters.toStringAsFixed(1)}m • Dist Máx: ${item.maxDistanceMeters.toStringAsFixed(0)}m • Bat Fim: ${item.endBatteryPercent.toStringAsFixed(0)}%',
                            style: const TextStyle(fontSize: 11, color: DjiTheme.textSecondary),
                          ),
                          trailing: Text(
                            '${item.timestamp.hour.toString().padLeft(2, '0')}:${item.timestamp.minute.toString().padLeft(2, '0')}',
                            style: DjiTheme.tabularMono.copyWith(fontSize: 11, color: DjiTheme.textMuted),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String val, IconData icon, Color c) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: DjiTheme.bgSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(
            children: [
              Icon(icon, color: c, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, color: DjiTheme.textSecondary),
                    ),
                    Text(
                      val,
                      overflow: TextOverflow.ellipsis,
                      style: DjiTheme.tabularMono.copyWith(fontSize: 15, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  Widget _buildFindMyDrone(dynamic t) {
    return LayoutBuilder(
      builder: (context, c) {
        final isCompact = c.maxWidth < 600;
        final radar = Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _FindDroneRadarPainter(
                  droneLat: t.droneLat as double,
                  droneLng: t.droneLng as double,
                  pilotLat: t.pilotLat as double,
                  pilotLng: t.pilotLng as double,
                  beeping: _beepingLedActive,
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xCC09111E),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white24),
                ),
                child: Text(
                  'Última posição GPS do L900: ${(t.droneLat as double).toStringAsFixed(5)}, ${(t.droneLng as double).toStringAsFixed(5)}',
                  style: DjiTheme.tabularMono.copyWith(fontSize: 11, color: DjiTheme.djiCyan),
                ),
              ),
            ),
          ],
        );

        final panel = Container(
          width: isCompact ? double.infinity : 260,
          color: DjiTheme.bgSurface,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Encontrar Meu Drone', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text(
                'Use a última coordenada de telemetria gravada em tempo real para localizar o L900 caso perca contato visual.',
                style: TextStyle(fontSize: 11.5, color: DjiTheme.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 12),
              Text(
                'Distância do Piloto: ${(t.distanceToHomeMeters as double).toStringAsFixed(1)} m',
                style: DjiTheme.tabularMono.copyWith(fontSize: 13, color: Colors.white),
              ),
              if (!isCompact) const Spacer() else const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _beepingLedActive ? DjiTheme.redCritical : DjiTheme.djiBlue,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: Icon(_beepingLedActive ? Icons.volume_off : Icons.notifications_active, color: Colors.white),
                  label: Text(
                    _beepingLedActive ? 'Parar Alerta LED / Bipe' : 'Piscar LEDs & Bipe',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                  onPressed: () => setState(() => _beepingLedActive = !_beepingLedActive),
                ),
              ),
            ],
          ),
        );

        return isCompact
            ? Column(children: [Expanded(child: radar), panel])
            : Row(children: [Expanded(flex: 6, child: radar), panel]);
      },
    );
  }
}

class _FindDroneRadarPainter extends CustomPainter {
  final double droneLat;
  final double droneLng;
  final double pilotLat;
  final double pilotLng;
  final bool beeping;

  _FindDroneRadarPainter({
    required this.droneLat,
    required this.droneLng,
    required this.pilotLat,
    required this.pilotLng,
    required this.beeping,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF0C1829));
    final c = Offset(size.width / 2, size.height / 2);

    for (final r in [45.0, 90.0, 135.0]) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = Colors.white12
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }

    // Piloto no centro
    canvas.drawCircle(c, 7, Paint()..color = DjiTheme.greenSafe);

    // Drone deslocado
    final dEast = (droneLng - pilotLng) * 111320 * math.cos(pilotLat * math.pi / 180);
    final dNorth = (droneLat - pilotLat) * 111320;
    final dronePt = Offset(
      (c.dx + dEast * 1.1).clamp(24.0, size.width - 24),
      (c.dy - dNorth * 1.1).clamp(24.0, size.height - 24),
    );

    canvas.drawLine(c, dronePt, Paint()..color = DjiTheme.djiCyan.withValues(alpha: 0.5)..strokeWidth = 1.5);
    if (beeping) {
      canvas.drawCircle(
        dronePt,
        22,
        Paint()..color = DjiTheme.redCritical.withValues(alpha: 0.35),
      );
    }
    canvas.drawCircle(dronePt, 9, Paint()..color = DjiTheme.amberWarn);
  }

  @override
  bool shouldRepaint(covariant _FindDroneRadarPainter oldDelegate) => true;
}
