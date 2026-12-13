import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

const imageChannel = MethodChannel('app.svoido.android/wallpaper');
final photosProvider = Provider(
  (_) => PhotoStore(getApplicationSupportDirectory),
);
final photoProvider = FutureProvider.autoDispose.family<Uint8List?, String>(
  (ref, id) => ref.watch(photosProvider).load(id),
);

class PhotoStore {
  PhotoStore(this.root);
  final Future<Directory> Function() root;
  static String digest(Uint8List bytes) => sha256.convert(bytes).toString();

  Future<File> _file(String id) async {
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(id)) {
      throw const FormatException('photo id');
    }
    return File('${(await root()).path}/wallpapers/$id.jpg');
  }

  Future<Uint8List?> load(String id) async {
    try {
      final file = await _file(id);
      if (await file.length() > 24 * 1024 * 1024) return null;
      final bytes = await file.readAsBytes();
      return digest(bytes) == id ? bytes : null;
    } on FileSystemException {
      return null;
    }
  }

  Future<void> put(String id, Uint8List bytes) async {
    if (digest(bytes) != id) throw const FormatException('checksum');
    final file = await _file(id);
    await file.parent.create(recursive: true);
    final pending = File('${file.path}.tmp');
    await pending.writeAsBytes(bytes, flush: true);
    await pending.rename(file.path);
  }

  Future<void> remove(String id) async {
    final file = await _file(id);
    if (await file.exists()) await file.delete();
  }
}
