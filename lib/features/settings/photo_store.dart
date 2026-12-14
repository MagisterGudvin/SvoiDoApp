import 'dart:io';
import 'dart:isolate';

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

  // Small thumbnails cost less to hash than to transfer to another isolate.
  static Future<String> checksum(Uint8List bytes) async =>
      bytes.length < 128 * 1024
      ? digest(bytes)
      : Isolate.run(() => digest(bytes));

  static Future<Uint8List?> _readChecked(File file, String id) async {
    final bytes = await file.readAsBytes();
    return digest(bytes) == id ? bytes : null;
  }

  Future<File> _file(String id) async {
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(id)) {
      throw const FormatException('photo id');
    }
    return File('${(await root()).path}/wallpapers/$id.jpg');
  }

  Future<Uint8List?> load(String id) async {
    try {
      final file = await _file(id);
      final size = await file.length();
      if (size > 24 * 1024 * 1024) return null;
      if (size < 128 * 1024) return await _readChecked(file, id);
      // Read in the worker so only the verified result crosses isolates.
      return await Isolate.run(() => _readChecked(file, id));
    } on FileSystemException {
      return null;
    }
  }

  Future<void> put(String id, Uint8List bytes) async {
    if (await checksum(bytes) != id) throw const FormatException('checksum');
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
