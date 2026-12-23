import 'dart:async';
import 'dart:typed_data';

import 'package:photo_match/gallery/gallery.dart';
import 'package:photo_match/review/store.dart';

class MemoryStore implements ReviewStore {
  Decisions data = Decisions();
  bool fail = false;
  @override
  Future<Decisions> read() async => data.copy();

  @override
  Future<void> save(Decisions state) async {
    if (fail) throw StateError('Sem espaço');
    data = state.copy();
  }
}

class FakeGallery implements Gallery {
  FakeGallery(int count) : ids = List.generate(count, (i) => 'foto-$i');
  final List<String> ids;
  Access access = Access.full;
  final events = StreamController<void>.broadcast();
  final fetched = <String>[];
  int reads = 0;
  Uint8List? image;
  Completer<Uint8List?>? download;
  Set<String> Function(Set<String>) result = (ids) => ids;
  int? bytes = 1024;
  @override
  int? maxTrashBatch;

  @override
  Stream<void> get changes => events.stream;
  @override
  Future<Access> permission({bool request = false}) async => access;
  @override
  Future<void> expand() async {}
  @override
  Future<void> settings() async {}
  @override
  Future<int> openAlbum() async => ids.length;
  @override
  Future<String?> idAt(int index) async {
    reads++;
    return ids[index];
  }

  @override
  Future<Set<String>> visible(Set<String> requested) async =>
      requested.intersection(ids.toSet());
  @override
  Future<Uint8List?> thumbnail(
    String id,
    int edge, {
    void Function(double)? progress,
  }) async {
    fetched.add(id);
    if (download != null) {
      progress?.call(.35);
      return download!.future;
    }
    return image;
  }

  @override
  Future<int?> size(String id) async => bytes;
  @override
  Future<PhotoDetails?> details(String id) async =>
      (date: DateTime(2024, 7, 15), width: 3024, height: 4032, bytes: bytes);
  @override
  Future<Set<String>> moveToTrash(Set<String> requested) async {
    final removed = result(requested);
    ids.removeWhere(removed.contains);
    return removed;
  }
}
