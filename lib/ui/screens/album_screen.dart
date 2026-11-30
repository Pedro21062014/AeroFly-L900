import 'package:flutter/material.dart';
import '../../core/managers/drone_controller.dart';
import '../../core/models/flight_log.dart';
import '../../core/theme/dji_theme.dart';

class AlbumScreen extends StatefulWidget {
  final DroneController controller;

  const AlbumScreen({super.key, required this.controller});

  @override
  State<AlbumScreen> createState() => _AlbumScreenState();
}

class _AlbumScreenState extends State<AlbumScreen> {
  String _filter = 'Todos'; // Todos, Fotos, Vídeos, Favoritos

  @override
  Widget build(BuildContext context) {
    final all = widget.controller.albumItems;
    final items = all.where((e) {
      if (_filter == 'Fotos') return !e.isVideo;
      if (_filter == 'Vídeos') return e.isVideo;
      if (_filter == 'Favoritos') return e.isFavorite;
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: DjiTheme.bgPrimary,
      appBar: AppBar(
        backgroundColor: DjiTheme.bgSurface,
        title: const Text('Álbum de Mídia & Telemetria SRT', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: DjiTheme.bgSurface,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final f in ['Todos', 'Fotos', 'Vídeos', 'Favoritos'])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f, style: const TextStyle(fontSize: 11.5)),
                        selected: _filter == f,
                        selectedColor: DjiTheme.djiBlue,
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.photo_library_outlined, size: 48, color: DjiTheme.textMuted),
                          SizedBox(height: 10),
                          Text('Nenhuma mídia capturada ainda.', style: TextStyle(color: DjiTheme.textSecondary)),
                          SizedBox(height: 4),
                          Text(
                            'Entre no modo GO FLY e toque no obturador para fotografar ou gravar.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11.5, color: DjiTheme.textMuted),
                          ),
                        ],
                      ),
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, c) => GridView.builder(
                      padding: const EdgeInsets.all(14),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: c.maxWidth < 600 ? 2 : 3,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.4,
                      ),
                      itemCount: items.length,
                      itemBuilder: (_, i) => _mediaCard(items[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _mediaCard(AlbumMediaItem item) {
    return GestureDetector(
      onTap: () => _openDetails(item),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: item.isVideo
                ? const [Color(0xFF0F294A), Color(0xFF0A1628)]
                : const [Color(0xFF10312B), Color(0xFF09171E)],
          ),
          border: Border.all(color: Colors.white12),
        ),
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  item.isVideo ? Icons.videocam : Icons.photo_camera,
                  size: 16,
                  color: DjiTheme.djiCyan,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    item.resolution,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    widget.controller.toggleFavoriteMedia(item.id);
                    setState(() {});
                  },
                  child: Icon(
                    item.isFavorite ? Icons.favorite : Icons.favorite_border,
                    size: 16,
                    color: item.isFavorite ? DjiTheme.redCritical : Colors.white54,
                  ),
                ),
              ],
            ),
            const Spacer(),
            if (item.isVideo)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'REC ${item.durationSeconds}s',
                  style: DjiTheme.tabularMono.copyWith(fontSize: 10, color: DjiTheme.amberWarn),
                ),
              ),
            const SizedBox(height: 4),
            Text(
              'H: ${item.altitudeMeters.toStringAsFixed(1)}m • D: ${item.distanceMeters.toStringAsFixed(0)}m',
              style: DjiTheme.tabularMono.copyWith(fontSize: 10, color: Colors.white70),
            ),
            Text(
              '${item.capturedAt.day.toString().padLeft(2, '0')}/${item.capturedAt.month.toString().padLeft(2, '0')} '
              '${item.capturedAt.hour.toString().padLeft(2, '0')}:${item.capturedAt.minute.toString().padLeft(2, '0')}',
              style: const TextStyle(fontSize: 9.5, color: DjiTheme.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  void _openDetails(AlbumMediaItem item) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: DjiTheme.bgSurface,
        title: Text(item.isVideo ? 'Detalhes do Vídeo (.SRT)' : 'Detalhes da Foto',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Formato: ${item.resolution}', style: const TextStyle(fontSize: 12.5)),
            const SizedBox(height: 6),
            Text('Telemetria embutida (.SRT):', style: TextStyle(fontSize: 11.5, color: DjiTheme.djiCyan)),
            const SizedBox(height: 4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                item.srtPreview,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: Colors.white70),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              widget.controller.deleteMedia(item.id);
              Navigator.pop(context);
              setState(() {});
            },
            child: const Text('Excluir', style: TextStyle(color: DjiTheme.redCritical)),
          ),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fechar')),
        ],
      ),
    );
  }
}
