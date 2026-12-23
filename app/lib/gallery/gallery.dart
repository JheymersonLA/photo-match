import 'dart:typed_data';

enum Access {
  initial,
  denied,
  blocked,
  limited,
  full;

  bool get granted => this == limited || this == full;
}

typedef PhotoDetails = ({DateTime? date, int width, int height, int? bytes});

abstract interface class Gallery {
  Future<Access> permission({bool request = false});
  Future<void> settings();
  Future<void> expand();
  Stream<void> get changes;

  Future<int> openAlbum();
  Future<String?> idAt(int index);
  Future<Set<String>> visible(Set<String> ids);
  Future<Uint8List?> thumbnail(
    String id,
    int edge, {
    void Function(double)? progress,
  });
  Future<int?> size(String id);
  Future<PhotoDetails?> details(String id);
  int? get maxTrashBatch;
  Future<Set<String>> moveToTrash(Set<String> ids);
}

/// Both native implementations may echo the requested IDs on batch success.
/// Confirm that each was visible before and is now absent, with unchanged access.
Future<Set<String>> verifyMove({
  required Set<String> requested,
  required Future<Access> Function() permission,
  required Future<Set<String>> Function(Set<String>) visible,
  required Future<List<String>> Function(Set<String>) submit,
}) async {
  final before = await permission();
  if (!before.granted) return {};
  final eligible = requested.intersection(await visible(requested));
  if (eligible.isEmpty) return {};
  final reported = (await submit(eligible)).toSet().intersection(eligible);
  if (reported.isEmpty || await permission() != before) return {};
  final remaining = await visible(reported);
  if (await permission() != before) return {};
  return reported.difference(remaining);
}
