import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:photo_match/gallery/gallery.dart';
import 'package:photo_match/review/review.dart';
import 'package:photo_match/review/store.dart';

import 'fakes.dart';

Future<String> choose(
  Review review, [
  Decision decision = Decision.keep,
]) async {
  final photo = review.current!;
  review.displayed(photo);
  await review.decide(photo, decision);
  return photo.id;
}

void main() {
  late FakeGallery gallery;
  late MemoryStore store;
  late Review review;

  setUp(() {
    gallery = FakeGallery(12);
    store = MemoryStore();
    review = Review(gallery, store, random: Random(42));
  });
  tearDown(() => review.dispose());

  test(
    'cada lote confirmado é salvo antes de pedir o próximo e cancelar interrompe',
    () async {
      await review.refresh();
      final ids = [
        for (var i = 0; i < 5; i++) await choose(review, Decision.trash),
      ];
      gallery.maxTrashBatch = 2;
      var calls = 0;
      gallery.result = (batch) {
        calls++;
        expect(batch.length, 2);
        if (calls == 1) return batch;
        expect(store.data.trash, ids.skip(2).toSet());
        return {};
      };
      await review.delete(ids.toSet());
      expect(calls, 2);
      expect(review.trash, ids.skip(2).toList().reversed.toList());
      expect(store.data.history, ids.skip(2).toList());
    },
  );

  test(
    'embaralha sem repetir, consome índices sob demanda e pré-carrega três',
    () async {
      await review.refresh();
      expect(gallery.reads, 4);
      expect(gallery.fetched.length, 4);
      final seen = <String>{};
      while (review.current != null) {
        expect(
          seen.add(
            await choose(
              review,
              seen.length.isEven ? Decision.keep : Decision.trash,
            ),
          ),
          isTrue,
        );
      }
      expect(seen, gallery.ids.toSet());
      expect(seen.toList(), isNot(gallery.ids));
      expect(gallery.ids.length, 12);
      await review.refresh();
      expect(review.current, isNull);
      final trash = review.trash;
      await review.restart();
      expect(review.trash, trash);
      while (review.current != null) {
        expect(trash, isNot(contains(await choose(review))));
      }
      expect(review.kept, 6);
    },
  );

  test('desfaz em ordem, preserva o card pendente e limita a 50', () async {
    gallery.ids.addAll(List.generate(60, (i) => 'outra-$i'));
    await review.refresh();
    final order = [
      for (int i = 0; i < 52; i++)
        await choose(review, i.isEven ? Decision.keep : Decision.trash),
    ];
    expect(store.data.history.length, 50);
    final next = review.current!.id;
    for (final id in order.reversed.take(50)) {
      await review.undo();
      expect(review.current!.id, id);
    }
    expect(review.canUndo, isFalse);
    for (final id in order.skip(2)) {
      expect(await choose(review), id);
    }
    expect(review.current!.id, next);
  });

  test(
    'persiste em disco antes de avançar e ignora gravação incompleta',
    () async {
      final dir = await Directory.systemTemp.createTemp('review-');
      addTearDown(() => dir.delete(recursive: true));
      final first = Review(gallery, FileStore(() async => dir));
      await first.refresh();
      final kept = await choose(first);
      final trash = await choose(first, Decision.trash);
      first.dispose();
      await File('${dir.path}/review.json.tmp').writeAsString('{');
      final second = Review(gallery, FileStore(() async => dir));
      addTearDown(second.dispose);
      await second.refresh();
      expect(second.kept, 1);
      expect(second.trash, [trash]);
      expect(second.current!.id, isNot(anyOf(kept, trash)));
      await second.undo();
      expect(second.current!.id, trash);
      await second.undo();
      expect(second.current!.id, kept);
      expect((await second.store.read()).history, isEmpty);
    },
  );

  test('reconcilia exclusões externas e inclui novas fotos', () async {
    await review.refresh();
    final a = await choose(review);
    final b = await choose(review, Decision.trash);
    gallery.ids
      ..remove(a)
      ..remove(b)
      ..remove(review.current!.id)
      ..add('nova');
    await review.refresh();
    expect(store.data.kept, isEmpty);
    expect(review.trash, isEmpty);
    expect(review.canUndo, isFalse);
    final encountered = <String>{};
    while (review.current != null) {
      encountered.add(await choose(review));
    }
    expect(encountered, gallery.ids.toSet());
  });

  test(
    'acesso limitado ou negado preserva decisões invisíveis e histórico',
    () async {
      await review.refresh();
      final a = await choose(review);
      final b = await choose(review, Decision.trash);
      gallery.ids.removeWhere((id) => id == a || id == b);
      for (final access in [Access.denied, Access.blocked, Access.limited]) {
        gallery.access = access;
        await review.refresh();
        expect(store.data.history, [a, b]);
        expect(review.trash, isEmpty);
        expect(review.canUndo, isFalse);
      }
      await review.restart();
      gallery.ids.addAll([a, b]);
      gallery.access = Access.full;
      await review.refresh();
      expect(review.kept, 1);
      expect(review.trash, [b]);
      expect(review.canUndo, isTrue);
    },
  );

  test('restaurar devolve à revisão e remove a decisão do histórico', () async {
    await review.refresh();
    final id = await choose(review, Decision.trash);
    await review.restore({id});
    expect(review.canUndo, isFalse);
    expect(review.trash, isEmpty);
    final photos = <String>[];
    while (review.current != null) {
      photos.add(await choose(review));
    }
    expect(photos.length, gallery.ids.length);
    expect(photos, contains(id));
  });

  test('cancelamento e erro mantêm lixeira e desfazer', () async {
    await review.refresh();
    final id = await choose(review, Decision.trash);
    gallery.result = (_) => {};
    await review.delete({id});
    expect(review.trash, [id]);
    gallery.result = (_) => throw StateError('cancelado');
    await review.delete({id});
    expect(review.trash, [id]);
    await review.undo();
    expect(review.current?.id, id);
  });

  test(
    'sucesso parcial remove somente confirmadas, inclusive do histórico',
    () async {
      await review.refresh();
      final a = await choose(review, Decision.trash);
      final b = await choose(review, Decision.trash);
      gallery.result = (_) => {b};
      await review.delete({a, b});
      expect(review.trash, [a]);
      expect(store.data.history, [a]);
      await review.undo();
      expect(review.current?.id, a);
      expect(review.canUndo, isFalse);
    },
  );

  test('retorno nativo que ecoa o lote exige verificação individual', () async {
    gallery.ids
      ..clear()
      ..addAll(['a', 'b']);
    Future<Set<String>> move(bool revoke) => verifyMove(
      requested: {'a', 'b', 'inexistente'},
      permission: gallery.permission,
      visible: gallery.visible,
      submit: (ids) async {
        expect(ids, {'a', 'b'});
        gallery.ids.remove('b');
        if (revoke) gallery.access = Access.limited;
        return [...ids, 'intruso'];
      },
    );
    expect(await move(false), {'b'});
    gallery.ids.add('b');
    expect(await move(true), isEmpty);
  });

  test('ignora foto não exibida, toque simultâneo e callback antigo', () async {
    await review.refresh();
    final first = review.current!;
    await review.decide(first, Decision.trash);
    expect(store.data.history, isEmpty);
    review.displayed(first);
    await Future.wait([
      review.decide(first, Decision.keep),
      review.decide(first, Decision.trash),
      review.refresh(),
    ]);
    review.displayed(first);
    expect(review.canDecide, isFalse);
    expect(store.data.history, [first.id]);
    expect(review.trash, isEmpty);
  });

  test('falha ao persistir não avança o card', () async {
    await review.refresh();
    store.fail = true;
    final id = await choose(review);
    expect(review.current?.id, id);
    expect(review.message, isNotNull);
    expect(review.kept, 0);
  });

  test('omite tamanho desconhecido, pular não decide', () async {
    await review.refresh();
    expect(await review.totalBytes(gallery.ids), 12 * 1024);
    gallery.bytes = null;
    expect(await review.totalBytes(gallery.ids), isNull);
    while (review.current != null) {
      await review.skip(review.current!);
    }
    expect(store.data.history, isEmpty);
    await review.restart(skippedOnly: true);
    expect(review.current, isNotNull);
  });
}
