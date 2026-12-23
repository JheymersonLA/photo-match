import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:photo_match/gallery/gallery.dart';
import 'package:photo_match/main.dart';
import 'package:photo_match/review/review.dart';
import 'package:photo_match/ui/design.dart';
import 'package:photo_match/ui/swipe_card.dart';

import 'fakes.dart';

Future<Review> start(
  WidgetTester tester,
  FakeGallery gallery, {
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = scale == 1
      ? const Size(390, 844)
      : const Size(320, 620);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final review = Review(gallery, MemoryStore());
  await tester.pumpWidget(PhotoMatch(review: review));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  return review;
}

Future<void> showPhoto(WidgetTester tester, Review review) async {
  for (var i = 0; i < 40 && !review.canDecide; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pump();
  expect(review.canDecide, isTrue);
}

void main() {
  final png = File(
    'android/app/src/main/res/mipmap-mdpi/ic_launcher.png',
  ).readAsBytesSync();

  testWidgets('card inteiro, gesto curto, lixeira, desfazer e manter', (
    tester,
  ) async {
    final gallery = FakeGallery(2)..image = png;
    final review = await start(tester, gallery);
    await showPhoto(tester, review);
    final id = review.current!.id;
    final card = find.byType(SwipeCard);
    final photo = find.descendant(of: card, matching: find.byType(Image));
    expect(tester.widget<Image>(photo).fit, BoxFit.contain);
    final rect = tester.getRect(card);
    expect(rect.width, greaterThanOrEqualTo(374));
    expect(rect.height, greaterThan(630));
    final hint = tester.getRect(find.text('Deslize para decidir'));
    expect(hint.top, greaterThan(rect.bottom));
    final undo = tester.getCenter(find.byTooltip('Desfazer'));
    final trash = tester.getCenter(find.text('Lixeira'));
    final keep = tester.getCenter(find.text('Manter'));
    expect(undo.dx, lessThan(trash.dx));
    expect(trash.dx, lessThan(keep.dx));
    for (final center in [undo, trash, keep]) {
      expect(center.dy, greaterThan(hint.bottom));
      expect(center.dy, lessThan(844));
    }
    await tester.drag(card, const Offset(-65, 0));
    await tester.pumpAndSettle();
    expect(review.current?.id, id);
    final drag = await tester.startGesture(tester.getCenter(card));
    await drag.moveBy(const Offset(-40, 0));
    await drag.moveBy(const Offset(-130, 0));
    await tester.pump();
    expect(find.text('LIXEIRA'), findsOneWidget);
    await drag.up();
    await tester.pumpAndSettle();
    expect(review.trash, [id]);
    await tester.tap(find.byTooltip('Desfazer'));
    await tester.pumpAndSettle();
    expect(review.current?.id, id);
    await tester.tap(find.text('Manter'));
    await tester.pumpAndSettle();
    expect(review.kept, 1);
    await tester.drag(card, const Offset(180, 0));
    await tester.pumpAndSettle();
    expect(find.text('Revisão concluída'), findsOneWidget);
    expect(review.kept, 2);
    await tester.tap(find.text('Rever mantidas'));
    await tester.pumpAndSettle();
    expect(review.kept, 0);
  });

  testWidgets('a intensidade muda com a distância, a direção e o retorno', (
    tester,
  ) async {
    final review = await start(tester, FakeGallery(2)..image = png);
    await showPhoto(tester, review);
    final id = review.current!.id;
    final tint = find.byKey(const ValueKey('swipe-tint'));
    Color color() => tester.widget<ColoredBox>(tint).color;
    expect(tint, findsNothing);
    final drag = await tester.startGesture(
      tester.getCenter(find.byType(SwipeCard)),
    );
    await drag.moveBy(const Offset(-30, 0));
    await drag.moveBy(const Offset(-30, 0));
    await tester.pump();
    final red = color();
    expect(red.r, greaterThan(red.g));
    await drag.moveBy(const Offset(-45, 0));
    await tester.pump();
    expect(color().a, greaterThan(red.a));
    await drag.moveBy(const Offset(110, 0));
    await tester.pump();
    final green = color();
    expect(green.g, greaterThan(green.r));
    expect(find.text('MANTER'), findsOneWidget);
    await drag.moveBy(const Offset(50, 0));
    await tester.pump();
    expect(color().a, greaterThan(green.a));
    await drag.cancel();
    await tester.pumpAndSettle();
    expect(tint, findsNothing);
    expect(review.current?.id, id);
    expect(review.reviewed, 0);
  });

  testWidgets('ampliar, consultar detalhes e rever a foto adiada', (
    tester,
  ) async {
    final review = await start(tester, FakeGallery(2)..image = png);
    await showPhoto(tester, review);
    final id = review.current!.id;
    await tester.tap(find.byType(SwipeCard));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.textContaining('3024 × 4032 px'), findsOneWidget);
    expect(find.textContaining('1,0 KB'), findsOneWidget);
    expect(find.textContaining('2024'), findsOneWidget);
    await tester.tap(find.text('Revisar depois'));
    await tester.pumpAndSettle();
    expect(review.current?.id, isNot(id));
    expect(review.canUndo, isFalse);
    expect(review.reviewed, 0);
    expect(review.skipped, 1);
    await tester.tap(find.text('Manter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rever pendentes'));
    await tester.pumpAndSettle();
    expect(review.current?.id, id);
    expect(review.kept, 1);
    expect(review.skipped, 0);
  });

  testWidgets('o visor oculta a foto e o adiamento se o acesso mudar', (
    tester,
  ) async {
    final gallery = FakeGallery(2)
      ..image = png
      ..bytes = null;
    final review = await start(tester, gallery, scale: 2);
    await showPhoto(tester, review);
    await tester.tap(find.byType(SwipeCard));
    await tester.pumpAndSettle();
    expect(find.textContaining('3024 × 4032 px'), findsOneWidget);
    expect(find.textContaining('≈'), findsNothing);
    gallery.access = Access.limited;
    gallery.ids.remove(review.current!.id);
    await review.refresh();
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
    expect(find.text('Revisar depois'), findsNothing);
    expect(find.textContaining('3024 × 4032 px'), findsNothing);
    expect(find.text('Foto fora da seleção atual.'), findsOneWidget);
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();
    expect(review.current!.id, gallery.ids.single);
    expect(review.skipped, 0);
  });

  testWidgets('grade abre foto, seleciona e restaura todas', (tester) async {
    final gallery = FakeGallery(2)..image = png;
    final review = await start(tester, gallery);
    await showPhoto(tester, review);
    await tester.tap(find.text('Lixeira'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MonoPill));
    await tester.pumpAndSettle();
    expect(find.text('Lixeira do app'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Abrir foto 1'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('Revisar depois'), findsNothing);
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selecionar todas'));
    await tester.pump();
    await tester.tap(find.text('Restaurar'));
    await tester.pumpAndSettle();
    expect(review.trash, isEmpty);
    expect(gallery.ids.length, 2);
  });

  testWidgets('download pendente e falha nunca permitem decidir', (
    tester,
  ) async {
    final gallery = FakeGallery(1)..download = Completer<Uint8List?>();
    final review = await start(tester, gallery);
    expect(find.text('iCloud · 35%'), findsOneWidget);
    await tester.tap(find.text('Manter'));
    gallery.download!.complete(null);
    await tester.pumpAndSettle();
    expect(review.canDecide, isFalse);
    expect(find.text('Foto indisponível'), findsOneWidget);
    await tester.tap(find.text('Pular'));
    await tester.pumpAndSettle();
    expect(review.kept, 0);
    expect(review.skipped, 1);
  });

  testWidgets('fonte dobrada e acesso limitado em celular pequeno', (
    tester,
  ) async {
    final gallery = FakeGallery(2)
      ..access = Access.limited
      ..image = png;
    final review = await start(tester, gallery, scale: 2);
    await showPhoto(tester, review);
    expect(find.text('Ampliar seleção'), findsOneWidget);
    await tester.ensureVisible(find.text('Lixeira'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lixeira'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 600));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MonoPill));
    await tester.pumpAndSettle();
    expect(find.text('Mover para a lixeira do celular'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'ação da grade envia só a selecionada, sem diálogo intermediário',
    (tester) async {
      final gallery = FakeGallery(3)..image = png;
      final review = await start(tester, gallery);
      await showPhoto(tester, review);
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('Lixeira'));
        await tester.pumpAndSettle();
      }
      final first = review.trash.first;
      final last = review.trash.last;
      await tester.tap(find.byType(MonoPill));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Selecionar foto 1'));
      await tester.pump();
      await tester.tap(find.text('Mover para a lixeira do celular'));
      await tester.pumpAndSettle();
      expect(review.trash, [last]);
      expect(gallery.ids, isNot(contains(first)));
      expect(gallery.ids, contains(last));
    },
  );

  testWidgets('notificação da galeria atualiza a foto em foco', (tester) async {
    final gallery = FakeGallery(2)..image = png;
    final review = await start(tester, gallery);
    await showPhoto(tester, review);
    gallery.ids.remove(review.current!.id);
    gallery.events.add(null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    expect(review.current?.id, gallery.ids.single);
  });

  testWidgets('primeira visita, negativas e galeria vazia', (tester) async {
    final gallery = FakeGallery(0)..access = Access.initial;
    final review = await start(tester, gallery, scale: 2);
    expect(find.text('Escolher acesso'), findsOneWidget);
    for (final state in [Access.denied, Access.blocked, Access.full]) {
      gallery.access = state;
      await review.refresh();
      await tester.pumpAndSettle();
      expect(
        find.text(state == Access.full ? 'Nenhuma foto' : 'Abrir Ajustes'),
        findsOneWidget,
      );
    }
  });
}
