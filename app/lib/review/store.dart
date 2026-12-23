import 'dart:convert';
import 'dart:io';

enum Decision { keep, trash }

class Decisions {
  Decisions({Set<String>? kept, Set<String>? trash, List<String>? history})
    : kept = kept ?? {},
      trash = trash ?? {},
      history = history ?? [];

  final Set<String> kept;
  final Set<String> trash;
  // A photo can only have one active decision. Its ID identifies the action.
  final List<String> history;
  static const limit = 50;

  Decisions copy() =>
      Decisions(kept: {...kept}, trash: {...trash}, history: [...history]);

  void record(String id, Decision decision) {
    (decision == Decision.keep ? kept : trash).add(id);
    history.add(id);
    if (history.length > limit) history.removeAt(0);
  }

  void forget(Set<String> ids) {
    kept.removeAll(ids);
    trash.removeAll(ids);
    history.removeWhere(ids.contains);
  }

  Map<String, dynamic> toJson() => {
    'kept': kept.toList(),
    'trash': trash.toList(),
    'history': history,
  };

  factory Decisions.fromJson(Map<String, dynamic> json) => Decisions(
    kept: Set<String>.from(json['kept']),
    trash: Set<String>.from(json['trash']),
    history: List<String>.from(json['history']),
  );
}

abstract interface class ReviewStore {
  Future<Decisions> read();
  Future<void> save(Decisions state);
}

class FileStore implements ReviewStore {
  FileStore(this.directory);
  final Future<Directory> Function() directory;

  Future<File> get _file async =>
      File('${(await directory()).path}/review.json');

  @override
  Future<Decisions> read() async {
    final file = await _file;
    if (!await file.exists()) return Decisions();
    return Decisions.fromJson(jsonDecode(await file.readAsString()));
  }

  @override
  Future<void> save(Decisions state) async {
    final file = await _file;
    // Flush before the atomic replacement, in the same private directory.
    final next = File('${file.path}.tmp');
    await next.writeAsString(jsonEncode(state), flush: true);
    await next.rename(file.path);
  }
}
