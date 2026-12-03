/// Total order for independently issued versions of the same field.
typedef Version = ({int clock, String device, int seq});
typedef OperationId = ({String device, int seq});

int _compare(Version a, Version b) {
  final clocks = a.clock.compareTo(b.clock);
  if (clocks != 0) return clocks;
  final devices = a.device.compareTo(b.device);
  return devices != 0 ? devices : a.seq.compareTo(b.seq);
}

/// Folds validated patches for one entity. A snapshot must retain the versions
/// and both lifecycle sets, including restores received before their deletes.
class EntityState {
  final _fields = <String, ({Version version, Object? value})>{};
  final _deleted = <OperationId>{};
  final _restored = <OperationId>{};

  bool get isDeleted => _deleted.any((id) => !_restored.contains(id));

  Object? operator [](String field) => _fields[field]?.value;

  void patch(Version version, Map<String, Object?> changes) {
    for (final entry in changes.entries) {
      final previous = _fields[entry.key];
      if (previous == null || _compare(version, previous.version) > 0) {
        _fields[entry.key] = (version: version, value: entry.value);
      }
    }
  }

  void delete(OperationId id) => _deleted.add(id);
  void restore(Iterable<OperationId> observedDeletes) =>
      _restored.addAll(observedDeletes);
}
