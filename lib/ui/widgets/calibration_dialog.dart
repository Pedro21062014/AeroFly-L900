import 'package:flutter/material.dart';
import '../../core/managers/drone_controller.dart';
import '../../core/theme/dji_theme.dart';

class CalibrationDialog extends StatefulWidget {
  final DroneController controller;
  final bool isCompass;

  const CalibrationDialog({
    super.key,
    required this.controller,
    required this.isCompass,
  });

  @override
  State<CalibrationDialog> createState() => _CalibrationDialogState();
}

class _CalibrationDialogState extends State<CalibrationDialog> {
  int _step = 0; // 0 = pronto, 1 = passo 1, 2 = concluído

  void _start() {
    setState(() => _step = 1);
    if (widget.isCompass) {
      widget.controller.calibrateCompass();
    } else {
      widget.controller.calibrateGyro();
    }
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _step = 2);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: DjiTheme.bgSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      title: Row(
        children: [
          Icon(
            widget.isCompass ? Icons.explore : Icons.straighten,
            color: DjiTheme.djiCyan,
          ),
          const SizedBox(width: 8),
          Text(
            widget.isCompass ? 'Calibração da Bússola' : 'Calibração de Giroscópio (IMU)',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ],
      ),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _step == 2
                  ? Icons.check_circle
                  : (widget.isCompass ? Icons.rotate_90_degrees_ccw : Icons.crop_landscape),
              size: 52,
              color: _step == 2 ? DjiTheme.greenSafe : DjiTheme.djiBlue,
            ),
            const SizedBox(height: 12),
            Text(
              _step == 0
                  ? (widget.isCompass
                      ? 'Afaste-se de objetos metálicos. Ao iniciar, gire o L900 360° na horizontal e depois 360° com a câmera apontada para baixo.'
                      : 'Posicione o drone L900 em superfície plana e imóvel antes de iniciar a calibração dos sensores.')
                  : (_step == 1
                      ? (widget.isCompass
                          ? 'Enviando comando de calibração... Gire o drone suavemente.'
                          : 'Calibrando eixos X/Y/Z...')
                      : 'Calibração concluída com sucesso!'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, color: DjiTheme.textSecondary),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fechar'),
        ),
        if (_step == 0)
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: DjiTheme.djiBlue),
            onPressed: _start,
            child: const Text('Iniciar Calibração', style: TextStyle(color: Colors.white)),
          ),
      ],
    );
  }
}
