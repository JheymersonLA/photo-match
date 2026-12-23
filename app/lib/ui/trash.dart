import 'dart:typed_data';

import '../review/review.dart';
import 'common.dart';
import 'design.dart';
import 'viewer.dart';

class TrashPage extends StatefulWidget {
  const TrashPage(this.review, {super.key});
  final Review review;

  @override
  State<TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends State<TrashPage> {
  Review get review => widget.review;
  final selected = <String>{};
  Future<int?>? size;
  int revision = -1;
  bool opening = false;

  void _toggle(String id) {
    if (review.busy) return;
    setState(() {
      if (!selected.remove(id)) selected.add(id);
    });
  }

  Future<void> _open(String id) async {
    if (opening || review.busy) return;
    opening = true;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => PhotoViewer(review, id, fromTrash: true),
      ),
    );
    opening = false;
  }

  Widget _summary(List<String> ids) => Padding(
    padding: const EdgeInsets.all(MonoSpace.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            MonoIconButton(
              icon: Icons.arrow_back_rounded,
              label: 'Voltar',
              onPressed: () => Navigator.pop(context),
            ),
            gap,
            Expanded(
              child: Text('Lixeira do app', style: context.type.titleLarge),
            ),
          ],
        ),
        space,
        FutureBuilder<int?>(
          key: ValueKey(revision),
          future: size,
          builder: (_, snapshot) {
            final bytes = snapshot.data;
            var label = quantity(ids.length);
            if (bytes != null && bytes > 0) {
              label += ' · ${formatBytes(bytes)}';
            }
            return Text(label, style: context.type.titleLarge);
          },
        ),
        if (review.granted && review.hiddenTrash > 0) ...[
          gap,
          Text(
            'Fora da seleção atual: ${quantity(review.hiddenTrash)}. Essas fotos continuam salvas na lista.',
          ),
          MonoButton(
            label: 'Ampliar seleção',
            variant: MonoButtonVariant.ghost,
            onPressed: review.busy ? null : review.expand,
          ),
        ],
        if (ids.isNotEmpty) ...[
          const SizedBox(height: MonoSpace.xs),
          Text(
            'As fotos continuam na galeria até você confirmar a remoção no celular.',
            style: context.type.bodyMedium!.copyWith(
              color: context.colors.textMuted,
            ),
          ),
          gap,
          Wrap(
            spacing: MonoSpace.xs,
            runSpacing: MonoSpace.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ActionButton(
                selected.length == ids.length
                    ? 'Desmarcar'
                    : 'Selecionar todas',
                review.busy
                    ? null
                    : () => setState(() {
                        if (selected.length == ids.length) {
                          selected.clear();
                        } else {
                          selected.addAll(ids);
                        }
                      }),
                icon: selected.length == ids.length
                    ? Icons.deselect_rounded
                    : Icons.select_all_rounded,
              ),
              if (selected.isNotEmpty && selected.length != ids.length)
                MonoButton(
                  label: 'Limpar seleção',
                  variant: MonoButtonVariant.ghost,
                  onPressed: () => setState(selected.clear),
                ),
            ],
          ),
        ],
      ],
    ),
  );

  Widget _footer() {
    final targets = {...selected};
    final active = targets.isNotEmpty && !review.busy && review.granted;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .45,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.colors.border)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(MonoSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              targets.isEmpty
                  ? 'Selecione as fotos pelo círculo.'
                  : 'Seleção de ${quantity(targets.length)}',
              style: context.type.labelLarge,
            ),
            const SizedBox(height: MonoSpace.xs),
            Text(
              'O espaço só será liberado ao esvaziar a lixeira do sistema. Com o iCloud Fotos ativo, a exclusão vale para todos os dispositivos.',
              style: context.type.bodyMedium!.copyWith(
                color: context.colors.textMuted,
              ),
            ),
            gap,
            ActionButton(
              'Restaurar',
              active ? () => review.restore(targets) : null,
              icon: Icons.restore_rounded,
            ),
            gap,
            ActionButton(
              'Mover para a lixeira do celular',
              active ? () => review.delete(targets) : null,
              icon: binIcon,
              primary: true,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListenableBuilder(
        listenable: review,
        builder: (context, _) {
          final ids = review.granted ? review.trash : <String>[];
          if (revision != review.revision) {
            revision = review.revision;
            selected.retainAll(ids);
            size = review.totalBytes(ids);
          }
          return Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(child: _summary(ids)),
                    if (ids.isEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.all(MonoSpace.md),
                        sliver: SliverToBoxAdapter(
                          child: !review.granted
                              ? const Notice(
                                  MonoIcons.error,
                                  'Sem acesso',
                                  'Volte à revisão para verificar o acesso às fotos.',
                                  error: true,
                                )
                              : const Notice(
                                  binIcon,
                                  'Nada por aqui',
                                  'Deslize uma foto para a esquerda durante a revisão para separá-la aqui.',
                                ),
                        ),
                      ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: MonoSpace.md,
                        vertical: MonoSpace.xs,
                      ),
                      sliver: SliverGrid.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: large(context) ? 2 : 3,
                          crossAxisSpacing: MonoSpace.xs,
                          mainAxisSpacing: MonoSpace.xs,
                        ),
                        itemCount: ids.length,
                        itemBuilder: (_, index) {
                          final id = ids[index];
                          return _Tile(
                            key: ValueKey((id, revision)),
                            review: review,
                            id: id,
                            number: index + 1,
                            checked: selected.contains(id),
                            toggle: () => _toggle(id),
                            open: () => _open(id),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              if (ids.isNotEmpty) _footer(),
            ],
          );
        },
      ),
    ),
  );
}

class _Tile extends StatefulWidget {
  const _Tile({
    super.key,
    required this.review,
    required this.id,
    required this.number,
    required this.checked,
    required this.open,
    required this.toggle,
  });
  final Review review;
  final String id;
  final int number;
  final bool checked;
  final VoidCallback open, toggle;

  @override
  State<_Tile> createState() => _TileState();
}

class _TileState extends State<_Tile> {
  late final bytes = widget.review.gallery.thumbnail(widget.id, 360);
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(MonoRadius.md);
    const broken = Icon(Icons.broken_image_outlined);
    return ClipRRect(
      borderRadius: radius,
      child: ColoredBox(
        color: c.surface,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Semantics(
              label: 'Abrir foto ${widget.number}',
              button: true,
              child: GestureDetector(
                onTap: widget.open,
                onLongPress: widget.toggle,
                behavior: HitTestBehavior.opaque,
                child: FutureBuilder<Uint8List?>(
                  future: bytes,
                  builder: (_, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      );
                    }
                    if (snapshot.data == null) return broken;
                    return Image.memory(
                      snapshot.data!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => broken,
                    );
                  },
                ),
              ),
            ),
            if (widget.checked)
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: c.text, width: 2),
                    borderRadius: radius,
                  ),
                ),
              ),
            Align(
              alignment: Alignment.topRight,
              child: Semantics(
                checked: widget.checked,
                child: IconButton(
                  tooltip:
                      '${widget.checked ? 'Desmarcar' : 'Selecionar'} foto ${widget.number}',
                  onPressed: widget.toggle,
                  icon: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.background,
                    ),
                    child: Icon(
                      widget.checked
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: c.text,
                      size: MonoSpace.lg,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
