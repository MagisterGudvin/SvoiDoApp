// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class LocalIdentity extends Table
    with TableInfo<LocalIdentity, LocalIdentityData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalIdentity(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _slotMeta = const VerificationMeta('slot');
  late final GeneratedColumn<int> slot = GeneratedColumn<int>(
    'slot',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY CHECK (slot = 1)',
  );
  static const VerificationMeta _profileIdMeta = const VerificationMeta(
    'profileId',
  );
  late final GeneratedColumn<String> profileId = GeneratedColumn<String>(
    'profile_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'\'',
    defaultValue: const CustomExpression('\'\''),
  );
  static const VerificationMeta _themeMeta = const VerificationMeta('theme');
  late final GeneratedColumn<String> theme = GeneratedColumn<String>(
    'theme',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'system\'',
    defaultValue: const CustomExpression('\'system\''),
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'system\'',
    defaultValue: const CustomExpression('\'system\''),
  );
  static const VerificationMeta _nextSeqMeta = const VerificationMeta(
    'nextSeq',
  );
  late final GeneratedColumn<int> nextSeq = GeneratedColumn<int>(
    'next_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1 CHECK (next_seq > 0)',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _logicalClockMeta = const VerificationMeta(
    'logicalClock',
  );
  late final GeneratedColumn<int> logicalClock = GeneratedColumn<int>(
    'logical_clock',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (logical_clock >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    slot,
    profileId,
    deviceId,
    displayName,
    theme,
    language,
    nextSeq,
    logicalClock,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_identity';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalIdentityData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('slot')) {
      context.handle(
        _slotMeta,
        slot.isAcceptableOrUnknown(data['slot']!, _slotMeta),
      );
    }
    if (data.containsKey('profile_id')) {
      context.handle(
        _profileIdMeta,
        profileId.isAcceptableOrUnknown(data['profile_id']!, _profileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_profileIdMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    }
    if (data.containsKey('theme')) {
      context.handle(
        _themeMeta,
        theme.isAcceptableOrUnknown(data['theme']!, _themeMeta),
      );
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    }
    if (data.containsKey('next_seq')) {
      context.handle(
        _nextSeqMeta,
        nextSeq.isAcceptableOrUnknown(data['next_seq']!, _nextSeqMeta),
      );
    }
    if (data.containsKey('logical_clock')) {
      context.handle(
        _logicalClockMeta,
        logicalClock.isAcceptableOrUnknown(
          data['logical_clock']!,
          _logicalClockMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {slot};
  @override
  LocalIdentityData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalIdentityData(
      slot: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}slot'],
      )!,
      profileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}profile_id'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      theme: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}theme'],
      )!,
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      )!,
      nextSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_seq'],
      )!,
      logicalClock: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}logical_clock'],
      )!,
    );
  }

  @override
  LocalIdentity createAlias(String alias) {
    return LocalIdentity(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class LocalIdentityData extends DataClass
    implements Insertable<LocalIdentityData> {
  final int slot;
  final String profileId;
  final String deviceId;
  final String displayName;
  final String theme;
  final String language;
  final int nextSeq;
  final int logicalClock;
  const LocalIdentityData({
    required this.slot,
    required this.profileId,
    required this.deviceId,
    required this.displayName,
    required this.theme,
    required this.language,
    required this.nextSeq,
    required this.logicalClock,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['slot'] = Variable<int>(slot);
    map['profile_id'] = Variable<String>(profileId);
    map['device_id'] = Variable<String>(deviceId);
    map['display_name'] = Variable<String>(displayName);
    map['theme'] = Variable<String>(theme);
    map['language'] = Variable<String>(language);
    map['next_seq'] = Variable<int>(nextSeq);
    map['logical_clock'] = Variable<int>(logicalClock);
    return map;
  }

  LocalIdentityCompanion toCompanion(bool nullToAbsent) {
    return LocalIdentityCompanion(
      slot: Value(slot),
      profileId: Value(profileId),
      deviceId: Value(deviceId),
      displayName: Value(displayName),
      theme: Value(theme),
      language: Value(language),
      nextSeq: Value(nextSeq),
      logicalClock: Value(logicalClock),
    );
  }

  factory LocalIdentityData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalIdentityData(
      slot: serializer.fromJson<int>(json['slot']),
      profileId: serializer.fromJson<String>(json['profile_id']),
      deviceId: serializer.fromJson<String>(json['device_id']),
      displayName: serializer.fromJson<String>(json['display_name']),
      theme: serializer.fromJson<String>(json['theme']),
      language: serializer.fromJson<String>(json['language']),
      nextSeq: serializer.fromJson<int>(json['next_seq']),
      logicalClock: serializer.fromJson<int>(json['logical_clock']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'slot': serializer.toJson<int>(slot),
      'profile_id': serializer.toJson<String>(profileId),
      'device_id': serializer.toJson<String>(deviceId),
      'display_name': serializer.toJson<String>(displayName),
      'theme': serializer.toJson<String>(theme),
      'language': serializer.toJson<String>(language),
      'next_seq': serializer.toJson<int>(nextSeq),
      'logical_clock': serializer.toJson<int>(logicalClock),
    };
  }

  LocalIdentityData copyWith({
    int? slot,
    String? profileId,
    String? deviceId,
    String? displayName,
    String? theme,
    String? language,
    int? nextSeq,
    int? logicalClock,
  }) => LocalIdentityData(
    slot: slot ?? this.slot,
    profileId: profileId ?? this.profileId,
    deviceId: deviceId ?? this.deviceId,
    displayName: displayName ?? this.displayName,
    theme: theme ?? this.theme,
    language: language ?? this.language,
    nextSeq: nextSeq ?? this.nextSeq,
    logicalClock: logicalClock ?? this.logicalClock,
  );
  LocalIdentityData copyWithCompanion(LocalIdentityCompanion data) {
    return LocalIdentityData(
      slot: data.slot.present ? data.slot.value : this.slot,
      profileId: data.profileId.present ? data.profileId.value : this.profileId,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      theme: data.theme.present ? data.theme.value : this.theme,
      language: data.language.present ? data.language.value : this.language,
      nextSeq: data.nextSeq.present ? data.nextSeq.value : this.nextSeq,
      logicalClock: data.logicalClock.present
          ? data.logicalClock.value
          : this.logicalClock,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalIdentityData(')
          ..write('slot: $slot, ')
          ..write('profileId: $profileId, ')
          ..write('deviceId: $deviceId, ')
          ..write('displayName: $displayName, ')
          ..write('theme: $theme, ')
          ..write('language: $language, ')
          ..write('nextSeq: $nextSeq, ')
          ..write('logicalClock: $logicalClock')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    slot,
    profileId,
    deviceId,
    displayName,
    theme,
    language,
    nextSeq,
    logicalClock,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalIdentityData &&
          other.slot == this.slot &&
          other.profileId == this.profileId &&
          other.deviceId == this.deviceId &&
          other.displayName == this.displayName &&
          other.theme == this.theme &&
          other.language == this.language &&
          other.nextSeq == this.nextSeq &&
          other.logicalClock == this.logicalClock);
}

class LocalIdentityCompanion extends UpdateCompanion<LocalIdentityData> {
  final Value<int> slot;
  final Value<String> profileId;
  final Value<String> deviceId;
  final Value<String> displayName;
  final Value<String> theme;
  final Value<String> language;
  final Value<int> nextSeq;
  final Value<int> logicalClock;
  const LocalIdentityCompanion({
    this.slot = const Value.absent(),
    this.profileId = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.displayName = const Value.absent(),
    this.theme = const Value.absent(),
    this.language = const Value.absent(),
    this.nextSeq = const Value.absent(),
    this.logicalClock = const Value.absent(),
  });
  LocalIdentityCompanion.insert({
    this.slot = const Value.absent(),
    required String profileId,
    required String deviceId,
    this.displayName = const Value.absent(),
    this.theme = const Value.absent(),
    this.language = const Value.absent(),
    this.nextSeq = const Value.absent(),
    this.logicalClock = const Value.absent(),
  }) : profileId = Value(profileId),
       deviceId = Value(deviceId);
  static Insertable<LocalIdentityData> custom({
    Expression<int>? slot,
    Expression<String>? profileId,
    Expression<String>? deviceId,
    Expression<String>? displayName,
    Expression<String>? theme,
    Expression<String>? language,
    Expression<int>? nextSeq,
    Expression<int>? logicalClock,
  }) {
    return RawValuesInsertable({
      if (slot != null) 'slot': slot,
      if (profileId != null) 'profile_id': profileId,
      if (deviceId != null) 'device_id': deviceId,
      if (displayName != null) 'display_name': displayName,
      if (theme != null) 'theme': theme,
      if (language != null) 'language': language,
      if (nextSeq != null) 'next_seq': nextSeq,
      if (logicalClock != null) 'logical_clock': logicalClock,
    });
  }

  LocalIdentityCompanion copyWith({
    Value<int>? slot,
    Value<String>? profileId,
    Value<String>? deviceId,
    Value<String>? displayName,
    Value<String>? theme,
    Value<String>? language,
    Value<int>? nextSeq,
    Value<int>? logicalClock,
  }) {
    return LocalIdentityCompanion(
      slot: slot ?? this.slot,
      profileId: profileId ?? this.profileId,
      deviceId: deviceId ?? this.deviceId,
      displayName: displayName ?? this.displayName,
      theme: theme ?? this.theme,
      language: language ?? this.language,
      nextSeq: nextSeq ?? this.nextSeq,
      logicalClock: logicalClock ?? this.logicalClock,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (slot.present) {
      map['slot'] = Variable<int>(slot.value);
    }
    if (profileId.present) {
      map['profile_id'] = Variable<String>(profileId.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (theme.present) {
      map['theme'] = Variable<String>(theme.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (nextSeq.present) {
      map['next_seq'] = Variable<int>(nextSeq.value);
    }
    if (logicalClock.present) {
      map['logical_clock'] = Variable<int>(logicalClock.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalIdentityCompanion(')
          ..write('slot: $slot, ')
          ..write('profileId: $profileId, ')
          ..write('deviceId: $deviceId, ')
          ..write('displayName: $displayName, ')
          ..write('theme: $theme, ')
          ..write('language: $language, ')
          ..write('nextSeq: $nextSeq, ')
          ..write('logicalClock: $logicalClock')
          ..write(')'))
        .toString();
  }
}

class ListGroups extends Table with TableInfo<ListGroups, ListGroup> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ListGroups(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 160)',
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, position, deleted];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'list_groups';
  @override
  VerificationContext validateIntegrity(
    Insertable<ListGroup> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ListGroup map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ListGroup(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
    );
  }

  @override
  ListGroups createAlias(String alias) {
    return ListGroups(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class ListGroup extends DataClass implements Insertable<ListGroup> {
  final String id;
  final String name;
  final int position;
  final bool deleted;
  const ListGroup({
    required this.id,
    required this.name,
    required this.position,
    required this.deleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['position'] = Variable<int>(position);
    map['deleted'] = Variable<bool>(deleted);
    return map;
  }

  ListGroupsCompanion toCompanion(bool nullToAbsent) {
    return ListGroupsCompanion(
      id: Value(id),
      name: Value(name),
      position: Value(position),
      deleted: Value(deleted),
    );
  }

  factory ListGroup.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ListGroup(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      position: serializer.fromJson<int>(json['position']),
      deleted: serializer.fromJson<bool>(json['deleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'position': serializer.toJson<int>(position),
      'deleted': serializer.toJson<bool>(deleted),
    };
  }

  ListGroup copyWith({
    String? id,
    String? name,
    int? position,
    bool? deleted,
  }) => ListGroup(
    id: id ?? this.id,
    name: name ?? this.name,
    position: position ?? this.position,
    deleted: deleted ?? this.deleted,
  );
  ListGroup copyWithCompanion(ListGroupsCompanion data) {
    return ListGroup(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      position: data.position.present ? data.position.value : this.position,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ListGroup(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('position: $position, ')
          ..write('deleted: $deleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, position, deleted);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ListGroup &&
          other.id == this.id &&
          other.name == this.name &&
          other.position == this.position &&
          other.deleted == this.deleted);
}

class ListGroupsCompanion extends UpdateCompanion<ListGroup> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> position;
  final Value<bool> deleted;
  final Value<int> rowid;
  const ListGroupsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.position = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ListGroupsCompanion.insert({
    required String id,
    required String name,
    this.position = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<ListGroup> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? position,
    Expression<bool>? deleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (position != null) 'position': position,
      if (deleted != null) 'deleted': deleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ListGroupsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<int>? position,
    Value<bool>? deleted,
    Value<int>? rowid,
  }) {
    return ListGroupsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      position: position ?? this.position,
      deleted: deleted ?? this.deleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ListGroupsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('position: $position, ')
          ..write('deleted: $deleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class TaskLists extends Table with TableInfo<TaskLists, TaskList> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  TaskLists(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 160)',
  );
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'group_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'REFERENCES list_groups(id)',
  );
  static const VerificationMeta _symbolMeta = const VerificationMeta('symbol');
  late final GeneratedColumn<String> symbol = GeneratedColumn<String>(
    'symbol',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'\'',
    defaultValue: const CustomExpression('\'\''),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    groupId,
    symbol,
    position,
    deleted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'task_lists';
  @override
  VerificationContext validateIntegrity(
    Insertable<TaskList> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    }
    if (data.containsKey('symbol')) {
      context.handle(
        _symbolMeta,
        symbol.isAcceptableOrUnknown(data['symbol']!, _symbolMeta),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TaskList map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TaskList(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_id'],
      ),
      symbol: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}symbol'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
    );
  }

  @override
  TaskLists createAlias(String alias) {
    return TaskLists(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class TaskList extends DataClass implements Insertable<TaskList> {
  final String id;
  final String name;
  final String? groupId;
  final String symbol;
  final int position;
  final bool deleted;
  const TaskList({
    required this.id,
    required this.name,
    this.groupId,
    required this.symbol,
    required this.position,
    required this.deleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || groupId != null) {
      map['group_id'] = Variable<String>(groupId);
    }
    map['symbol'] = Variable<String>(symbol);
    map['position'] = Variable<int>(position);
    map['deleted'] = Variable<bool>(deleted);
    return map;
  }

  TaskListsCompanion toCompanion(bool nullToAbsent) {
    return TaskListsCompanion(
      id: Value(id),
      name: Value(name),
      groupId: groupId == null && nullToAbsent
          ? const Value.absent()
          : Value(groupId),
      symbol: Value(symbol),
      position: Value(position),
      deleted: Value(deleted),
    );
  }

  factory TaskList.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TaskList(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      groupId: serializer.fromJson<String?>(json['group_id']),
      symbol: serializer.fromJson<String>(json['symbol']),
      position: serializer.fromJson<int>(json['position']),
      deleted: serializer.fromJson<bool>(json['deleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'group_id': serializer.toJson<String?>(groupId),
      'symbol': serializer.toJson<String>(symbol),
      'position': serializer.toJson<int>(position),
      'deleted': serializer.toJson<bool>(deleted),
    };
  }

  TaskList copyWith({
    String? id,
    String? name,
    Value<String?> groupId = const Value.absent(),
    String? symbol,
    int? position,
    bool? deleted,
  }) => TaskList(
    id: id ?? this.id,
    name: name ?? this.name,
    groupId: groupId.present ? groupId.value : this.groupId,
    symbol: symbol ?? this.symbol,
    position: position ?? this.position,
    deleted: deleted ?? this.deleted,
  );
  TaskList copyWithCompanion(TaskListsCompanion data) {
    return TaskList(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      symbol: data.symbol.present ? data.symbol.value : this.symbol,
      position: data.position.present ? data.position.value : this.position,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TaskList(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('groupId: $groupId, ')
          ..write('symbol: $symbol, ')
          ..write('position: $position, ')
          ..write('deleted: $deleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, groupId, symbol, position, deleted);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TaskList &&
          other.id == this.id &&
          other.name == this.name &&
          other.groupId == this.groupId &&
          other.symbol == this.symbol &&
          other.position == this.position &&
          other.deleted == this.deleted);
}

class TaskListsCompanion extends UpdateCompanion<TaskList> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> groupId;
  final Value<String> symbol;
  final Value<int> position;
  final Value<bool> deleted;
  final Value<int> rowid;
  const TaskListsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.groupId = const Value.absent(),
    this.symbol = const Value.absent(),
    this.position = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TaskListsCompanion.insert({
    required String id,
    required String name,
    this.groupId = const Value.absent(),
    this.symbol = const Value.absent(),
    this.position = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<TaskList> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? groupId,
    Expression<String>? symbol,
    Expression<int>? position,
    Expression<bool>? deleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (groupId != null) 'group_id': groupId,
      if (symbol != null) 'symbol': symbol,
      if (position != null) 'position': position,
      if (deleted != null) 'deleted': deleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TaskListsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? groupId,
    Value<String>? symbol,
    Value<int>? position,
    Value<bool>? deleted,
    Value<int>? rowid,
  }) {
    return TaskListsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      groupId: groupId ?? this.groupId,
      symbol: symbol ?? this.symbol,
      position: position ?? this.position,
      deleted: deleted ?? this.deleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (symbol.present) {
      map['symbol'] = Variable<String>(symbol.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TaskListsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('groupId: $groupId, ')
          ..write('symbol: $symbol, ')
          ..write('position: $position, ')
          ..write('deleted: $deleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class AppearanceSettings extends Table
    with TableInfo<AppearanceSettings, AppearanceSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  AppearanceSettings(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _listIdMeta = const VerificationMeta('listId');
  late final GeneratedColumn<String> listId = GeneratedColumn<String>(
    'list_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'REFERENCES task_lists(id)ON DELETE CASCADE',
  );
  static const VerificationMeta _visualMeta = const VerificationMeta('visual');
  late final GeneratedColumn<String> visual = GeneratedColumn<String>(
    'visual',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _accentMeta = const VerificationMeta('accent');
  late final GeneratedColumn<int> accent = GeneratedColumn<int>(
    'accent',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (accent BETWEEN 0 AND 5)',
  );
  static const VerificationMeta _patternMeta = const VerificationMeta(
    'pattern',
  );
  late final GeneratedColumn<int> pattern = GeneratedColumn<int>(
    'pattern',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (pattern BETWEEN 0 AND 5)',
  );
  static const VerificationMeta _opacityMeta = const VerificationMeta(
    'opacity',
  );
  late final GeneratedColumn<int> opacity = GeneratedColumn<int>(
    'opacity',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (opacity BETWEEN 55 AND 100)',
  );
  @override
  List<GeneratedColumn> get $columns => [
    scope,
    listId,
    visual,
    accent,
    pattern,
    opacity,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'appearance_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppearanceSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('list_id')) {
      context.handle(
        _listIdMeta,
        listId.isAcceptableOrUnknown(data['list_id']!, _listIdMeta),
      );
    }
    if (data.containsKey('visual')) {
      context.handle(
        _visualMeta,
        visual.isAcceptableOrUnknown(data['visual']!, _visualMeta),
      );
    }
    if (data.containsKey('accent')) {
      context.handle(
        _accentMeta,
        accent.isAcceptableOrUnknown(data['accent']!, _accentMeta),
      );
    } else if (isInserting) {
      context.missing(_accentMeta);
    }
    if (data.containsKey('pattern')) {
      context.handle(
        _patternMeta,
        pattern.isAcceptableOrUnknown(data['pattern']!, _patternMeta),
      );
    } else if (isInserting) {
      context.missing(_patternMeta);
    }
    if (data.containsKey('opacity')) {
      context.handle(
        _opacityMeta,
        opacity.isAcceptableOrUnknown(data['opacity']!, _opacityMeta),
      );
    } else if (isInserting) {
      context.missing(_opacityMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scope};
  @override
  AppearanceSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppearanceSetting(
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      listId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}list_id'],
      ),
      visual: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}visual'],
      ),
      accent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}accent'],
      )!,
      pattern: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pattern'],
      )!,
      opacity: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opacity'],
      )!,
    );
  }

  @override
  AppearanceSettings createAlias(String alias) {
    return AppearanceSettings(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'CHECK(((scope = \'app\' OR scope IN (\'view/day\', \'view/all\', \'view/inbox\', \'view/important\', \'view/planned\', \'view/done\', \'view/search\', \'view/trash\'))AND list_id IS NULL)OR(list_id IS NOT NULL AND scope = \'list/\' || list_id))',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class AppearanceSetting extends DataClass
    implements Insertable<AppearanceSetting> {
  final String scope;
  final String? listId;
  final String? visual;
  final int accent;
  final int pattern;
  final int opacity;
  const AppearanceSetting({
    required this.scope,
    this.listId,
    this.visual,
    required this.accent,
    required this.pattern,
    required this.opacity,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['scope'] = Variable<String>(scope);
    if (!nullToAbsent || listId != null) {
      map['list_id'] = Variable<String>(listId);
    }
    if (!nullToAbsent || visual != null) {
      map['visual'] = Variable<String>(visual);
    }
    map['accent'] = Variable<int>(accent);
    map['pattern'] = Variable<int>(pattern);
    map['opacity'] = Variable<int>(opacity);
    return map;
  }

  AppearanceSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppearanceSettingsCompanion(
      scope: Value(scope),
      listId: listId == null && nullToAbsent
          ? const Value.absent()
          : Value(listId),
      visual: visual == null && nullToAbsent
          ? const Value.absent()
          : Value(visual),
      accent: Value(accent),
      pattern: Value(pattern),
      opacity: Value(opacity),
    );
  }

  factory AppearanceSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppearanceSetting(
      scope: serializer.fromJson<String>(json['scope']),
      listId: serializer.fromJson<String?>(json['list_id']),
      visual: serializer.fromJson<String?>(json['visual']),
      accent: serializer.fromJson<int>(json['accent']),
      pattern: serializer.fromJson<int>(json['pattern']),
      opacity: serializer.fromJson<int>(json['opacity']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'scope': serializer.toJson<String>(scope),
      'list_id': serializer.toJson<String?>(listId),
      'visual': serializer.toJson<String?>(visual),
      'accent': serializer.toJson<int>(accent),
      'pattern': serializer.toJson<int>(pattern),
      'opacity': serializer.toJson<int>(opacity),
    };
  }

  AppearanceSetting copyWith({
    String? scope,
    Value<String?> listId = const Value.absent(),
    Value<String?> visual = const Value.absent(),
    int? accent,
    int? pattern,
    int? opacity,
  }) => AppearanceSetting(
    scope: scope ?? this.scope,
    listId: listId.present ? listId.value : this.listId,
    visual: visual.present ? visual.value : this.visual,
    accent: accent ?? this.accent,
    pattern: pattern ?? this.pattern,
    opacity: opacity ?? this.opacity,
  );
  AppearanceSetting copyWithCompanion(AppearanceSettingsCompanion data) {
    return AppearanceSetting(
      scope: data.scope.present ? data.scope.value : this.scope,
      listId: data.listId.present ? data.listId.value : this.listId,
      visual: data.visual.present ? data.visual.value : this.visual,
      accent: data.accent.present ? data.accent.value : this.accent,
      pattern: data.pattern.present ? data.pattern.value : this.pattern,
      opacity: data.opacity.present ? data.opacity.value : this.opacity,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppearanceSetting(')
          ..write('scope: $scope, ')
          ..write('listId: $listId, ')
          ..write('visual: $visual, ')
          ..write('accent: $accent, ')
          ..write('pattern: $pattern, ')
          ..write('opacity: $opacity')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(scope, listId, visual, accent, pattern, opacity);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppearanceSetting &&
          other.scope == this.scope &&
          other.listId == this.listId &&
          other.visual == this.visual &&
          other.accent == this.accent &&
          other.pattern == this.pattern &&
          other.opacity == this.opacity);
}

class AppearanceSettingsCompanion extends UpdateCompanion<AppearanceSetting> {
  final Value<String> scope;
  final Value<String?> listId;
  final Value<String?> visual;
  final Value<int> accent;
  final Value<int> pattern;
  final Value<int> opacity;
  final Value<int> rowid;
  const AppearanceSettingsCompanion({
    this.scope = const Value.absent(),
    this.listId = const Value.absent(),
    this.visual = const Value.absent(),
    this.accent = const Value.absent(),
    this.pattern = const Value.absent(),
    this.opacity = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppearanceSettingsCompanion.insert({
    required String scope,
    this.listId = const Value.absent(),
    this.visual = const Value.absent(),
    required int accent,
    required int pattern,
    required int opacity,
    this.rowid = const Value.absent(),
  }) : scope = Value(scope),
       accent = Value(accent),
       pattern = Value(pattern),
       opacity = Value(opacity);
  static Insertable<AppearanceSetting> custom({
    Expression<String>? scope,
    Expression<String>? listId,
    Expression<String>? visual,
    Expression<int>? accent,
    Expression<int>? pattern,
    Expression<int>? opacity,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scope != null) 'scope': scope,
      if (listId != null) 'list_id': listId,
      if (visual != null) 'visual': visual,
      if (accent != null) 'accent': accent,
      if (pattern != null) 'pattern': pattern,
      if (opacity != null) 'opacity': opacity,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppearanceSettingsCompanion copyWith({
    Value<String>? scope,
    Value<String?>? listId,
    Value<String?>? visual,
    Value<int>? accent,
    Value<int>? pattern,
    Value<int>? opacity,
    Value<int>? rowid,
  }) {
    return AppearanceSettingsCompanion(
      scope: scope ?? this.scope,
      listId: listId ?? this.listId,
      visual: visual ?? this.visual,
      accent: accent ?? this.accent,
      pattern: pattern ?? this.pattern,
      opacity: opacity ?? this.opacity,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (listId.present) {
      map['list_id'] = Variable<String>(listId.value);
    }
    if (visual.present) {
      map['visual'] = Variable<String>(visual.value);
    }
    if (accent.present) {
      map['accent'] = Variable<int>(accent.value);
    }
    if (pattern.present) {
      map['pattern'] = Variable<int>(pattern.value);
    }
    if (opacity.present) {
      map['opacity'] = Variable<int>(opacity.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppearanceSettingsCompanion(')
          ..write('scope: $scope, ')
          ..write('listId: $listId, ')
          ..write('visual: $visual, ')
          ..write('accent: $accent, ')
          ..write('pattern: $pattern, ')
          ..write('opacity: $opacity, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Tasks extends Table with TableInfo<Tasks, Task> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Tasks(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _listIdMeta = const VerificationMeta('listId');
  late final GeneratedColumn<String> listId = GeneratedColumn<String>(
    'list_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'REFERENCES task_lists(id)',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL CHECK (length(trim(title)) BETWEEN 1 AND 500)',
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'\'',
    defaultValue: const CustomExpression('\'\''),
  );
  static const VerificationMeta _importantMeta = const VerificationMeta(
    'important',
  );
  late final GeneratedColumn<bool> important = GeneratedColumn<bool>(
    'important',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _completedMeta = const VerificationMeta(
    'completed',
  );
  late final GeneratedColumn<bool> completed = GeneratedColumn<bool>(
    'completed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _reminderMeta = const VerificationMeta(
    'reminder',
  );
  late final GeneratedColumn<String> reminder = GeneratedColumn<String>(
    'reminder',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _recurrenceMeta = const VerificationMeta(
    'recurrence',
  );
  late final GeneratedColumn<String> recurrence = GeneratedColumn<String>(
    'recurrence',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _dueDayMeta = const VerificationMeta('dueDay');
  late final GeneratedColumn<String> dueDay = GeneratedColumn<String>(
    'due_day',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _myDayMeta = const VerificationMeta('myDay');
  late final GeneratedColumn<String> myDay = GeneratedColumn<String>(
    'my_day',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _pausedCopyMeta = const VerificationMeta(
    'pausedCopy',
  );
  late final GeneratedColumn<bool> pausedCopy = GeneratedColumn<bool>(
    'paused_copy',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    listId,
    title,
    note,
    important,
    completed,
    deleted,
    reminder,
    recurrence,
    dueDay,
    myDay,
    pausedCopy,
    createdAt,
    position,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tasks';
  @override
  VerificationContext validateIntegrity(
    Insertable<Task> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('list_id')) {
      context.handle(
        _listIdMeta,
        listId.isAcceptableOrUnknown(data['list_id']!, _listIdMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('important')) {
      context.handle(
        _importantMeta,
        important.isAcceptableOrUnknown(data['important']!, _importantMeta),
      );
    }
    if (data.containsKey('completed')) {
      context.handle(
        _completedMeta,
        completed.isAcceptableOrUnknown(data['completed']!, _completedMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('reminder')) {
      context.handle(
        _reminderMeta,
        reminder.isAcceptableOrUnknown(data['reminder']!, _reminderMeta),
      );
    }
    if (data.containsKey('recurrence')) {
      context.handle(
        _recurrenceMeta,
        recurrence.isAcceptableOrUnknown(data['recurrence']!, _recurrenceMeta),
      );
    }
    if (data.containsKey('due_day')) {
      context.handle(
        _dueDayMeta,
        dueDay.isAcceptableOrUnknown(data['due_day']!, _dueDayMeta),
      );
    }
    if (data.containsKey('my_day')) {
      context.handle(
        _myDayMeta,
        myDay.isAcceptableOrUnknown(data['my_day']!, _myDayMeta),
      );
    }
    if (data.containsKey('paused_copy')) {
      context.handle(
        _pausedCopyMeta,
        pausedCopy.isAcceptableOrUnknown(data['paused_copy']!, _pausedCopyMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Task map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Task(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      listId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}list_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
      important: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}important'],
      )!,
      completed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}completed'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      reminder: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reminder'],
      ),
      recurrence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recurrence'],
      ),
      dueDay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}due_day'],
      ),
      myDay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}my_day'],
      ),
      pausedCopy: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}paused_copy'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  Tasks createAlias(String alias) {
    return Tasks(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Task extends DataClass implements Insertable<Task> {
  final String id;
  final String? listId;
  final String title;
  final String note;
  final bool important;
  final bool completed;
  final bool deleted;
  final String? reminder;
  final String? recurrence;
  final String? dueDay;
  final String? myDay;
  final bool pausedCopy;
  final int createdAt;
  final int position;
  const Task({
    required this.id,
    this.listId,
    required this.title,
    required this.note,
    required this.important,
    required this.completed,
    required this.deleted,
    this.reminder,
    this.recurrence,
    this.dueDay,
    this.myDay,
    required this.pausedCopy,
    required this.createdAt,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || listId != null) {
      map['list_id'] = Variable<String>(listId);
    }
    map['title'] = Variable<String>(title);
    map['note'] = Variable<String>(note);
    map['important'] = Variable<bool>(important);
    map['completed'] = Variable<bool>(completed);
    map['deleted'] = Variable<bool>(deleted);
    if (!nullToAbsent || reminder != null) {
      map['reminder'] = Variable<String>(reminder);
    }
    if (!nullToAbsent || recurrence != null) {
      map['recurrence'] = Variable<String>(recurrence);
    }
    if (!nullToAbsent || dueDay != null) {
      map['due_day'] = Variable<String>(dueDay);
    }
    if (!nullToAbsent || myDay != null) {
      map['my_day'] = Variable<String>(myDay);
    }
    map['paused_copy'] = Variable<bool>(pausedCopy);
    map['created_at'] = Variable<int>(createdAt);
    map['position'] = Variable<int>(position);
    return map;
  }

  TasksCompanion toCompanion(bool nullToAbsent) {
    return TasksCompanion(
      id: Value(id),
      listId: listId == null && nullToAbsent
          ? const Value.absent()
          : Value(listId),
      title: Value(title),
      note: Value(note),
      important: Value(important),
      completed: Value(completed),
      deleted: Value(deleted),
      reminder: reminder == null && nullToAbsent
          ? const Value.absent()
          : Value(reminder),
      recurrence: recurrence == null && nullToAbsent
          ? const Value.absent()
          : Value(recurrence),
      dueDay: dueDay == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDay),
      myDay: myDay == null && nullToAbsent
          ? const Value.absent()
          : Value(myDay),
      pausedCopy: Value(pausedCopy),
      createdAt: Value(createdAt),
      position: Value(position),
    );
  }

  factory Task.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Task(
      id: serializer.fromJson<String>(json['id']),
      listId: serializer.fromJson<String?>(json['list_id']),
      title: serializer.fromJson<String>(json['title']),
      note: serializer.fromJson<String>(json['note']),
      important: serializer.fromJson<bool>(json['important']),
      completed: serializer.fromJson<bool>(json['completed']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      reminder: serializer.fromJson<String?>(json['reminder']),
      recurrence: serializer.fromJson<String?>(json['recurrence']),
      dueDay: serializer.fromJson<String?>(json['due_day']),
      myDay: serializer.fromJson<String?>(json['my_day']),
      pausedCopy: serializer.fromJson<bool>(json['paused_copy']),
      createdAt: serializer.fromJson<int>(json['created_at']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'list_id': serializer.toJson<String?>(listId),
      'title': serializer.toJson<String>(title),
      'note': serializer.toJson<String>(note),
      'important': serializer.toJson<bool>(important),
      'completed': serializer.toJson<bool>(completed),
      'deleted': serializer.toJson<bool>(deleted),
      'reminder': serializer.toJson<String?>(reminder),
      'recurrence': serializer.toJson<String?>(recurrence),
      'due_day': serializer.toJson<String?>(dueDay),
      'my_day': serializer.toJson<String?>(myDay),
      'paused_copy': serializer.toJson<bool>(pausedCopy),
      'created_at': serializer.toJson<int>(createdAt),
      'position': serializer.toJson<int>(position),
    };
  }

  Task copyWith({
    String? id,
    Value<String?> listId = const Value.absent(),
    String? title,
    String? note,
    bool? important,
    bool? completed,
    bool? deleted,
    Value<String?> reminder = const Value.absent(),
    Value<String?> recurrence = const Value.absent(),
    Value<String?> dueDay = const Value.absent(),
    Value<String?> myDay = const Value.absent(),
    bool? pausedCopy,
    int? createdAt,
    int? position,
  }) => Task(
    id: id ?? this.id,
    listId: listId.present ? listId.value : this.listId,
    title: title ?? this.title,
    note: note ?? this.note,
    important: important ?? this.important,
    completed: completed ?? this.completed,
    deleted: deleted ?? this.deleted,
    reminder: reminder.present ? reminder.value : this.reminder,
    recurrence: recurrence.present ? recurrence.value : this.recurrence,
    dueDay: dueDay.present ? dueDay.value : this.dueDay,
    myDay: myDay.present ? myDay.value : this.myDay,
    pausedCopy: pausedCopy ?? this.pausedCopy,
    createdAt: createdAt ?? this.createdAt,
    position: position ?? this.position,
  );
  Task copyWithCompanion(TasksCompanion data) {
    return Task(
      id: data.id.present ? data.id.value : this.id,
      listId: data.listId.present ? data.listId.value : this.listId,
      title: data.title.present ? data.title.value : this.title,
      note: data.note.present ? data.note.value : this.note,
      important: data.important.present ? data.important.value : this.important,
      completed: data.completed.present ? data.completed.value : this.completed,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      reminder: data.reminder.present ? data.reminder.value : this.reminder,
      recurrence: data.recurrence.present
          ? data.recurrence.value
          : this.recurrence,
      dueDay: data.dueDay.present ? data.dueDay.value : this.dueDay,
      myDay: data.myDay.present ? data.myDay.value : this.myDay,
      pausedCopy: data.pausedCopy.present
          ? data.pausedCopy.value
          : this.pausedCopy,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Task(')
          ..write('id: $id, ')
          ..write('listId: $listId, ')
          ..write('title: $title, ')
          ..write('note: $note, ')
          ..write('important: $important, ')
          ..write('completed: $completed, ')
          ..write('deleted: $deleted, ')
          ..write('reminder: $reminder, ')
          ..write('recurrence: $recurrence, ')
          ..write('dueDay: $dueDay, ')
          ..write('myDay: $myDay, ')
          ..write('pausedCopy: $pausedCopy, ')
          ..write('createdAt: $createdAt, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    listId,
    title,
    note,
    important,
    completed,
    deleted,
    reminder,
    recurrence,
    dueDay,
    myDay,
    pausedCopy,
    createdAt,
    position,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Task &&
          other.id == this.id &&
          other.listId == this.listId &&
          other.title == this.title &&
          other.note == this.note &&
          other.important == this.important &&
          other.completed == this.completed &&
          other.deleted == this.deleted &&
          other.reminder == this.reminder &&
          other.recurrence == this.recurrence &&
          other.dueDay == this.dueDay &&
          other.myDay == this.myDay &&
          other.pausedCopy == this.pausedCopy &&
          other.createdAt == this.createdAt &&
          other.position == this.position);
}

class TasksCompanion extends UpdateCompanion<Task> {
  final Value<String> id;
  final Value<String?> listId;
  final Value<String> title;
  final Value<String> note;
  final Value<bool> important;
  final Value<bool> completed;
  final Value<bool> deleted;
  final Value<String?> reminder;
  final Value<String?> recurrence;
  final Value<String?> dueDay;
  final Value<String?> myDay;
  final Value<bool> pausedCopy;
  final Value<int> createdAt;
  final Value<int> position;
  final Value<int> rowid;
  const TasksCompanion({
    this.id = const Value.absent(),
    this.listId = const Value.absent(),
    this.title = const Value.absent(),
    this.note = const Value.absent(),
    this.important = const Value.absent(),
    this.completed = const Value.absent(),
    this.deleted = const Value.absent(),
    this.reminder = const Value.absent(),
    this.recurrence = const Value.absent(),
    this.dueDay = const Value.absent(),
    this.myDay = const Value.absent(),
    this.pausedCopy = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TasksCompanion.insert({
    required String id,
    this.listId = const Value.absent(),
    required String title,
    this.note = const Value.absent(),
    this.important = const Value.absent(),
    this.completed = const Value.absent(),
    this.deleted = const Value.absent(),
    this.reminder = const Value.absent(),
    this.recurrence = const Value.absent(),
    this.dueDay = const Value.absent(),
    this.myDay = const Value.absent(),
    this.pausedCopy = const Value.absent(),
    required int createdAt,
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       createdAt = Value(createdAt);
  static Insertable<Task> custom({
    Expression<String>? id,
    Expression<String>? listId,
    Expression<String>? title,
    Expression<String>? note,
    Expression<bool>? important,
    Expression<bool>? completed,
    Expression<bool>? deleted,
    Expression<String>? reminder,
    Expression<String>? recurrence,
    Expression<String>? dueDay,
    Expression<String>? myDay,
    Expression<bool>? pausedCopy,
    Expression<int>? createdAt,
    Expression<int>? position,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (listId != null) 'list_id': listId,
      if (title != null) 'title': title,
      if (note != null) 'note': note,
      if (important != null) 'important': important,
      if (completed != null) 'completed': completed,
      if (deleted != null) 'deleted': deleted,
      if (reminder != null) 'reminder': reminder,
      if (recurrence != null) 'recurrence': recurrence,
      if (dueDay != null) 'due_day': dueDay,
      if (myDay != null) 'my_day': myDay,
      if (pausedCopy != null) 'paused_copy': pausedCopy,
      if (createdAt != null) 'created_at': createdAt,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TasksCompanion copyWith({
    Value<String>? id,
    Value<String?>? listId,
    Value<String>? title,
    Value<String>? note,
    Value<bool>? important,
    Value<bool>? completed,
    Value<bool>? deleted,
    Value<String?>? reminder,
    Value<String?>? recurrence,
    Value<String?>? dueDay,
    Value<String?>? myDay,
    Value<bool>? pausedCopy,
    Value<int>? createdAt,
    Value<int>? position,
    Value<int>? rowid,
  }) {
    return TasksCompanion(
      id: id ?? this.id,
      listId: listId ?? this.listId,
      title: title ?? this.title,
      note: note ?? this.note,
      important: important ?? this.important,
      completed: completed ?? this.completed,
      deleted: deleted ?? this.deleted,
      reminder: reminder ?? this.reminder,
      recurrence: recurrence ?? this.recurrence,
      dueDay: dueDay ?? this.dueDay,
      myDay: myDay ?? this.myDay,
      pausedCopy: pausedCopy ?? this.pausedCopy,
      createdAt: createdAt ?? this.createdAt,
      position: position ?? this.position,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (listId.present) {
      map['list_id'] = Variable<String>(listId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (important.present) {
      map['important'] = Variable<bool>(important.value);
    }
    if (completed.present) {
      map['completed'] = Variable<bool>(completed.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (reminder.present) {
      map['reminder'] = Variable<String>(reminder.value);
    }
    if (recurrence.present) {
      map['recurrence'] = Variable<String>(recurrence.value);
    }
    if (dueDay.present) {
      map['due_day'] = Variable<String>(dueDay.value);
    }
    if (myDay.present) {
      map['my_day'] = Variable<String>(myDay.value);
    }
    if (pausedCopy.present) {
      map['paused_copy'] = Variable<bool>(pausedCopy.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TasksCompanion(')
          ..write('id: $id, ')
          ..write('listId: $listId, ')
          ..write('title: $title, ')
          ..write('note: $note, ')
          ..write('important: $important, ')
          ..write('completed: $completed, ')
          ..write('deleted: $deleted, ')
          ..write('reminder: $reminder, ')
          ..write('recurrence: $recurrence, ')
          ..write('dueDay: $dueDay, ')
          ..write('myDay: $myDay, ')
          ..write('pausedCopy: $pausedCopy, ')
          ..write('createdAt: $createdAt, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class SyncOperations extends Table
    with TableInfo<SyncOperations, SyncOperation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  SyncOperations(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _seqMeta = const VerificationMeta('seq');
  late final GeneratedColumn<int> seq = GeneratedColumn<int>(
    'seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _clockMeta = const VerificationMeta('clock');
  late final GeneratedColumn<int> clock = GeneratedColumn<int>(
    'clock',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _fieldsMeta = const VerificationMeta('fields');
  late final GeneratedColumn<String> fields = GeneratedColumn<String>(
    'fields',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    deviceId,
    seq,
    clock,
    entityType,
    entityId,
    fields,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_operations';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncOperation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('seq')) {
      context.handle(
        _seqMeta,
        seq.isAcceptableOrUnknown(data['seq']!, _seqMeta),
      );
    } else if (isInserting) {
      context.missing(_seqMeta);
    }
    if (data.containsKey('clock')) {
      context.handle(
        _clockMeta,
        clock.isAcceptableOrUnknown(data['clock']!, _clockMeta),
      );
    } else if (isInserting) {
      context.missing(_clockMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('fields')) {
      context.handle(
        _fieldsMeta,
        fields.isAcceptableOrUnknown(data['fields']!, _fieldsMeta),
      );
    } else if (isInserting) {
      context.missing(_fieldsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {deviceId, seq};
  @override
  SyncOperation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncOperation(
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      seq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seq'],
      )!,
      clock: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}clock'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      fields: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fields'],
      )!,
    );
  }

  @override
  SyncOperations createAlias(String alias) {
    return SyncOperations(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const ['PRIMARY KEY(device_id, seq)'];
  @override
  bool get dontWriteConstraints => true;
}

class SyncOperation extends DataClass implements Insertable<SyncOperation> {
  final String deviceId;
  final int seq;
  final int clock;
  final String entityType;
  final String entityId;
  final String fields;
  const SyncOperation({
    required this.deviceId,
    required this.seq,
    required this.clock,
    required this.entityType,
    required this.entityId,
    required this.fields,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['device_id'] = Variable<String>(deviceId);
    map['seq'] = Variable<int>(seq);
    map['clock'] = Variable<int>(clock);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    map['fields'] = Variable<String>(fields);
    return map;
  }

  SyncOperationsCompanion toCompanion(bool nullToAbsent) {
    return SyncOperationsCompanion(
      deviceId: Value(deviceId),
      seq: Value(seq),
      clock: Value(clock),
      entityType: Value(entityType),
      entityId: Value(entityId),
      fields: Value(fields),
    );
  }

  factory SyncOperation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncOperation(
      deviceId: serializer.fromJson<String>(json['device_id']),
      seq: serializer.fromJson<int>(json['seq']),
      clock: serializer.fromJson<int>(json['clock']),
      entityType: serializer.fromJson<String>(json['entity_type']),
      entityId: serializer.fromJson<String>(json['entity_id']),
      fields: serializer.fromJson<String>(json['fields']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'device_id': serializer.toJson<String>(deviceId),
      'seq': serializer.toJson<int>(seq),
      'clock': serializer.toJson<int>(clock),
      'entity_type': serializer.toJson<String>(entityType),
      'entity_id': serializer.toJson<String>(entityId),
      'fields': serializer.toJson<String>(fields),
    };
  }

  SyncOperation copyWith({
    String? deviceId,
    int? seq,
    int? clock,
    String? entityType,
    String? entityId,
    String? fields,
  }) => SyncOperation(
    deviceId: deviceId ?? this.deviceId,
    seq: seq ?? this.seq,
    clock: clock ?? this.clock,
    entityType: entityType ?? this.entityType,
    entityId: entityId ?? this.entityId,
    fields: fields ?? this.fields,
  );
  SyncOperation copyWithCompanion(SyncOperationsCompanion data) {
    return SyncOperation(
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      seq: data.seq.present ? data.seq.value : this.seq,
      clock: data.clock.present ? data.clock.value : this.clock,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      fields: data.fields.present ? data.fields.value : this.fields,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncOperation(')
          ..write('deviceId: $deviceId, ')
          ..write('seq: $seq, ')
          ..write('clock: $clock, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('fields: $fields')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(deviceId, seq, clock, entityType, entityId, fields);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncOperation &&
          other.deviceId == this.deviceId &&
          other.seq == this.seq &&
          other.clock == this.clock &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.fields == this.fields);
}

class SyncOperationsCompanion extends UpdateCompanion<SyncOperation> {
  final Value<String> deviceId;
  final Value<int> seq;
  final Value<int> clock;
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<String> fields;
  final Value<int> rowid;
  const SyncOperationsCompanion({
    this.deviceId = const Value.absent(),
    this.seq = const Value.absent(),
    this.clock = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.fields = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncOperationsCompanion.insert({
    required String deviceId,
    required int seq,
    required int clock,
    required String entityType,
    required String entityId,
    required String fields,
    this.rowid = const Value.absent(),
  }) : deviceId = Value(deviceId),
       seq = Value(seq),
       clock = Value(clock),
       entityType = Value(entityType),
       entityId = Value(entityId),
       fields = Value(fields);
  static Insertable<SyncOperation> custom({
    Expression<String>? deviceId,
    Expression<int>? seq,
    Expression<int>? clock,
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<String>? fields,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (deviceId != null) 'device_id': deviceId,
      if (seq != null) 'seq': seq,
      if (clock != null) 'clock': clock,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (fields != null) 'fields': fields,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncOperationsCompanion copyWith({
    Value<String>? deviceId,
    Value<int>? seq,
    Value<int>? clock,
    Value<String>? entityType,
    Value<String>? entityId,
    Value<String>? fields,
    Value<int>? rowid,
  }) {
    return SyncOperationsCompanion(
      deviceId: deviceId ?? this.deviceId,
      seq: seq ?? this.seq,
      clock: clock ?? this.clock,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      fields: fields ?? this.fields,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (seq.present) {
      map['seq'] = Variable<int>(seq.value);
    }
    if (clock.present) {
      map['clock'] = Variable<int>(clock.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (fields.present) {
      map['fields'] = Variable<String>(fields.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncOperationsCompanion(')
          ..write('deviceId: $deviceId, ')
          ..write('seq: $seq, ')
          ..write('clock: $clock, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('fields: $fields, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class TaskSteps extends Table with TableInfo<TaskSteps, TaskStep> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  TaskSteps(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT',
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES tasks(id)',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL CHECK (length(trim(title)) BETWEEN 1 AND 500)',
  );
  static const VerificationMeta _completedMeta = const VerificationMeta(
    'completed',
  );
  late final GeneratedColumn<bool> completed = GeneratedColumn<bool>(
    'completed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    position,
    id,
    taskId,
    title,
    completed,
    deleted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'task_steps';
  @override
  VerificationContext validateIntegrity(
    Insertable<TaskStep> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('completed')) {
      context.handle(
        _completedMeta,
        completed.isAcceptableOrUnknown(data['completed']!, _completedMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {position};
  @override
  TaskStep map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TaskStep(
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      completed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}completed'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
    );
  }

  @override
  TaskSteps createAlias(String alias) {
    return TaskSteps(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class TaskStep extends DataClass implements Insertable<TaskStep> {
  final int position;
  final String id;
  final String taskId;
  final String title;
  final bool completed;
  final bool deleted;
  const TaskStep({
    required this.position,
    required this.id,
    required this.taskId,
    required this.title,
    required this.completed,
    required this.deleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['position'] = Variable<int>(position);
    map['id'] = Variable<String>(id);
    map['task_id'] = Variable<String>(taskId);
    map['title'] = Variable<String>(title);
    map['completed'] = Variable<bool>(completed);
    map['deleted'] = Variable<bool>(deleted);
    return map;
  }

  TaskStepsCompanion toCompanion(bool nullToAbsent) {
    return TaskStepsCompanion(
      position: Value(position),
      id: Value(id),
      taskId: Value(taskId),
      title: Value(title),
      completed: Value(completed),
      deleted: Value(deleted),
    );
  }

  factory TaskStep.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TaskStep(
      position: serializer.fromJson<int>(json['position']),
      id: serializer.fromJson<String>(json['id']),
      taskId: serializer.fromJson<String>(json['task_id']),
      title: serializer.fromJson<String>(json['title']),
      completed: serializer.fromJson<bool>(json['completed']),
      deleted: serializer.fromJson<bool>(json['deleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'position': serializer.toJson<int>(position),
      'id': serializer.toJson<String>(id),
      'task_id': serializer.toJson<String>(taskId),
      'title': serializer.toJson<String>(title),
      'completed': serializer.toJson<bool>(completed),
      'deleted': serializer.toJson<bool>(deleted),
    };
  }

  TaskStep copyWith({
    int? position,
    String? id,
    String? taskId,
    String? title,
    bool? completed,
    bool? deleted,
  }) => TaskStep(
    position: position ?? this.position,
    id: id ?? this.id,
    taskId: taskId ?? this.taskId,
    title: title ?? this.title,
    completed: completed ?? this.completed,
    deleted: deleted ?? this.deleted,
  );
  TaskStep copyWithCompanion(TaskStepsCompanion data) {
    return TaskStep(
      position: data.position.present ? data.position.value : this.position,
      id: data.id.present ? data.id.value : this.id,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      title: data.title.present ? data.title.value : this.title,
      completed: data.completed.present ? data.completed.value : this.completed,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TaskStep(')
          ..write('position: $position, ')
          ..write('id: $id, ')
          ..write('taskId: $taskId, ')
          ..write('title: $title, ')
          ..write('completed: $completed, ')
          ..write('deleted: $deleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(position, id, taskId, title, completed, deleted);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TaskStep &&
          other.position == this.position &&
          other.id == this.id &&
          other.taskId == this.taskId &&
          other.title == this.title &&
          other.completed == this.completed &&
          other.deleted == this.deleted);
}

class TaskStepsCompanion extends UpdateCompanion<TaskStep> {
  final Value<int> position;
  final Value<String> id;
  final Value<String> taskId;
  final Value<String> title;
  final Value<bool> completed;
  final Value<bool> deleted;
  const TaskStepsCompanion({
    this.position = const Value.absent(),
    this.id = const Value.absent(),
    this.taskId = const Value.absent(),
    this.title = const Value.absent(),
    this.completed = const Value.absent(),
    this.deleted = const Value.absent(),
  });
  TaskStepsCompanion.insert({
    this.position = const Value.absent(),
    required String id,
    required String taskId,
    required String title,
    this.completed = const Value.absent(),
    this.deleted = const Value.absent(),
  }) : id = Value(id),
       taskId = Value(taskId),
       title = Value(title);
  static Insertable<TaskStep> custom({
    Expression<int>? position,
    Expression<String>? id,
    Expression<String>? taskId,
    Expression<String>? title,
    Expression<bool>? completed,
    Expression<bool>? deleted,
  }) {
    return RawValuesInsertable({
      if (position != null) 'position': position,
      if (id != null) 'id': id,
      if (taskId != null) 'task_id': taskId,
      if (title != null) 'title': title,
      if (completed != null) 'completed': completed,
      if (deleted != null) 'deleted': deleted,
    });
  }

  TaskStepsCompanion copyWith({
    Value<int>? position,
    Value<String>? id,
    Value<String>? taskId,
    Value<String>? title,
    Value<bool>? completed,
    Value<bool>? deleted,
  }) {
    return TaskStepsCompanion(
      position: position ?? this.position,
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      title: title ?? this.title,
      completed: completed ?? this.completed,
      deleted: deleted ?? this.deleted,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (completed.present) {
      map['completed'] = Variable<bool>(completed.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TaskStepsCompanion(')
          ..write('position: $position, ')
          ..write('id: $id, ')
          ..write('taskId: $taskId, ')
          ..write('title: $title, ')
          ..write('completed: $completed, ')
          ..write('deleted: $deleted')
          ..write(')'))
        .toString();
  }
}

class QuickDrafts extends Table with TableInfo<QuickDrafts, QuickDraft> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  QuickDrafts(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _listIdMeta = const VerificationMeta('listId');
  late final GeneratedColumn<String> listId = GeneratedColumn<String>(
    'list_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _importantMeta = const VerificationMeta(
    'important',
  );
  late final GeneratedColumn<bool> important = GeneratedColumn<bool>(
    'important',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _reminderMeta = const VerificationMeta(
    'reminder',
  );
  late final GeneratedColumn<String> reminder = GeneratedColumn<String>(
    'reminder',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _recurrenceMeta = const VerificationMeta(
    'recurrence',
  );
  late final GeneratedColumn<String> recurrence = GeneratedColumn<String>(
    'recurrence',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _dueDayMeta = const VerificationMeta('dueDay');
  late final GeneratedColumn<String> dueDay = GeneratedColumn<String>(
    'due_day',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _inMyDayMeta = const VerificationMeta(
    'inMyDay',
  );
  late final GeneratedColumn<bool> inMyDay = GeneratedColumn<bool>(
    'in_my_day',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    scope,
    title,
    note,
    listId,
    important,
    reminder,
    recurrence,
    dueDay,
    inMyDay,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'quick_drafts';
  @override
  VerificationContext validateIntegrity(
    Insertable<QuickDraft> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    } else if (isInserting) {
      context.missing(_noteMeta);
    }
    if (data.containsKey('list_id')) {
      context.handle(
        _listIdMeta,
        listId.isAcceptableOrUnknown(data['list_id']!, _listIdMeta),
      );
    }
    if (data.containsKey('important')) {
      context.handle(
        _importantMeta,
        important.isAcceptableOrUnknown(data['important']!, _importantMeta),
      );
    } else if (isInserting) {
      context.missing(_importantMeta);
    }
    if (data.containsKey('reminder')) {
      context.handle(
        _reminderMeta,
        reminder.isAcceptableOrUnknown(data['reminder']!, _reminderMeta),
      );
    }
    if (data.containsKey('recurrence')) {
      context.handle(
        _recurrenceMeta,
        recurrence.isAcceptableOrUnknown(data['recurrence']!, _recurrenceMeta),
      );
    }
    if (data.containsKey('due_day')) {
      context.handle(
        _dueDayMeta,
        dueDay.isAcceptableOrUnknown(data['due_day']!, _dueDayMeta),
      );
    }
    if (data.containsKey('in_my_day')) {
      context.handle(
        _inMyDayMeta,
        inMyDay.isAcceptableOrUnknown(data['in_my_day']!, _inMyDayMeta),
      );
    } else if (isInserting) {
      context.missing(_inMyDayMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scope};
  @override
  QuickDraft map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QuickDraft(
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
      listId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}list_id'],
      ),
      important: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}important'],
      )!,
      reminder: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reminder'],
      ),
      recurrence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recurrence'],
      ),
      dueDay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}due_day'],
      ),
      inMyDay: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}in_my_day'],
      )!,
    );
  }

  @override
  QuickDrafts createAlias(String alias) {
    return QuickDrafts(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class QuickDraft extends DataClass implements Insertable<QuickDraft> {
  final String scope;
  final String title;
  final String note;
  final String? listId;
  final bool important;
  final String? reminder;
  final String? recurrence;
  final String? dueDay;
  final bool inMyDay;
  const QuickDraft({
    required this.scope,
    required this.title,
    required this.note,
    this.listId,
    required this.important,
    this.reminder,
    this.recurrence,
    this.dueDay,
    required this.inMyDay,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['scope'] = Variable<String>(scope);
    map['title'] = Variable<String>(title);
    map['note'] = Variable<String>(note);
    if (!nullToAbsent || listId != null) {
      map['list_id'] = Variable<String>(listId);
    }
    map['important'] = Variable<bool>(important);
    if (!nullToAbsent || reminder != null) {
      map['reminder'] = Variable<String>(reminder);
    }
    if (!nullToAbsent || recurrence != null) {
      map['recurrence'] = Variable<String>(recurrence);
    }
    if (!nullToAbsent || dueDay != null) {
      map['due_day'] = Variable<String>(dueDay);
    }
    map['in_my_day'] = Variable<bool>(inMyDay);
    return map;
  }

  QuickDraftsCompanion toCompanion(bool nullToAbsent) {
    return QuickDraftsCompanion(
      scope: Value(scope),
      title: Value(title),
      note: Value(note),
      listId: listId == null && nullToAbsent
          ? const Value.absent()
          : Value(listId),
      important: Value(important),
      reminder: reminder == null && nullToAbsent
          ? const Value.absent()
          : Value(reminder),
      recurrence: recurrence == null && nullToAbsent
          ? const Value.absent()
          : Value(recurrence),
      dueDay: dueDay == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDay),
      inMyDay: Value(inMyDay),
    );
  }

  factory QuickDraft.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QuickDraft(
      scope: serializer.fromJson<String>(json['scope']),
      title: serializer.fromJson<String>(json['title']),
      note: serializer.fromJson<String>(json['note']),
      listId: serializer.fromJson<String?>(json['list_id']),
      important: serializer.fromJson<bool>(json['important']),
      reminder: serializer.fromJson<String?>(json['reminder']),
      recurrence: serializer.fromJson<String?>(json['recurrence']),
      dueDay: serializer.fromJson<String?>(json['due_day']),
      inMyDay: serializer.fromJson<bool>(json['in_my_day']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'scope': serializer.toJson<String>(scope),
      'title': serializer.toJson<String>(title),
      'note': serializer.toJson<String>(note),
      'list_id': serializer.toJson<String?>(listId),
      'important': serializer.toJson<bool>(important),
      'reminder': serializer.toJson<String?>(reminder),
      'recurrence': serializer.toJson<String?>(recurrence),
      'due_day': serializer.toJson<String?>(dueDay),
      'in_my_day': serializer.toJson<bool>(inMyDay),
    };
  }

  QuickDraft copyWith({
    String? scope,
    String? title,
    String? note,
    Value<String?> listId = const Value.absent(),
    bool? important,
    Value<String?> reminder = const Value.absent(),
    Value<String?> recurrence = const Value.absent(),
    Value<String?> dueDay = const Value.absent(),
    bool? inMyDay,
  }) => QuickDraft(
    scope: scope ?? this.scope,
    title: title ?? this.title,
    note: note ?? this.note,
    listId: listId.present ? listId.value : this.listId,
    important: important ?? this.important,
    reminder: reminder.present ? reminder.value : this.reminder,
    recurrence: recurrence.present ? recurrence.value : this.recurrence,
    dueDay: dueDay.present ? dueDay.value : this.dueDay,
    inMyDay: inMyDay ?? this.inMyDay,
  );
  QuickDraft copyWithCompanion(QuickDraftsCompanion data) {
    return QuickDraft(
      scope: data.scope.present ? data.scope.value : this.scope,
      title: data.title.present ? data.title.value : this.title,
      note: data.note.present ? data.note.value : this.note,
      listId: data.listId.present ? data.listId.value : this.listId,
      important: data.important.present ? data.important.value : this.important,
      reminder: data.reminder.present ? data.reminder.value : this.reminder,
      recurrence: data.recurrence.present
          ? data.recurrence.value
          : this.recurrence,
      dueDay: data.dueDay.present ? data.dueDay.value : this.dueDay,
      inMyDay: data.inMyDay.present ? data.inMyDay.value : this.inMyDay,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QuickDraft(')
          ..write('scope: $scope, ')
          ..write('title: $title, ')
          ..write('note: $note, ')
          ..write('listId: $listId, ')
          ..write('important: $important, ')
          ..write('reminder: $reminder, ')
          ..write('recurrence: $recurrence, ')
          ..write('dueDay: $dueDay, ')
          ..write('inMyDay: $inMyDay')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    scope,
    title,
    note,
    listId,
    important,
    reminder,
    recurrence,
    dueDay,
    inMyDay,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QuickDraft &&
          other.scope == this.scope &&
          other.title == this.title &&
          other.note == this.note &&
          other.listId == this.listId &&
          other.important == this.important &&
          other.reminder == this.reminder &&
          other.recurrence == this.recurrence &&
          other.dueDay == this.dueDay &&
          other.inMyDay == this.inMyDay);
}

class QuickDraftsCompanion extends UpdateCompanion<QuickDraft> {
  final Value<String> scope;
  final Value<String> title;
  final Value<String> note;
  final Value<String?> listId;
  final Value<bool> important;
  final Value<String?> reminder;
  final Value<String?> recurrence;
  final Value<String?> dueDay;
  final Value<bool> inMyDay;
  final Value<int> rowid;
  const QuickDraftsCompanion({
    this.scope = const Value.absent(),
    this.title = const Value.absent(),
    this.note = const Value.absent(),
    this.listId = const Value.absent(),
    this.important = const Value.absent(),
    this.reminder = const Value.absent(),
    this.recurrence = const Value.absent(),
    this.dueDay = const Value.absent(),
    this.inMyDay = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  QuickDraftsCompanion.insert({
    required String scope,
    required String title,
    required String note,
    this.listId = const Value.absent(),
    required bool important,
    this.reminder = const Value.absent(),
    this.recurrence = const Value.absent(),
    this.dueDay = const Value.absent(),
    required bool inMyDay,
    this.rowid = const Value.absent(),
  }) : scope = Value(scope),
       title = Value(title),
       note = Value(note),
       important = Value(important),
       inMyDay = Value(inMyDay);
  static Insertable<QuickDraft> custom({
    Expression<String>? scope,
    Expression<String>? title,
    Expression<String>? note,
    Expression<String>? listId,
    Expression<bool>? important,
    Expression<String>? reminder,
    Expression<String>? recurrence,
    Expression<String>? dueDay,
    Expression<bool>? inMyDay,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scope != null) 'scope': scope,
      if (title != null) 'title': title,
      if (note != null) 'note': note,
      if (listId != null) 'list_id': listId,
      if (important != null) 'important': important,
      if (reminder != null) 'reminder': reminder,
      if (recurrence != null) 'recurrence': recurrence,
      if (dueDay != null) 'due_day': dueDay,
      if (inMyDay != null) 'in_my_day': inMyDay,
      if (rowid != null) 'rowid': rowid,
    });
  }

  QuickDraftsCompanion copyWith({
    Value<String>? scope,
    Value<String>? title,
    Value<String>? note,
    Value<String?>? listId,
    Value<bool>? important,
    Value<String?>? reminder,
    Value<String?>? recurrence,
    Value<String?>? dueDay,
    Value<bool>? inMyDay,
    Value<int>? rowid,
  }) {
    return QuickDraftsCompanion(
      scope: scope ?? this.scope,
      title: title ?? this.title,
      note: note ?? this.note,
      listId: listId ?? this.listId,
      important: important ?? this.important,
      reminder: reminder ?? this.reminder,
      recurrence: recurrence ?? this.recurrence,
      dueDay: dueDay ?? this.dueDay,
      inMyDay: inMyDay ?? this.inMyDay,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (listId.present) {
      map['list_id'] = Variable<String>(listId.value);
    }
    if (important.present) {
      map['important'] = Variable<bool>(important.value);
    }
    if (reminder.present) {
      map['reminder'] = Variable<String>(reminder.value);
    }
    if (recurrence.present) {
      map['recurrence'] = Variable<String>(recurrence.value);
    }
    if (dueDay.present) {
      map['due_day'] = Variable<String>(dueDay.value);
    }
    if (inMyDay.present) {
      map['in_my_day'] = Variable<bool>(inMyDay.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('QuickDraftsCompanion(')
          ..write('scope: $scope, ')
          ..write('title: $title, ')
          ..write('note: $note, ')
          ..write('listId: $listId, ')
          ..write('important: $important, ')
          ..write('reminder: $reminder, ')
          ..write('recurrence: $recurrence, ')
          ..write('dueDay: $dueDay, ')
          ..write('inMyDay: $inMyDay, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class DiskLink extends Table with TableInfo<DiskLink, DiskLinkData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  DiskLink(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _slotMeta = const VerificationMeta('slot');
  late final GeneratedColumn<int> slot = GeneratedColumn<int>(
    'slot',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY CHECK (slot = 1)',
  );
  static const VerificationMeta _accountMeta = const VerificationMeta(
    'account',
  );
  late final GeneratedColumn<String> account = GeneratedColumn<String>(
    'account',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _backupMeta = const VerificationMeta('backup');
  late final GeneratedColumn<String> backup = GeneratedColumn<String>(
    'backup',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _uploadedMeta = const VerificationMeta(
    'uploaded',
  );
  late final GeneratedColumn<int> uploaded = GeneratedColumn<int>(
    'uploaded',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _receiptsMeta = const VerificationMeta(
    'receipts',
  );
  late final GeneratedColumn<String> receipts = GeneratedColumn<String>(
    'receipts',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'[]\'',
    defaultValue: const CustomExpression('\'[]\''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    slot,
    account,
    backup,
    uploaded,
    receipts,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'disk_link';
  @override
  VerificationContext validateIntegrity(
    Insertable<DiskLinkData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('slot')) {
      context.handle(
        _slotMeta,
        slot.isAcceptableOrUnknown(data['slot']!, _slotMeta),
      );
    }
    if (data.containsKey('account')) {
      context.handle(
        _accountMeta,
        account.isAcceptableOrUnknown(data['account']!, _accountMeta),
      );
    } else if (isInserting) {
      context.missing(_accountMeta);
    }
    if (data.containsKey('backup')) {
      context.handle(
        _backupMeta,
        backup.isAcceptableOrUnknown(data['backup']!, _backupMeta),
      );
    } else if (isInserting) {
      context.missing(_backupMeta);
    }
    if (data.containsKey('uploaded')) {
      context.handle(
        _uploadedMeta,
        uploaded.isAcceptableOrUnknown(data['uploaded']!, _uploadedMeta),
      );
    }
    if (data.containsKey('receipts')) {
      context.handle(
        _receiptsMeta,
        receipts.isAcceptableOrUnknown(data['receipts']!, _receiptsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {slot};
  @override
  DiskLinkData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DiskLinkData(
      slot: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}slot'],
      )!,
      account: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account'],
      )!,
      backup: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}backup'],
      )!,
      uploaded: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}uploaded'],
      )!,
      receipts: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}receipts'],
      )!,
    );
  }

  @override
  DiskLink createAlias(String alias) {
    return DiskLink(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class DiskLinkData extends DataClass implements Insertable<DiskLinkData> {
  final int slot;
  final String account;
  final String backup;
  final int uploaded;
  final String receipts;
  const DiskLinkData({
    required this.slot,
    required this.account,
    required this.backup,
    required this.uploaded,
    required this.receipts,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['slot'] = Variable<int>(slot);
    map['account'] = Variable<String>(account);
    map['backup'] = Variable<String>(backup);
    map['uploaded'] = Variable<int>(uploaded);
    map['receipts'] = Variable<String>(receipts);
    return map;
  }

  DiskLinkCompanion toCompanion(bool nullToAbsent) {
    return DiskLinkCompanion(
      slot: Value(slot),
      account: Value(account),
      backup: Value(backup),
      uploaded: Value(uploaded),
      receipts: Value(receipts),
    );
  }

  factory DiskLinkData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DiskLinkData(
      slot: serializer.fromJson<int>(json['slot']),
      account: serializer.fromJson<String>(json['account']),
      backup: serializer.fromJson<String>(json['backup']),
      uploaded: serializer.fromJson<int>(json['uploaded']),
      receipts: serializer.fromJson<String>(json['receipts']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'slot': serializer.toJson<int>(slot),
      'account': serializer.toJson<String>(account),
      'backup': serializer.toJson<String>(backup),
      'uploaded': serializer.toJson<int>(uploaded),
      'receipts': serializer.toJson<String>(receipts),
    };
  }

  DiskLinkData copyWith({
    int? slot,
    String? account,
    String? backup,
    int? uploaded,
    String? receipts,
  }) => DiskLinkData(
    slot: slot ?? this.slot,
    account: account ?? this.account,
    backup: backup ?? this.backup,
    uploaded: uploaded ?? this.uploaded,
    receipts: receipts ?? this.receipts,
  );
  DiskLinkData copyWithCompanion(DiskLinkCompanion data) {
    return DiskLinkData(
      slot: data.slot.present ? data.slot.value : this.slot,
      account: data.account.present ? data.account.value : this.account,
      backup: data.backup.present ? data.backup.value : this.backup,
      uploaded: data.uploaded.present ? data.uploaded.value : this.uploaded,
      receipts: data.receipts.present ? data.receipts.value : this.receipts,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DiskLinkData(')
          ..write('slot: $slot, ')
          ..write('account: $account, ')
          ..write('backup: $backup, ')
          ..write('uploaded: $uploaded, ')
          ..write('receipts: $receipts')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(slot, account, backup, uploaded, receipts);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DiskLinkData &&
          other.slot == this.slot &&
          other.account == this.account &&
          other.backup == this.backup &&
          other.uploaded == this.uploaded &&
          other.receipts == this.receipts);
}

class DiskLinkCompanion extends UpdateCompanion<DiskLinkData> {
  final Value<int> slot;
  final Value<String> account;
  final Value<String> backup;
  final Value<int> uploaded;
  final Value<String> receipts;
  const DiskLinkCompanion({
    this.slot = const Value.absent(),
    this.account = const Value.absent(),
    this.backup = const Value.absent(),
    this.uploaded = const Value.absent(),
    this.receipts = const Value.absent(),
  });
  DiskLinkCompanion.insert({
    this.slot = const Value.absent(),
    required String account,
    required String backup,
    this.uploaded = const Value.absent(),
    this.receipts = const Value.absent(),
  }) : account = Value(account),
       backup = Value(backup);
  static Insertable<DiskLinkData> custom({
    Expression<int>? slot,
    Expression<String>? account,
    Expression<String>? backup,
    Expression<int>? uploaded,
    Expression<String>? receipts,
  }) {
    return RawValuesInsertable({
      if (slot != null) 'slot': slot,
      if (account != null) 'account': account,
      if (backup != null) 'backup': backup,
      if (uploaded != null) 'uploaded': uploaded,
      if (receipts != null) 'receipts': receipts,
    });
  }

  DiskLinkCompanion copyWith({
    Value<int>? slot,
    Value<String>? account,
    Value<String>? backup,
    Value<int>? uploaded,
    Value<String>? receipts,
  }) {
    return DiskLinkCompanion(
      slot: slot ?? this.slot,
      account: account ?? this.account,
      backup: backup ?? this.backup,
      uploaded: uploaded ?? this.uploaded,
      receipts: receipts ?? this.receipts,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (slot.present) {
      map['slot'] = Variable<int>(slot.value);
    }
    if (account.present) {
      map['account'] = Variable<String>(account.value);
    }
    if (backup.present) {
      map['backup'] = Variable<String>(backup.value);
    }
    if (uploaded.present) {
      map['uploaded'] = Variable<int>(uploaded.value);
    }
    if (receipts.present) {
      map['receipts'] = Variable<String>(receipts.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DiskLinkCompanion(')
          ..write('slot: $slot, ')
          ..write('account: $account, ')
          ..write('backup: $backup, ')
          ..write('uploaded: $uploaded, ')
          ..write('receipts: $receipts')
          ..write(')'))
        .toString();
  }
}

class Attachments extends Table with TableInfo<Attachments, Attachment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Attachments(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES tasks(id)ON DELETE CASCADE',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(name) BETWEEN 1 AND 255)',
  );
  static const VerificationMeta _mimeMeta = const VerificationMeta('mime');
  late final GeneratedColumn<String> mime = GeneratedColumn<String>(
    'mime',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _digestMeta = const VerificationMeta('digest');
  late final GeneratedColumn<String> digest = GeneratedColumn<String>(
    'digest',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(digest) = 64)',
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  late final GeneratedColumn<Uint8List> payload = GeneratedColumn<Uint8List>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL CHECK (length(payload) BETWEEN 1 AND 5242880)',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    taskId,
    name,
    mime,
    digest,
    payload,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'attachments';
  @override
  VerificationContext validateIntegrity(
    Insertable<Attachment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('mime')) {
      context.handle(
        _mimeMeta,
        mime.isAcceptableOrUnknown(data['mime']!, _mimeMeta),
      );
    } else if (isInserting) {
      context.missing(_mimeMeta);
    }
    if (data.containsKey('digest')) {
      context.handle(
        _digestMeta,
        digest.isAcceptableOrUnknown(data['digest']!, _digestMeta),
      );
    } else if (isInserting) {
      context.missing(_digestMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {taskId, digest},
  ];
  @override
  Attachment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Attachment(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      mime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime'],
      )!,
      digest: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}digest'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}payload'],
      )!,
    );
  }

  @override
  Attachments createAlias(String alias) {
    return Attachments(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const ['UNIQUE(task_id, digest)'];
  @override
  bool get dontWriteConstraints => true;
}

class Attachment extends DataClass implements Insertable<Attachment> {
  final String id;
  final String taskId;
  final String name;
  final String mime;
  final String digest;
  final Uint8List payload;
  const Attachment({
    required this.id,
    required this.taskId,
    required this.name,
    required this.mime,
    required this.digest,
    required this.payload,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['task_id'] = Variable<String>(taskId);
    map['name'] = Variable<String>(name);
    map['mime'] = Variable<String>(mime);
    map['digest'] = Variable<String>(digest);
    map['payload'] = Variable<Uint8List>(payload);
    return map;
  }

  AttachmentsCompanion toCompanion(bool nullToAbsent) {
    return AttachmentsCompanion(
      id: Value(id),
      taskId: Value(taskId),
      name: Value(name),
      mime: Value(mime),
      digest: Value(digest),
      payload: Value(payload),
    );
  }

  factory Attachment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Attachment(
      id: serializer.fromJson<String>(json['id']),
      taskId: serializer.fromJson<String>(json['task_id']),
      name: serializer.fromJson<String>(json['name']),
      mime: serializer.fromJson<String>(json['mime']),
      digest: serializer.fromJson<String>(json['digest']),
      payload: serializer.fromJson<Uint8List>(json['payload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'task_id': serializer.toJson<String>(taskId),
      'name': serializer.toJson<String>(name),
      'mime': serializer.toJson<String>(mime),
      'digest': serializer.toJson<String>(digest),
      'payload': serializer.toJson<Uint8List>(payload),
    };
  }

  Attachment copyWith({
    String? id,
    String? taskId,
    String? name,
    String? mime,
    String? digest,
    Uint8List? payload,
  }) => Attachment(
    id: id ?? this.id,
    taskId: taskId ?? this.taskId,
    name: name ?? this.name,
    mime: mime ?? this.mime,
    digest: digest ?? this.digest,
    payload: payload ?? this.payload,
  );
  Attachment copyWithCompanion(AttachmentsCompanion data) {
    return Attachment(
      id: data.id.present ? data.id.value : this.id,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      name: data.name.present ? data.name.value : this.name,
      mime: data.mime.present ? data.mime.value : this.mime,
      digest: data.digest.present ? data.digest.value : this.digest,
      payload: data.payload.present ? data.payload.value : this.payload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Attachment(')
          ..write('id: $id, ')
          ..write('taskId: $taskId, ')
          ..write('name: $name, ')
          ..write('mime: $mime, ')
          ..write('digest: $digest, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    taskId,
    name,
    mime,
    digest,
    $driftBlobEquality.hash(payload),
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Attachment &&
          other.id == this.id &&
          other.taskId == this.taskId &&
          other.name == this.name &&
          other.mime == this.mime &&
          other.digest == this.digest &&
          $driftBlobEquality.equals(other.payload, this.payload));
}

class AttachmentsCompanion extends UpdateCompanion<Attachment> {
  final Value<String> id;
  final Value<String> taskId;
  final Value<String> name;
  final Value<String> mime;
  final Value<String> digest;
  final Value<Uint8List> payload;
  final Value<int> rowid;
  const AttachmentsCompanion({
    this.id = const Value.absent(),
    this.taskId = const Value.absent(),
    this.name = const Value.absent(),
    this.mime = const Value.absent(),
    this.digest = const Value.absent(),
    this.payload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AttachmentsCompanion.insert({
    required String id,
    required String taskId,
    required String name,
    required String mime,
    required String digest,
    required Uint8List payload,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       taskId = Value(taskId),
       name = Value(name),
       mime = Value(mime),
       digest = Value(digest),
       payload = Value(payload);
  static Insertable<Attachment> custom({
    Expression<String>? id,
    Expression<String>? taskId,
    Expression<String>? name,
    Expression<String>? mime,
    Expression<String>? digest,
    Expression<Uint8List>? payload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (taskId != null) 'task_id': taskId,
      if (name != null) 'name': name,
      if (mime != null) 'mime': mime,
      if (digest != null) 'digest': digest,
      if (payload != null) 'payload': payload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AttachmentsCompanion copyWith({
    Value<String>? id,
    Value<String>? taskId,
    Value<String>? name,
    Value<String>? mime,
    Value<String>? digest,
    Value<Uint8List>? payload,
    Value<int>? rowid,
  }) {
    return AttachmentsCompanion(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      name: name ?? this.name,
      mime: mime ?? this.mime,
      digest: digest ?? this.digest,
      payload: payload ?? this.payload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (mime.present) {
      map['mime'] = Variable<String>(mime.value);
    }
    if (digest.present) {
      map['digest'] = Variable<String>(digest.value);
    }
    if (payload.present) {
      map['payload'] = Variable<Uint8List>(payload.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AttachmentsCompanion(')
          ..write('id: $id, ')
          ..write('taskId: $taskId, ')
          ..write('name: $name, ')
          ..write('mime: $mime, ')
          ..write('digest: $digest, ')
          ..write('payload: $payload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class TaskTimers extends Table with TableInfo<TaskTimers, TaskTimer> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  TaskTimers(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL PRIMARY KEY REFERENCES tasks(id)ON DELETE CASCADE',
  );
  static const VerificationMeta _minutesMeta = const VerificationMeta(
    'minutes',
  );
  late final GeneratedColumn<int> minutes = GeneratedColumn<int>(
    'minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (minutes BETWEEN 1 AND 1440)',
  );
  @override
  List<GeneratedColumn> get $columns => [taskId, minutes];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'task_timers';
  @override
  VerificationContext validateIntegrity(
    Insertable<TaskTimer> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('minutes')) {
      context.handle(
        _minutesMeta,
        minutes.isAcceptableOrUnknown(data['minutes']!, _minutesMeta),
      );
    } else if (isInserting) {
      context.missing(_minutesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {taskId};
  @override
  TaskTimer map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TaskTimer(
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      )!,
      minutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minutes'],
      )!,
    );
  }

  @override
  TaskTimers createAlias(String alias) {
    return TaskTimers(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class TaskTimer extends DataClass implements Insertable<TaskTimer> {
  final String taskId;
  final int minutes;
  const TaskTimer({required this.taskId, required this.minutes});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['task_id'] = Variable<String>(taskId);
    map['minutes'] = Variable<int>(minutes);
    return map;
  }

  TaskTimersCompanion toCompanion(bool nullToAbsent) {
    return TaskTimersCompanion(taskId: Value(taskId), minutes: Value(minutes));
  }

  factory TaskTimer.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TaskTimer(
      taskId: serializer.fromJson<String>(json['task_id']),
      minutes: serializer.fromJson<int>(json['minutes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'task_id': serializer.toJson<String>(taskId),
      'minutes': serializer.toJson<int>(minutes),
    };
  }

  TaskTimer copyWith({String? taskId, int? minutes}) => TaskTimer(
    taskId: taskId ?? this.taskId,
    minutes: minutes ?? this.minutes,
  );
  TaskTimer copyWithCompanion(TaskTimersCompanion data) {
    return TaskTimer(
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      minutes: data.minutes.present ? data.minutes.value : this.minutes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TaskTimer(')
          ..write('taskId: $taskId, ')
          ..write('minutes: $minutes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(taskId, minutes);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TaskTimer &&
          other.taskId == this.taskId &&
          other.minutes == this.minutes);
}

class TaskTimersCompanion extends UpdateCompanion<TaskTimer> {
  final Value<String> taskId;
  final Value<int> minutes;
  final Value<int> rowid;
  const TaskTimersCompanion({
    this.taskId = const Value.absent(),
    this.minutes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TaskTimersCompanion.insert({
    required String taskId,
    required int minutes,
    this.rowid = const Value.absent(),
  }) : taskId = Value(taskId),
       minutes = Value(minutes);
  static Insertable<TaskTimer> custom({
    Expression<String>? taskId,
    Expression<int>? minutes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (taskId != null) 'task_id': taskId,
      if (minutes != null) 'minutes': minutes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TaskTimersCompanion copyWith({
    Value<String>? taskId,
    Value<int>? minutes,
    Value<int>? rowid,
  }) {
    return TaskTimersCompanion(
      taskId: taskId ?? this.taskId,
      minutes: minutes ?? this.minutes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (minutes.present) {
      map['minutes'] = Variable<int>(minutes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TaskTimersCompanion(')
          ..write('taskId: $taskId, ')
          ..write('minutes: $minutes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class TaskEstimates extends Table with TableInfo<TaskEstimates, TaskEstimate> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  TaskEstimates(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL PRIMARY KEY REFERENCES tasks(id)ON DELETE CASCADE',
  );
  static const VerificationMeta _minutesMeta = const VerificationMeta(
    'minutes',
  );
  late final GeneratedColumn<int> minutes = GeneratedColumn<int>(
    'minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (minutes BETWEEN 1 AND 1440)',
  );
  @override
  List<GeneratedColumn> get $columns => [taskId, minutes];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'task_estimates';
  @override
  VerificationContext validateIntegrity(
    Insertable<TaskEstimate> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('minutes')) {
      context.handle(
        _minutesMeta,
        minutes.isAcceptableOrUnknown(data['minutes']!, _minutesMeta),
      );
    } else if (isInserting) {
      context.missing(_minutesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {taskId};
  @override
  TaskEstimate map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TaskEstimate(
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      )!,
      minutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minutes'],
      )!,
    );
  }

  @override
  TaskEstimates createAlias(String alias) {
    return TaskEstimates(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class TaskEstimate extends DataClass implements Insertable<TaskEstimate> {
  final String taskId;
  final int minutes;
  const TaskEstimate({required this.taskId, required this.minutes});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['task_id'] = Variable<String>(taskId);
    map['minutes'] = Variable<int>(minutes);
    return map;
  }

  TaskEstimatesCompanion toCompanion(bool nullToAbsent) {
    return TaskEstimatesCompanion(
      taskId: Value(taskId),
      minutes: Value(minutes),
    );
  }

  factory TaskEstimate.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TaskEstimate(
      taskId: serializer.fromJson<String>(json['task_id']),
      minutes: serializer.fromJson<int>(json['minutes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'task_id': serializer.toJson<String>(taskId),
      'minutes': serializer.toJson<int>(minutes),
    };
  }

  TaskEstimate copyWith({String? taskId, int? minutes}) => TaskEstimate(
    taskId: taskId ?? this.taskId,
    minutes: minutes ?? this.minutes,
  );
  TaskEstimate copyWithCompanion(TaskEstimatesCompanion data) {
    return TaskEstimate(
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      minutes: data.minutes.present ? data.minutes.value : this.minutes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TaskEstimate(')
          ..write('taskId: $taskId, ')
          ..write('minutes: $minutes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(taskId, minutes);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TaskEstimate &&
          other.taskId == this.taskId &&
          other.minutes == this.minutes);
}

class TaskEstimatesCompanion extends UpdateCompanion<TaskEstimate> {
  final Value<String> taskId;
  final Value<int> minutes;
  final Value<int> rowid;
  const TaskEstimatesCompanion({
    this.taskId = const Value.absent(),
    this.minutes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TaskEstimatesCompanion.insert({
    required String taskId,
    required int minutes,
    this.rowid = const Value.absent(),
  }) : taskId = Value(taskId),
       minutes = Value(minutes);
  static Insertable<TaskEstimate> custom({
    Expression<String>? taskId,
    Expression<int>? minutes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (taskId != null) 'task_id': taskId,
      if (minutes != null) 'minutes': minutes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TaskEstimatesCompanion copyWith({
    Value<String>? taskId,
    Value<int>? minutes,
    Value<int>? rowid,
  }) {
    return TaskEstimatesCompanion(
      taskId: taskId ?? this.taskId,
      minutes: minutes ?? this.minutes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (minutes.present) {
      map['minutes'] = Variable<int>(minutes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TaskEstimatesCompanion(')
          ..write('taskId: $taskId, ')
          ..write('minutes: $minutes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalCompletions extends Table
    with TableInfo<LocalCompletions, LocalCompletion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalCompletions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL PRIMARY KEY REFERENCES tasks(id)ON DELETE CASCADE',
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [taskId, day];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_completions';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalCompletion> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {taskId};
  @override
  LocalCompletion map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalCompletion(
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
    );
  }

  @override
  LocalCompletions createAlias(String alias) {
    return LocalCompletions(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class LocalCompletion extends DataClass implements Insertable<LocalCompletion> {
  final String taskId;
  final String day;
  const LocalCompletion({required this.taskId, required this.day});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['task_id'] = Variable<String>(taskId);
    map['day'] = Variable<String>(day);
    return map;
  }

  LocalCompletionsCompanion toCompanion(bool nullToAbsent) {
    return LocalCompletionsCompanion(taskId: Value(taskId), day: Value(day));
  }

  factory LocalCompletion.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalCompletion(
      taskId: serializer.fromJson<String>(json['task_id']),
      day: serializer.fromJson<String>(json['day']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'task_id': serializer.toJson<String>(taskId),
      'day': serializer.toJson<String>(day),
    };
  }

  LocalCompletion copyWith({String? taskId, String? day}) =>
      LocalCompletion(taskId: taskId ?? this.taskId, day: day ?? this.day);
  LocalCompletion copyWithCompanion(LocalCompletionsCompanion data) {
    return LocalCompletion(
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      day: data.day.present ? data.day.value : this.day,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalCompletion(')
          ..write('taskId: $taskId, ')
          ..write('day: $day')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(taskId, day);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalCompletion &&
          other.taskId == this.taskId &&
          other.day == this.day);
}

class LocalCompletionsCompanion extends UpdateCompanion<LocalCompletion> {
  final Value<String> taskId;
  final Value<String> day;
  final Value<int> rowid;
  const LocalCompletionsCompanion({
    this.taskId = const Value.absent(),
    this.day = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalCompletionsCompanion.insert({
    required String taskId,
    required String day,
    this.rowid = const Value.absent(),
  }) : taskId = Value(taskId),
       day = Value(day);
  static Insertable<LocalCompletion> custom({
    Expression<String>? taskId,
    Expression<String>? day,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (taskId != null) 'task_id': taskId,
      if (day != null) 'day': day,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalCompletionsCompanion copyWith({
    Value<String>? taskId,
    Value<String>? day,
    Value<int>? rowid,
  }) {
    return LocalCompletionsCompanion(
      taskId: taskId ?? this.taskId,
      day: day ?? this.day,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalCompletionsCompanion(')
          ..write('taskId: $taskId, ')
          ..write('day: $day, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$WorkspaceDatabase extends GeneratedDatabase {
  _$WorkspaceDatabase(QueryExecutor e) : super(e);
  late final LocalIdentity localIdentity = LocalIdentity(this);
  late final ListGroups listGroups = ListGroups(this);
  late final TaskLists taskLists = TaskLists(this);
  late final AppearanceSettings appearanceSettings = AppearanceSettings(this);
  late final Tasks tasks = Tasks(this);
  late final Index tasksByList = Index(
    'tasks_by_list',
    'CREATE INDEX tasks_by_list ON tasks (list_id, deleted, completed, position)',
  );
  late final Index tasksByPlanPage = Index(
    'tasks_by_plan_page',
    'CREATE INDEX tasks_by_plan_page ON tasks (deleted, completed, created_at DESC, position, id) WHERE due_day IS NOT NULL',
  );
  late final Index tasksByPage = Index(
    'tasks_by_page',
    'CREATE INDEX tasks_by_page ON tasks (deleted, completed, created_at DESC, position, id)',
  );
  late final Index tasksByDayPage = Index(
    'tasks_by_day_page',
    'CREATE INDEX tasks_by_day_page ON tasks (deleted, my_day, completed, created_at DESC, position, id) WHERE my_day IS NOT NULL',
  );
  late final Index importantTasksByPage = Index(
    'important_tasks_by_page',
    'CREATE INDEX important_tasks_by_page ON tasks (deleted, completed, created_at DESC, position, id) WHERE important',
  );
  late final Index tasksByOverview = Index(
    'tasks_by_overview',
    'CREATE INDEX tasks_by_overview ON tasks (list_id, deleted, completed, created_at DESC, position, id, important, my_day, due_day) WHERE NOT paused_copy',
  );
  late final Index tasksWithReminder = Index(
    'tasks_with_reminder',
    'CREATE INDEX tasks_with_reminder ON tasks (reminder) WHERE reminder IS NOT NULL',
  );
  late final SyncOperations syncOperations = SyncOperations(this);
  late final Index operationsByEntity = Index(
    'operations_by_entity',
    'CREATE INDEX operations_by_entity ON sync_operations (entity_type, entity_id)',
  );
  late final TaskSteps taskSteps = TaskSteps(this);
  late final Index stepsByTask = Index(
    'steps_by_task',
    'CREATE INDEX steps_by_task ON task_steps (task_id, deleted)',
  );
  late final QuickDrafts quickDrafts = QuickDrafts(this);
  late final DiskLink diskLink = DiskLink(this);
  late final Attachments attachments = Attachments(this);
  late final TaskTimers taskTimers = TaskTimers(this);
  late final TaskEstimates taskEstimates = TaskEstimates(this);
  late final LocalCompletions localCompletions = LocalCompletions(this);
  late final Index completionsByDay = Index(
    'completions_by_day',
    'CREATE INDEX completions_by_day ON local_completions (day)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    localIdentity,
    listGroups,
    taskLists,
    appearanceSettings,
    tasks,
    tasksByList,
    tasksByPlanPage,
    tasksByPage,
    tasksByDayPage,
    importantTasksByPage,
    tasksByOverview,
    tasksWithReminder,
    syncOperations,
    operationsByEntity,
    taskSteps,
    stepsByTask,
    quickDrafts,
    diskLink,
    attachments,
    taskTimers,
    taskEstimates,
    localCompletions,
    completionsByDay,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'task_lists',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('appearance_settings', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'tasks',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('attachments', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'tasks',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('task_timers', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'tasks',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('task_estimates', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'tasks',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('local_completions', kind: UpdateKind.delete)],
    ),
  ]);
}
