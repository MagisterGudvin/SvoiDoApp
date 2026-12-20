import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/synchronization/disk_sync.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';

import 'sealed_disk.dart';

class _Folder implements CipherFolder {
  final files = <String, Uint8List>{};
  bool interrupt = false;
  @override
  Future<Set<String>> names() async => files.keys.toSet();
  @override
  Future<Uint8List> read(String name) async => files[name]!;
  @override
  Future<void> create(String name, Uint8List sealed) async {
    if (files.containsKey(name)) throw StateError('immutable');
    files[name] = sealed;
    if (interrupt) throw const SocketException('interrupted');
  }
}

class _V1 implements JournalDisk {
  final files = <String, String>{};
  @override
  Future<List<String>> list() async => files.keys.toList();
  @override
  Future<String> read(String name) async => files[name]!;
  @override
  Future<void> put(String name, String data) async {
    files[name] = data;
  }
}

class _Device implements PacketCipher {
  _Device(this.device, this.process, this.reader);
  final String device;
  final Process process;
  final StreamIterator<String> reader;
  Future<Uint8List> call(String mode, String name, Uint8List data) async {
    process.stdin.writeln('$device $mode $name ${base64Encode(data)}');
    await process.stdin.flush();
    if (!await reader.moveNext() || reader.current == 'invalid') {
      throw const FormatException('authentication');
    }
    return base64Decode(reader.current);
  }

  @override
  Future<Uint8List> open(String name, Uint8List sealed) =>
      call('open', name, sealed);
  @override
  Future<Uint8List> seal(String name, Uint8List data) =>
      call('seal', name, data);
}

void main() {
  test('Interrupted v1 copy resumes, two SQLite devices exchange only sealed packets', () async {
    final jvm = await Process.start('java', [
      '-cp',
      Platform.environment['ENVELOPE_CLASSES']!,
      'app.svoido.experiment.EnvelopeFixture',
    ]);
    final reader = StreamIterator(
      jvm.stdout.transform(utf8.decoder).transform(const LineSplitter()),
    );
    addTearDown(() async {
      await jvm.stdin.close();
      await reader.cancel();
      expect(await jvm.exitCode, 0);
    });
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    addTearDown(
      () => driftRuntimeOptions.dontWarnAboutMultipleDatabases = false,
    );
    final a = WorkspaceDatabase(NativeDatabase.memory()),
        b = WorkspaceDatabase(NativeDatabase.memory());
    addTearDown(a.close);
    addTearDown(b.close);
    await a.createLocalProfile();
    await b.createLocalProfile();
    final v1 = _V1(), store = _Folder();
    SealedDisk device(String id) =>
        SealedDisk(store, _Device(id, jvm, reader), 'one');
    final left = device('a'), right = device('b');
    await LocalTasks(a)
        .createTask('t', const TaskDraft(title: 'Закрытая задача'));
    await DiskSync(a).sync('one', v1, consent: true);
    final original = Map.of(v1.files);
    await expectLater(left.list(), throwsFormatException);
    await left.initialize();
    store.interrupt = true;
    await expectLater(left.copyFrom(v1), throwsA(isA<SocketException>()));
    store.interrupt = false;
    await left.copyFrom(v1);
    expect(v1.files, original);
    await DiskSync(b).sync('one', right, consent: true);
    expect((await b.select(b.tasks).getSingle()).title, 'Закрытая задача');
    await LocalTasks(b).setCompleted('t', true);
    await DiskSync(b).sync('one', right);
    await DiskSync(a).sync('one', left);
    expect((await a.select(a.tasks).getSingle()).completed, isTrue);
    expect(store.files.keys.every((k) => k.startsWith('sv2-')), isTrue);
    for (final value in store.files.values) {
      expect(
        utf8.decode(value, allowMalformed: true),
        isNot(contains('Закрытая задача')),
      );
    }
    await expectLater(device('other').list(), throwsFormatException);
    store.files['sv1-plain.json'] = Uint8List(20);
    await expectLater(left.list(), throwsFormatException);
    store.files.remove('sv1-plain.json');
    final name = store.files.keys.last;
    store.files[name]![30] ^= 1;
    await expectLater(left.list(), throwsFormatException);
    store.files.remove(name);
    await expectLater(right.list(), throwsFormatException);
    expect(v1.files, original);
  });
}
