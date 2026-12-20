import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:svoido/features/synchronization/disk_sync.dart';

/// Implementations must keep the workspace key on the device.
abstract interface class PacketCipher {
  Future<Uint8List> seal(String name, Uint8List plain);
  Future<Uint8List> open(String name, Uint8List sealed);
}

/// This transport must point exclusively to a separate, immutable v2 folder.
/// It has no operation to overwrite or delete the original v1 journal.
abstract interface class CipherFolder {
  Future<Set<String>> names();
  Future<Uint8List> read(String name);
  Future<void> create(String name, Uint8List sealed);
}

final class SealedDisk implements JournalDisk {
  SealedDisk(this._folder, this._cipher, this._account) {
    if (!const bool.fromEnvironment('SVOIDO_EXPERIMENTAL_V2')) {
      throw StateError('Encrypted journal is disabled');
    }
    if (_account.isEmpty) throw ArgumentError('Missing account');
  }
  final CipherFolder _folder;
  final PacketCipher _cipher;
  final String _account;
  final _index = <String, String>{};
  static const _marker = 'sv2-workspace-v2';
  static String _name(String file) =>
      'sv2-${sha256.convert(utf8.encode(file))}.bin';
  static void _require(bool ok) {
    if (!ok) throw const FormatException('Invalid encrypted journal');
  }

  Future<void> _verifyMarker(Set<String> names) async {
    final header = _name(_marker);
    _require(names.contains(header));
    final data = await _cipher.open(header, await _folder.read(header));
    _require(utf8.decode(data) == '$_marker\n$_account');
    _require(names.every(RegExp(r'^sv2-[0-9a-f]{64}\.bin$').hasMatch));
  }

  /// Explicit initialization only. Never called by list, put, or recovery.
  Future<void> initialize() async {
    _require((await _folder.names()).isEmpty);
    final header = _name(_marker);
    await _folder.create(
      header,
      await _cipher.seal(header, utf8.encode('$_marker\n$_account')),
    );
    await _verifyMarker(await _folder.names());
  }

  Future<({String file, String body})> _read(String name) async {
    final sealed = await _folder.read(name);
    _require(sealed.length <= 2097152 + 256 + 32);
    final plain = await _cipher.open(name, sealed);
    final split = plain.indexOf(10);
    _require(split > 0 && split < 256);
    final file = ascii.decode(plain.sublist(0, split));
    _require(name == _name(file));
    final body = utf8.decode(plain.sublist(split + 1));
    DiskSync.validatePacket(file, body, _account);
    return (file: file, body: body);
  }

  @override
  Future<List<String>> list() async {
    final names = await _folder.names();
    await _verifyMarker(names);
    final next = <String, String>{};
    _require(names.length <= 50001);
    for (final name in names) {
      if (name == _name(_marker)) continue;
      final packet = await _read(name);
      next[packet.file] = name;
    }
    _require(next.keys.toSet().containsAll(_index.keys));
    _index
      ..clear()
      ..addAll(next);
    return next.keys.toList();
  }

  @override
  Future<String> read(String file) async {
    final name = _index[file];
    if (name == null) throw const FormatException('Missing packet');
    final packet = await _read(name);
    _require(packet.file == file);
    return packet.body;
  }

  @override
  Future<void> put(String file, String data) async {
    DiskSync.validatePacket(file, data, _account);
    final names = await _folder.names();
    await _verifyMarker(names);
    _require(names.containsAll(_index.values));
    final name = _name(file);
    if (!names.contains(name)) {
      final sealed = await _cipher.seal(name, utf8.encode('$file\n$data'));
      await _folder.create(name, sealed);
    }
    final packet = await _read(name);
    _require(packet.file == file && packet.body == data);
    _index[file] = name;
  }

  /// Re-running after interruption reuses verified packets. The caller must
  /// separately validate recovery on a second device before switching modes.
  Future<void> copyFrom(JournalDisk legacy) async {
    final expected = (await legacy.list())
        .where((e) => e.startsWith('sv1-'))
        .toSet();
    final previous = (await list()).toSet();
    _require(expected.containsAll(previous));
    for (final file in expected) {
      await put(file, await legacy.read(file));
    }
    final actual = (await list()).toSet();
    final current = (await legacy.list())
        .where((e) => e.startsWith('sv1-'))
        .toSet();
    _require(
      actual.containsAll(expected) &&
          expected.containsAll(actual) &&
          current.containsAll(expected) &&
          expected.containsAll(current),
    );
  }
}
