import 'package:flutter/material.dart';
import '../../core/managers/drone_controller.dart';
import '../../core/models/drone_telemetry.dart';
import '../../core/models/flight_settings.dart';
import '../../core/theme/dji_theme.dart';
import 'album_screen.dart';
import 'flight_hud_screen.dart';
import 'preflight_map_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatelessWidget {
  final DroneController controller;

  const HomeScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final t = controller.telemetry;
        final s = controller.settings;

        return Scaffold(
          backgroundColor: DjiTheme.bgPrimary,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 680;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Column(
                    children: [
                      _buildTopBar(context, s, isCompact),
                      const SizedBox(height: 12),
                      Expanded(
                        child: isCompact
                            ? SingleChildScrollView(
                                child: Column(
                                  children: [
                                    SizedBox(height: 290, child: _buildHeroCard(context, t)),
                                    const SizedBox(height: 10),
                                    SizedBox(height: 155, child: _buildFlySpotsCard(context)),
                                    const SizedBox(height: 10),
                                    SizedBox(height: 150, child: _buildAcademyCard(t, s)),
                                  ],
                                ),
                              )
                            : Row(
                                children: [
                                  Expanded(
                                    flex: 4,
                                    child: Column(
                                      children: [
                                        Expanded(flex: 5, child: _buildFlySpotsCard(context)),
                                        const SizedBox(height: 10),
                                        Expanded(flex: 4, child: _buildAcademyCard(t, s)),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(flex: 6, child: _buildHeroCard(context, t)),
                                ],
                              ),
                      ),
                      const SizedBox(height: 10),
                      _buildBottomNav(context),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, FlightSettings s, bool isCompact) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ProfileScreen(controller: controller)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset('assets/icon/app_icon.png', width: 34, height: 34),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AeroFly L900',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  if (!isCompact)
                    const Text(
                      'Piloto • Conectado ao Perfil',
                      style: TextStyle(fontSize: 10.5, color: DjiTheme.textSecondary),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: DjiTheme.bgSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _modeChip(
                          label: 'Simulador 3D',
                          active: s.useSimulator,
                          onTap: () => controller.switchConnectionMode(useSimulator: true),
                        ),
                        _modeChip(
                          label: 'L900 Wi-Fi (UDP)',
                          active: !s.useSimulator,
                          onTap: () => controller.switchConnectionMode(useSimulator: false),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => _showConnectionGuide(context),
                    icon: const Icon(Icons.wifi_tethering, size: 16, color: DjiTheme.djiCyan),
                    label: const Text('Guia Wi-Fi', style: TextStyle(fontSize: 11.5, color: Colors.white)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.white24),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFlySpotsCard(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PreflightMapScreen(controller: controller)),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF132743), Color(0xFF0A1424)],
          ),
          border: Border.all(color: Colors.white12),
        ),
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _MiniGeoPreviewPainter())),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on, color: DjiTheme.djiCyan, size: 17),
                    const SizedBox(width: 5),
                    const Expanded(
                      child: Text(
                        'Fly Spots • Zonas GEO',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: DjiTheme.greenSafe.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Zona Livre',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: DjiTheme.greenSafe,
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                const Text(
                  'Ver mapa aéreo, vento, satélites e zonas de restrição antes de decolar →',
                  style: TextStyle(fontSize: 11, color: Colors.white70),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAcademyCard(DroneTelemetry t, FlightSettings s) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: DjiTheme.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.school, color: DjiTheme.amberWarn, size: 15),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Checklist & Academy L900',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _checkRow(
                    'Bateria Drone (${t.batteryPercent.toStringAsFixed(0)}% • ${t.batteryVoltage.toStringAsFixed(2)}V)',
                    t.batteryPercent > 30,
                  ),
                  _checkRow('GPS Travado (${t.satellites} satélites)', t.satellites >= 10),
                  _checkRow(
                    'RTH Preditivo (${s.smartBatteryRthEnabled ? "Ativo" : "Manual"})',
                    s.smartBatteryRthEnabled,
                  ),
                ],
              ),
            ),
          ),
          const Text(
            'Dica: Em campo aberto, calibre a bússola ao mudar de cidade.',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9.5, color: DjiTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard(BuildContext context, DroneTelemetry t) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF101C32), Color(0xFF080F1D)],
        ),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: t.isConnected
                      ? DjiTheme.greenSafe.withValues(alpha: 0.18)
                      : DjiTheme.amberWarn.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: t.isConnected ? DjiTheme.greenSafe : DjiTheme.amberWarn,
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.circle,
                      size: 8,
                      color: t.isConnected ? DjiTheme.greenSafe : DjiTheme.amberWarn,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      t.isSimulator
                          ? 'Simulador L900 Pronto'
                          : (t.isConnected ? 'L900 Wi-Fi Conectado' : 'Procurando L900 Wi-Fi...'),
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  'UDP ${controller.protocolConfig.droneIp}:${controller.protocolConfig.controlPort}',
                  overflow: TextOverflow.ellipsis,
                  style: DjiTheme.tabularMono.copyWith(fontSize: 10.5, color: DjiTheme.textSecondary),
                ),
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: Image.asset('assets/images/drone_hero.png', fit: BoxFit.contain),
            ),
          ),
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LYZRC L900 Pro 5G',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'Câmera 4K • Brushless GPS • RTH Inteligente',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: DjiTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: DjiTheme.djiBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                  elevation: 6,
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => FlightHudScreen(controller: controller)),
                  );
                },
                child: const Text(
                  'GO FLY',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 1.0),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: DjiTheme.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navBtn(
              icon: Icons.photo_library_outlined,
              label: 'Álbum (${controller.albumItems.length})',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AlbumScreen(controller: controller)),
              ),
            ),
            _navBtn(
              icon: Icons.map_outlined,
              label: 'Fly Spots',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => PreflightMapScreen(controller: controller)),
              ),
            ),
            _navBtn(
              icon: Icons.radar,
              label: 'Find My Drone',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProfileScreen(controller: controller, openFindDrone: true),
                ),
              ),
            ),
            _navBtn(
              icon: Icons.person_outline,
              label: 'Perfil (${controller.flightLogs.length} voos)',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ProfileScreen(controller: controller)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeChip({required String label, required bool active, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: active ? DjiTheme.djiBlue : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : DjiTheme.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _checkRow(String text, bool ok) => Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Row(
          children: [
            Icon(
              ok ? Icons.check_circle : Icons.error_outline,
              size: 14,
              color: ok ? DjiTheme.greenSafe : DjiTheme.amberWarn,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                text,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, color: Colors.white70),
              ),
            ),
          ],
        ),
      );

  Widget _navBtn({required IconData icon, required String label, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: DjiTheme.djiCyan),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  void _showConnectionGuide(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: DjiTheme.bgSurface,
        title: const Text(
          'Como conectar ao L900 Pro via Wi-Fi',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        content: const SingleChildScrollView(
          child: Text(
            '1. Ligue o L900 Pro em local aberto e aguarde os LEDs indicarem Wi-Fi ativo.\n'
            '2. No Android ou iPhone, abra Ajustes → Wi-Fi e conecte na rede do drone (ex: L900-Pro-5G-xxxx).\n'
            '3. No topo da Home ou na aba Transmission (•••), troque para "L900 Wi-Fi (UDP)".\n'
            '4. Se o firmware da sua placa usar portas ou bytes diferentes do padrão (192.168.1.1:8090 / 172.16.10.1:8080), escolha outro perfil em Transmission → Adaptador L900 UDP ou capture um pacote com PCAPdroid no Android e cole o hex.',
            style: TextStyle(fontSize: 12.5, height: 1.45, color: Colors.white70),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Entendi')),
        ],
      ),
    );
  }
}

class _MiniGeoPreviewPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final ring = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(Offset(size.width * 0.72, size.height * 0.52), 38, ring);
    canvas.drawCircle(
      Offset(size.width * 0.72, size.height * 0.52),
      22,
      Paint()..color = DjiTheme.greenSafe.withValues(alpha: 0.14),
    );
    canvas.drawCircle(
      Offset(size.width * 0.25, size.height * 0.65),
      28,
      Paint()..color = DjiTheme.djiBlue.withValues(alpha: 0.12),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
