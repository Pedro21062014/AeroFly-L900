import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aerofly_l900/core/managers/drone_controller.dart';
import 'package:aerofly_l900/main.dart';

void main() {
  testWidgets('Renderiza HomeScreen AeroFly L900 e abre FlightHudScreen sem erros', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(920, 440));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final controller = DroneController();
    await controller.initialize();

    await tester.pumpWidget(AeroFlyL900App(controller: controller));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('AeroFly L900'), findsOneWidget);
    expect(find.text('GO FLY'), findsOneWidget);
    expect(find.text('Simulador 3D'), findsOneWidget);

    await tester.tap(find.text('GO FLY'));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Decolar'), findsOneWidget);
    expect(find.text('RTH'), findsOneWidget);
    expect(find.text('Modos'), findsOneWidget);

    // Abre menu Configurações 5 abas (Safety / Control / Camera / Transmission / About)
    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Safety'), findsOneWidget);
    expect(find.text('Transmission'), findsOneWidget);

    // Desmonta árvore e encerra timers periódicos limpos antes do fim do teste
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    controller.dispose();
  });
}
