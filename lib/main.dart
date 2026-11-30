import 'package:flutter/material.dart';
import 'core/managers/drone_controller.dart';
import 'core/theme/dji_theme.dart';
import 'ui/screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = DroneController();
  await controller.initialize();
  runApp(AeroFlyL900App(controller: controller));
}

class AeroFlyL900App extends StatelessWidget {
  final DroneController controller;

  const AeroFlyL900App({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'AeroFly L900',
          debugShowCheckedModeBanner: false,
          theme: DjiTheme.darkTheme,
          home: HomeScreen(controller: controller),
        );
      },
    );
  }
}
