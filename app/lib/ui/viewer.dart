import 'dart:typed_data';

import '../gallery/gallery.dart';
import '../review/review.dart';
import 'common.dart';
import 'design.dart';

class PhotoViewer extends StatefulWidget {
  const PhotoViewer(this.review, this.id, {this.fromTrash = false, super.key});
  final bool fromTrash;
  final Review review;
  final String id;
  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  final progress = ValueNotifier<double?>(null);
  Future<Uint8List?> _load() => widget.review.gallery.thumbnail(
    widget.id,
    2560,
    progress: (value) {
      if (mounted) progress.value = value;
    },
  );
  late Future<Uint8List?> photo = _load();

  @override
  void dispose() {
    progress.dispose();
    super.dispose();
  }

  Widget _retry() => Center(
    child: SingleChildScrollView(
      child: Notice(
        MonoIcons.error,
        'Foto indisponível',
        'Confira a conexão e tente novamente.',
        error: true,
        children: [
          ActionButton(
            'Tentar de novo',
            () => setState(() {
              progress.value = null;
              photo = _load();
            }),
          ),
        ],
      ),
    ),
  );

  late final details = widget.review.gallery.details(widget.id);

  Widget _metadata() => FutureBuilder<PhotoDetails?>(
    future: details,
    builder: (context, snapshot) {
      final info = snapshot.data;
      if (info == null) return const SizedBox.shrink();
      final parts = [
        if (info.date != null)
          MaterialLocalizations.of(context).formatShortDate(info.date!),
        if (info.width > 0 && info.height > 0)
          '${info.width} × ${info.height} px',
        if ((info.bytes ?? 0) > 0) formatBytes(info.bytes!),
      ];
      return Text(
        parts.join('  ·  '),
        style: context.type.bodyMedium!.copyWith(
          color: context.colors.textMuted,
        ),
      );
    },
  );

  Widget _photo() => FutureBuilder<Uint8List?>(
    future: photo,
    builder: (_, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return ValueListenableBuilder<double?>(
          valueListenable: progress,
          builder: (_, value, _) => ProgressView(progress: value),
        );
      }
      if (snapshot.data == null) return _retry();
      return InteractiveViewer(
        maxScale: 5,
        child: SizedBox.expand(
          child: Image.memory(
            snapshot.data!,
            fit: BoxFit.contain,
            semanticLabel: widget.fromTrash
                ? 'Foto na lixeira'
                : 'Foto para revisar',
            errorBuilder: (_, _, _) => _retry(),
          ),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListenableBuilder(
        listenable: widget.review,
        builder: (context, _) {
          final review = widget.review;
          final available =
              review.granted &&
              (widget.fromTrash
                  ? review.trash.contains(widget.id)
                  : review.current?.id == widget.id);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(MonoSpace.sm),
                child: Row(
                  children: [
                    MonoIconButton(
                      icon: Icons.close_rounded,
                      label: 'Fechar',
                      onPressed: () => Navigator.pop(context),
                    ),
                    gap,
                    if (available) Expanded(child: _metadata()),
                  ],
                ),
              ),
              Expanded(
                child: available
                    ? _photo()
                    : const Center(child: Text('Foto fora da seleção atual.')),
              ),
              if (available && !widget.fromTrash)
                Padding(
                  padding: const EdgeInsets.all(MonoSpace.md),
                  child: ActionButton(
                    'Revisar depois',
                    review.canDecide
                        ? () => Navigator.pop(context, true)
                        : null,
                    icon: Icons.schedule_rounded,
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}
