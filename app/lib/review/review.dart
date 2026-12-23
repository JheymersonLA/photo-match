import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../gallery/gallery.dart';
import 'store.dart';

class Preview {
  Preview(this.id, Gallery gallery, int edge) {
    bytes = gallery
        .thumbnail(
          id,
          edge,
          progress: (value) {
            if (value.isFinite) progress.value = value.clamp(0, 1);
          },
        )
        .timeout(const Duration(seconds: 50))
        .catchError((Object _) => null);
  }

  final String id;
  final progress = ValueNotifier<double?>(null);
  late final Future<Uint8List?> bytes;
  bool displayed = false;
}

class Review extends ChangeNotifier {
  Review(this.gallery, this.store, {Random? random, this.edge = 1440})
    : _random = random ?? Random();

  final Gallery gallery;
  final ReviewStore store;
  final Random _random;
  final int edge;

  Decisions _state = Decisions();
  Set<String> _visible = {};
  final _skipped = <String>{};
  final _pending = <String>[];
  final _previews = <String, Preview>{};
  final _indices = <int>[];
  int total = 0;
  Access? access;
  bool busy = false;
  bool _refreshPending = false;
  bool _disposed = false;
  bool failed = false;
  String? message;
  int revision = 0;
  int get skipped => _skipped.length;
  int get kept => _state.kept.where(_visible.contains).length;
  int get hiddenTrash => _state.trash.length - trash.length;
  List<String> get trash =>
      _state.trash.where(_visible.contains).toList().reversed.toList();
  Preview? get current => _previews[_pending.firstOrNull];
  bool get granted => access?.granted == true && !failed;
  bool get canUndo =>
      granted &&
      !busy &&
      _state.history.isNotEmpty &&
      _visible.contains(_state.history.last);
  bool get canDecide => granted && !busy && current?.displayed == true;
  int get reviewed => kept + trash.length;

  StreamSubscription<void>? _changes;
  Timer? _debounce;

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    _changes?.cancel();
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _run(
    Future<void> Function() work, {
    bool loading = false,
  }) async {
    if (busy || _disposed) return;
    busy = true;
    message = null;
    _notify();
    try {
      await work();
    } catch (_) {
      if (loading) failed = true;
      message = loading
          ? 'Não foi possível abrir a galeria ou os dados locais.'
          : 'Não foi possível concluir a ação. Tente novamente.';
    } finally {
      busy = false;
      _notify();
      if (_refreshPending) {
        _refreshPending = false;
        await refresh();
      }
    }
  }

  Future<void> refresh() {
    if (busy) {
      _refreshPending = true;
      return Future.value();
    }
    return _run(_reload, loading: true);
  }

  Future<void> request() => _run(() async {
    await gallery.permission(request: true);
    await _reload();
  }, loading: true);

  Future<void> expand() => _run(() async {
    await gallery.expand();
    await _reload();
  }, loading: true);

  Future<void> settings() => _run(gallery.settings);

  Future<void> _reload() async {
    final saved = await store.read();
    access = await gallery.permission();
    failed = false;
    revision++;
    if (!granted) {
      _pending.clear();
      _previews.clear();
      _visible.clear();
      await _changes?.cancel();
      _changes = null;
      return;
    }
    if (_disposed) return;
    _changes ??= gallery.changes.listen((_) {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 400), refresh);
    });
    final previous = current?.id;
    total = await gallery.openAlbum();
    final known = {...saved.kept, ...saved.trash};
    final accessible = await gallery.visible({
      ...known,
      ..._skipped,
      ?previous,
    });
    if (await gallery.permission() != access) {
      _refreshPending = true;
      return;
    }
    if (access == Access.full) {
      final missing = known.difference(accessible);
      if (missing.isNotEmpty) {
        saved.forget(missing);
        await store.save(saved);
      }
    }
    _state = saved;
    _visible = accessible;
    _skipped.retainAll(accessible);
    _pending.clear();
    _previews.clear();
    if (previous != null &&
        accessible.contains(previous) &&
        !known.contains(previous)) {
      _pending.add(previous);
    }
    _indices
      ..clear()
      ..addAll(List.generate(total, (i) => i))
      ..shuffle(_random);
    await _fill();
  }

  bool _excluded(String id) =>
      _state.kept.contains(id) ||
      _state.trash.contains(id) ||
      _skipped.contains(id) ||
      _pending.contains(id);

  Future<void> _fill() async {
    // Only four bounded JPEGs are requested. Consecutive undos may queue
    // additional IDs, but never additional image buffers.
    _previews.removeWhere((id, _) => !_pending.take(4).contains(id));
    for (final id in _pending.take(4)) {
      _previews.putIfAbsent(id, () => Preview(id, gallery, edge));
    }
    try {
      while (_pending.length < 4 && _indices.isNotEmpty && !_disposed) {
        final id = await gallery.idAt(_indices.last);
        _indices.removeLast();
        if (id == null || _excluded(id)) continue;
        _pending.add(id);
        _previews[id] = Preview(id, gallery, edge);
        if (_pending.length == 1) _notify();
      }
    } catch (_) {
      failed = true;
      rethrow;
    }
  }

  void displayed(Preview preview) {
    if (preview != current || preview.displayed || _disposed) return;
    preview.displayed = true;
    _notify();
  }

  Future<void> _commit(Decisions next) async {
    await store.save(next);
    _state = next;
    revision++;
  }

  Future<void> decide(
    Preview preview,
    Decision decision, {
    Future<void>? animation,
  }) async {
    if (current != preview || !canDecide) return;
    await _run(() async {
      final next = _state.copy()..record(preview.id, decision);
      await _commit(next);
      _visible.add(preview.id);
      await animation;
      _pending.removeAt(0);
      await _fill();
    });
  }

  Future<void> undo() async {
    if (!canUndo) return;
    await _run(() async {
      final id = _state.history.last;
      await _commit(_state.copy()..forget({id}));
      _pending.insert(0, id);
      await _fill();
    });
  }

  void retry(Preview preview) {
    if (busy || current != preview) return;
    _previews[preview.id] = Preview(preview.id, gallery, edge);
    _notify();
  }

  Future<void> skip(Preview preview) async {
    if (!granted || current != preview) return;
    await _run(() async {
      _skipped.add(_pending.removeAt(0));
      await _fill();
    });
  }

  Future<void> restart({bool skippedOnly = false}) => _run(() async {
    if (!granted) return;
    if (!skippedOnly) {
      await _commit(_state.copy()..forget(_state.kept.intersection(_visible)));
    }
    _skipped.clear();
    await _reload();
  }, loading: true);

  Future<void> restore(Set<String> ids) => _run(() async {
    if (!granted) return;
    final restored = ids.intersection(trash.toSet());
    if (restored.isEmpty) return;
    await _commit(_state.copy()..forget(restored));
    _pending.addAll(restored);
    await _fill();
  });

  Future<void> delete(Set<String> ids) => _run(() async {
    if (!granted) return;
    final requested = ids.intersection(trash.toSet());
    if (requested.isEmpty) return;
    final limit = gallery.maxTrashBatch ?? requested.length;
    final remaining = {...requested};
    while (remaining.isNotEmpty) {
      final batch = remaining.take(limit).toSet();
      final confirmed = batch.intersection(await gallery.moveToTrash(batch));
      if (confirmed.isEmpty) break;
      // The system action already happened. Even if local storage fails,
      // these photos must no longer be candidates for undo.
      _refreshPending = true;
      _visible.removeAll(confirmed);
      await _commit(_state.copy()..forget(confirmed));
      remaining.removeAll(confirmed);
      if (confirmed.length != batch.length || _disposed) break;
    }
    if (remaining.isNotEmpty) {
      message = remaining.length == requested.length
          ? 'Nenhuma remoção confirmada.'
          : 'As fotos sem confirmação continuam na lixeira do app.';
    }
  });

  Future<int?> totalBytes(List<String> ids) async {
    final start = revision;
    var bytes = 0;
    try {
      for (final id in ids) {
        if (_disposed || revision != start) return null;
        final size = await gallery.size(id);
        if (size == null || size <= 0) return null;
        bytes += size;
      }
      return bytes;
    } catch (_) {
      return null;
    }
  }
}
