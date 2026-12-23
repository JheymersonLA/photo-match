import 'dart:typed_data';

import '../review/review.dart';
import '../review/store.dart';
import 'common.dart';
import 'design.dart';
import 'viewer.dart';

class SwipeCard extends StatefulWidget {
  const SwipeCard({required this.review, required this.preview, super.key});
  final Review review;
  final Preview preview;

  @override
  State<SwipeCard> createState() => SwipeCardState();
}

class SwipeCardState extends State<SwipeCard>
    with SingleTickerProviderStateMixin {
  static const threshold = .27;
  bool viewing = false;
  double cardWidth = 1;
  late final AnimationController motion =
      AnimationController(vsync: this, duration: MonoMotion.fast)
        ..addListener(() {
          setState(
            () => offset = Offset.lerp(
              from,
              to,
              Curves.easeOut.transform(motion.value),
            )!,
          );
        });
  Offset from = Offset.zero, to = Offset.zero, offset = Offset.zero;
  bool dragging = false;
  bool get enabled =>
      widget.review.canDecide && widget.preview == widget.review.current;

  @override
  void didUpdateWidget(SwipeCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preview != widget.preview || (dragging && !enabled)) {
      motion.stop();
      dragging = false;
      offset = Offset.zero;
    }
  }

  @override
  void dispose() {
    motion.dispose();
    super.dispose();
  }

  Future<void> _animate(Offset target) async {
    from = offset;
    to = target;
    try {
      await motion.forward(from: 0).orCancel;
    } on TickerCanceled {
      // A lifecycle refresh or navigation disposed the outgoing card.
    }
  }

  Future<void> _open() async {
    if (!enabled || motion.isAnimating || dragging || viewing) return;
    viewing = true;
    final id = widget.preview.id;
    final review = widget.review;
    final defer = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => PhotoViewer(review, id),
      ),
    );
    viewing = false;
    if (mounted && defer == true && enabled && widget.preview.id == id) {
      await review.skip(widget.preview);
    }
  }

  Future<void> choose(Decision decision) async {
    if (!enabled || motion.isAnimating || dragging || viewing) return;
    cardWidth = context.size!.width;
    final preview = widget.preview;
    final direction = decision == Decision.keep ? 1 : -1;
    final animation = _animate(Offset(direction * cardWidth * 1.5, offset.dy));
    await widget.review.decide(preview, decision, animation: animation);
    if (mounted && widget.review.current == preview) {
      await _animate(Offset.zero);
    }
  }

  void _end() {
    if (!dragging) return;
    dragging = false;
    if (enabled && offset.dx.abs() >= cardWidth * threshold) {
      choose(offset.dx > 0 ? Decision.keep : Decision.trash);
    } else {
      _animate(Offset.zero);
    }
  }

  Widget _error(Preview preview) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(MonoSpace.md),
      child: Notice(
        MonoIcons.error,
        'Foto indisponível',
        'Confira a conexão ou pule esta foto para revisar depois.',
        error: true,
        children: [
          ActionButton(
            'Tentar de novo',
            () => widget.review.retry(preview),
            icon: Icons.refresh_rounded,
          ),
          gap,
          ActionButton(
            'Pular',
            () => widget.review.skip(preview),
            icon: MonoIcons.next,
          ),
        ],
      ),
    ),
  );

  Widget _image(Preview preview) => FutureBuilder<Uint8List?>(
    key: ObjectKey(preview),
    future: preview.bytes,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return ValueListenableBuilder<double?>(
          valueListenable: preview.progress,
          builder: (_, value, _) => ProgressView(progress: value),
        );
      }
      if (snapshot.data == null) return _error(preview);
      return Image.memory(
        snapshot.data!,
        fit: BoxFit.contain,
        semanticLabel: 'Foto para revisar. Toque para ampliar e ver detalhes.',
        errorBuilder: (_, _, _) => _error(preview),
        frameBuilder: (context, child, frame, _) {
          if (frame == null) return const ProgressView();
          if (!preview.displayed) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) widget.review.displayed(preview);
            });
          }
          return child;
        },
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final keep = offset.dx > 0;
    final ratio = offset.dx / cardWidth;
    final intensity = (ratio.abs() / threshold).clamp(0.0, 1.0);
    final c = context.colors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? _open : null,
      onHorizontalDragStart: enabled
          ? (_) {
              dragging = !motion.isAnimating && enabled && !viewing;
              if (dragging) cardWidth = context.size!.width;
            }
          : null,
      onHorizontalDragUpdate: enabled
          ? (event) {
              if (dragging && enabled) setState(() => offset += event.delta);
            }
          : null,
      onHorizontalDragEnd: enabled ? (_) => _end() : null,
      onHorizontalDragCancel: () {
        if (!dragging) return;
        dragging = false;
        _animate(Offset.zero);
      },
      child: Transform.translate(
        offset: offset,
        child: Transform.rotate(
          angle: ratio.clamp(-1, 1) * .18,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(MonoRadius.xl),
            child: ColoredBox(
              color: c.surface,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _image(widget.preview),
                  if (intensity > 0)
                    ColoredBox(
                      key: const ValueKey('swipe-tint'),
                      color:
                          (keep
                                  ? Colors.greenAccent.shade700
                                  : Colors.redAccent.shade400)
                              .withValues(alpha: intensity * .42),
                    ),
                  if (offset.dx.abs() > MonoSpace.xxs)
                    Align(
                      alignment: keep ? Alignment.topLeft : Alignment.topRight,
                      child: Padding(
                        padding: const EdgeInsets.all(MonoSpace.md),
                        child: Opacity(
                          opacity: (ratio.abs() * 7).clamp(0, 1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: MonoSpace.md,
                              vertical: MonoSpace.sm,
                            ),
                            decoration: BoxDecoration(
                              color: keep ? c.inverse : c.background,
                              border: Border.all(color: c.text, width: 2),
                              borderRadius: BorderRadius.circular(
                                MonoRadius.full,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  keep ? keepIcon : binIcon,
                                  color: keep ? c.onInverse : c.text,
                                ),
                                const SizedBox(width: MonoSpace.xs),
                                Flexible(
                                  child: Text(
                                    keep ? 'MANTER' : 'LIXEIRA',
                                    style: context.type.labelLarge!.copyWith(
                                      color: keep ? c.onInverse : c.text,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
