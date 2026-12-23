import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';

import 'gallery.dart';

const _local = MethodChannel('photo_match/local');

Future<Directory> privateDirectory() async =>
    Directory((await _local.invokeMethod<String>('directory'))!);

class DeviceGallery implements Gallery {
  static const _options = PermissionRequestOption(
    androidPermission: AndroidPermission(
      type: RequestType.image,
      mediaLocation: false,
    ),
  );

  @override
  Future<Access> permission({bool request = false}) async {
    final state = request
        ? await PhotoManager.requestPermissionExtend(requestOption: _options)
        : await PhotoManager.getPermissionState(requestOption: _options);
    switch (state) {
      case PermissionState.authorized:
        return Access.full;
      case PermissionState.limited:
        return Access.limited;
      case PermissionState.restricted:
        return Access.blocked;
      case PermissionState.notDetermined:
        return Access.initial;
      case PermissionState.denied:
        if (Platform.isIOS) return Access.blocked;
        final asked = File('${(await privateDirectory()).path}/requested');
        if (request) await asked.create();
        if (!await asked.exists()) return Access.initial;
        return await _local.invokeMethod<bool>('canAskAgain') == true
            ? Access.denied
            : Access.blocked;
    }
  }

  @override
  Future<void> settings() => PhotoManager.openSetting();

  @override
  Future<void> expand() => PhotoManager.presentLimited(type: RequestType.image);

  @override
  Stream<void> get changes {
    final events = StreamController<void>();
    void notify(MethodCall _) => events.add(null);
    events.onListen = () async {
      PhotoManager.addChangeCallback(notify);
      try {
        await PhotoManager.startChangeNotify();
      } catch (_) {
        // Lifecycle refresh remains available if the observer is unavailable.
      }
    };
    events.onCancel = () async {
      PhotoManager.removeChangeCallback(notify);
      try {
        await PhotoManager.stopChangeNotify();
      } catch (_) {
        // The platform may already have detached.
      }
    };
    return events.stream;
  }

  AssetPathEntity? _album;
  // Only IDs survive a page lookup. Fetching one page at a time avoids
  // thousands of platform calls when most photos have already been seen.
  static const _pageSize = 64;
  final _pages = <int, List<String?>>{};
  final _idleProgress = <PMProgressHandler>[];

  @override
  Future<int> openAlbum() async {
    _pages.clear();
    final albums = await PhotoManager.getAssetPathList(
      onlyAll: true,
      type: RequestType.image,
    );
    _album = albums.firstOrNull;
    return await _album?.assetCountAsync ?? 0;
  }

  @override
  Future<String?> idAt(int index) async {
    final page = index ~/ _pageSize;
    if (!_pages.containsKey(page)) {
      final assets = await _album!.getAssetListPaged(
        page: page,
        size: _pageSize,
      );
      _pages[page] = [
        for (final image in assets)
          image.type == AssetType.image && !image.isTrashed ? image.id : null,
      ];
    }
    final ids = _pages[page]!;
    final offset = index % _pageSize;
    return offset < ids.length ? ids[offset] : null;
  }

  @override
  Future<Set<String>> visible(Set<String> ids) async {
    if (ids.isEmpty) return {};
    final found = await _local.invokeListMethod<String>(
      'visible',
      ids.toList(),
    );
    if (found == null) throw StateError('Falha ao consultar a galeria');
    return found.toSet();
  }

  @override
  Future<Uint8List?> thumbnail(
    String id,
    int edge, {
    void Function(double)? progress,
  }) async {
    final image = await AssetEntity.fromId(id);
    if (image == null || image.type != AssetType.image || image.isTrashed) {
      return null;
    }
    final longest = max(image.width, image.height);
    final ratio = longest > 0 ? min(1.0, edge / longest) : 1.0;
    final size = longest > 0
        ? ThumbnailSize(
            max(1, (image.orientatedWidth * ratio).round()),
            max(1, (image.orientatedHeight * ratio).round()),
          )
        : ThumbnailSize.square(edge);
    if (Platform.isAndroid) {
      return image.thumbnailDataWithSize(size, quality: 88);
    }
    // A handler registers a long-lived channel. Reuse it after its request.
    final handler = progress == null
        ? null
        : (_idleProgress.isEmpty
              ? PMProgressHandler()
              : _idleProgress.removeLast());
    final subscription = handler?.stream.listen(
      (event) => progress!(event.progress),
    );
    final token = PMCancelToken();
    try {
      return await image
          .thumbnailDataWithOption(
            ThumbnailOption.ios(
              size: size,
              quality: 88,
              resizeMode: ResizeMode.exact,
              resizeContentMode: ResizeContentMode.fit,
              deliveryMode: DeliveryMode.highQualityFormat,
            ),
            progressHandler: handler,
            cancelToken: token,
          )
          .timeout(
            const Duration(seconds: 45),
            onTimeout: () async {
              await token.cancelRequest();
              return null;
            },
          );
    } finally {
      await subscription?.cancel();
      if (handler != null) _idleProgress.add(handler);
    }
  }

  @override
  Future<int?> size(String id) async {
    final image = await AssetEntity.fromId(id);
    // Reads resource metadata on iOS, never requests a file or its bytes.
    final bytes = await image?.fileSize;
    return bytes != null && bytes > 0 ? bytes : null;
  }

  @override
  Future<PhotoDetails?> details(String id) async {
    final image = await AssetEntity.fromId(id);
    if (image == null || image.isTrashed || image.type != AssetType.image) {
      return null;
    }
    int? bytes;
    try {
      bytes = await image.fileSize;
    } catch (_) {
      // A missing size should not hide the date or resolution.
    }
    return (
      date: (image.createDateSecond ?? 0) > 0 ? image.createDateTime : null,
      width: image.orientatedWidth,
      height: image.orientatedHeight,
      bytes: bytes,
    );
  }

  @override
  int? get maxTrashBatch => Platform.isAndroid ? 2000 : null;

  @override
  Future<Set<String>> moveToTrash(Set<String> ids) => verifyMove(
    requested: ids,
    permission: permission,
    visible: visible,
    submit: (eligible) async {
      if (Platform.isIOS) {
        return PhotoManager.editor.deleteWithIds(eligible.toList());
      }
      if (!Platform.isAndroid) throw UnsupportedError('Plataforma inválida');
      final images = <AssetEntity>[];
      for (final id in eligible) {
        final asset = await AssetEntity.fromId(id);
        if (asset != null &&
            !asset.isTrashed &&
            asset.type == AssetType.image) {
          images.add(asset);
        }
      }
      if (images.isEmpty) return [];
      return PhotoManager.editor.android.moveToTrash(images);
    },
  );
}
