import '../gallery/gallery.dart';
import '../review/review.dart';
import '../review/store.dart';
import 'common.dart';
import 'design.dart';
import 'swipe_card.dart';
import 'trash.dart';

class Home extends StatefulWidget {
  const Home({required this.review, super.key});
  final Review review;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final card = GlobalKey<SwipeCardState>();
  Review get review => widget.review;
  bool opening = false;

  Future<void> _trash() async {
    if (opening || review.busy) return;
    opening = true;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => TrashPage(review)));
    opening = false;
  }

  Widget _header() => Row(
    children: [
      const Expanded(child: Brand()),
      if (review.granted) ...[
        gap,
        Semantics(
          label: 'Lixeira do app, ${quantity(review.trash.length)}',
          excludeSemantics: true,
          button: true,
          onTap: review.busy ? null : _trash,
          child: MonoPill(
            icon: binIcon,
            label: '${review.trash.length}',
            onTap: review.busy ? null : _trash,
          ),
        ),
      ],
    ],
  );

  Widget _permission() {
    final first = review.access == Access.initial;
    final blocked = review.access == Access.blocked;
    return Notice(
      MonoIcons.image,
      first ? 'Revise suas fotos' : 'Acesso às fotos',
      first
          ? 'Deslize para a direita para manter ou para a esquerda para separar na lixeira do app. Suas fotos ficam no celular.'
          : 'Permita o acesso às fotos para começar a revisão. Você pode mudar essa permissão nos Ajustes do celular.',
      children: [
        if (!blocked)
          ActionButton(
            first ? 'Escolher acesso' : 'Tentar novamente',
            review.busy ? null : review.request,
            icon: MonoIcons.next,
            primary: true,
          ),
        if (!first) ...[
          if (!blocked) gap,
          ActionButton(
            'Abrir Ajustes',
            review.busy ? null : review.settings,
            icon: MonoIcons.settings,
            primary: blocked,
          ),
        ],
      ],
    );
  }

  Widget _end() {
    if (review.total == 0) {
      return Notice(
        MonoIcons.image,
        'Nenhuma foto',
        review.access == Access.limited
            ? 'Amplie a seleção para revisar mais fotos.'
            : 'Quando houver fotos na galeria, elas aparecerão aqui.',
        children: [
          ActionButton(
            'Atualizar',
            review.refresh,
            icon: Icons.refresh_rounded,
          ),
        ],
      );
    }
    final skipped = review.skipped > 0;
    return Notice(
      skipped ? Icons.pause_circle_outline : Icons.check_circle_outline_rounded,
      skipped ? 'Fotos pendentes' : 'Revisão concluída',
      skipped
          ? 'Você deixou ${quantity(review.skipped)} para depois.'
          : 'Você revisou todas as fotos disponíveis. A lixeira do app continua separada.',
      children: [
        if (skipped)
          ActionButton(
            'Rever pendentes',
            () => review.restart(skippedOnly: true),
            icon: Icons.refresh_rounded,
          ),
        if (review.kept > 0) ...[
          if (skipped) gap,
          ActionButton(
            'Rever mantidas',
            review.restart,
            icon: Icons.replay_rounded,
          ),
        ],
        if (review.canUndo) ...[
          gap,
          ActionButton('Desfazer', review.undo, icon: undoIcon),
        ],
      ],
    );
  }

  Widget _actions() {
    final undo = Opacity(
      opacity: review.canUndo ? 1 : .4,
      child: MonoIconButton(
        icon: undoIcon,
        label: 'Desfazer',
        onPressed: review.canUndo ? review.undo : null,
      ),
    );
    final trash = ActionButton(
      'Lixeira',
      review.canDecide ? () => card.currentState?.choose(Decision.trash) : null,
      icon: binIcon,
    );
    final keep = ActionButton(
      'Manter',
      review.canDecide ? () => card.currentState?.choose(Decision.keep) : null,
      icon: keepIcon,
      primary: true,
    );
    if (large(context)) {
      return Column(
        children: [
          Row(
            children: [
              undo,
              gap,
              Expanded(child: trash),
            ],
          ),
          gap,
          keep,
        ],
      );
    }
    return Row(
      children: [
        undo,
        gap,
        Expanded(child: trash),
        gap,
        Expanded(child: keep),
      ],
    );
  }

  Widget _body() {
    if (review.failed) {
      return Notice(
        MonoIcons.error,
        'Algo deu errado',
        review.message ?? 'Tente novamente.',
        error: true,
        children: [ActionButton('Tentar novamente', review.refresh)],
      );
    }
    if (review.access == null) return const ProgressView();
    if (!review.granted) return _permission();
    final preview = review.current;
    if (preview == null) return review.busy ? const ProgressView() : _end();
    final reviewed = review.reviewed;
    final total = review.total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: MonoSpace.xs),
          child: Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : (reviewed / total).clamp(0, 1),
                  semanticsLabel: 'Fotos revisadas',
                  color: context.colors.text,
                  backgroundColor: context.colors.surfaceHigh,
                  borderRadius: BorderRadius.circular(MonoRadius.full),
                  minHeight: MonoSpace.xxs,
                ),
              ),
              gap,
              Text(
                '$reviewed de $total',
                style: context.type.labelMedium!.copyWith(
                  color: context.colors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: MonoSpace.xs),
        Expanded(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).width * .85,
            child: SwipeCard(key: card, preview: preview, review: review),
          ),
        ),
        const SizedBox(height: MonoSpace.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.west_rounded, color: context.colors.textMuted),
            gap,
            Flexible(
              child: Text(
                'Deslize para decidir',
                textAlign: TextAlign.center,
                style: context.type.bodyMedium!.copyWith(
                  color: context.colors.textMuted,
                ),
              ),
            ),
            gap,
            Icon(Icons.east_rounded, color: context.colors.textMuted),
          ],
        ),
        const SizedBox(height: MonoSpace.xs),
        _actions(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListenableBuilder(
        listenable: review,
        builder: (context, _) => CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                horizontal: MonoSpace.sm,
                vertical: MonoSpace.xs,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    _header(),
                    if (review.granted && review.access == Access.limited) ...[
                      gap,
                      MonoCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: MonoSpace.md,
                          vertical: MonoSpace.xxs,
                        ),
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: MonoSpace.xs,
                          children: [
                            Text(
                              'Acesso limitado',
                              style: context.type.bodyMedium,
                            ),
                            MonoButton(
                              label: 'Ampliar seleção',
                              variant: MonoButtonVariant.ghost,
                              icon: MonoIcons.add,
                              onPressed: review.busy ? null : review.expand,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  MonoSpace.xs,
                  0,
                  MonoSpace.xs,
                  MonoSpace.xs,
                ),
                child: _body(),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
