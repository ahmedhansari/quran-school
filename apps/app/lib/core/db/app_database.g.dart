// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $LocalMetaEntriesTable extends LocalMetaEntries
    with TableInfo<$LocalMetaEntriesTable, LocalMetaEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalMetaEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_meta_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalMetaEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  LocalMetaEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalMetaEntry(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LocalMetaEntriesTable createAlias(String alias) {
    return $LocalMetaEntriesTable(attachedDatabase, alias);
  }
}

class LocalMetaEntry extends DataClass implements Insertable<LocalMetaEntry> {
  final String key;
  final String value;
  final DateTime updatedAt;
  const LocalMetaEntry({
    required this.key,
    required this.value,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LocalMetaEntriesCompanion toCompanion(bool nullToAbsent) {
    return LocalMetaEntriesCompanion(
      key: Value(key),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalMetaEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalMetaEntry(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LocalMetaEntry copyWith({String? key, String? value, DateTime? updatedAt}) =>
      LocalMetaEntry(
        key: key ?? this.key,
        value: value ?? this.value,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  LocalMetaEntry copyWithCompanion(LocalMetaEntriesCompanion data) {
    return LocalMetaEntry(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalMetaEntry(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalMetaEntry &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class LocalMetaEntriesCompanion extends UpdateCompanion<LocalMetaEntry> {
  final Value<String> key;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const LocalMetaEntriesCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalMetaEntriesCompanion.insert({
    required String key,
    required String value,
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<LocalMetaEntry> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalMetaEntriesCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return LocalMetaEntriesCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalMetaEntriesCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HalaqatTable extends Halaqat with TableInfo<$HalaqatTable, HalaqatData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HalaqatTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scheduleMeta = const VerificationMeta(
    'schedule',
  );
  @override
  late final GeneratedColumn<String> schedule = GeneratedColumn<String>(
    'schedule',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, schedule];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'halaqat';
  @override
  VerificationContext validateIntegrity(
    Insertable<HalaqatData> instance, {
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
    if (data.containsKey('schedule')) {
      context.handle(
        _scheduleMeta,
        schedule.isAcceptableOrUnknown(data['schedule']!, _scheduleMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HalaqatData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HalaqatData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      schedule: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}schedule'],
      )!,
    );
  }

  @override
  $HalaqatTable createAlias(String alias) {
    return $HalaqatTable(attachedDatabase, alias);
  }
}

class HalaqatData extends DataClass implements Insertable<HalaqatData> {
  final String id;
  final String name;

  /// JSON: `[{day, slot, start_time}]`, the sessions of the week.
  final String schedule;
  const HalaqatData({
    required this.id,
    required this.name,
    required this.schedule,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['schedule'] = Variable<String>(schedule);
    return map;
  }

  HalaqatCompanion toCompanion(bool nullToAbsent) {
    return HalaqatCompanion(
      id: Value(id),
      name: Value(name),
      schedule: Value(schedule),
    );
  }

  factory HalaqatData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HalaqatData(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      schedule: serializer.fromJson<String>(json['schedule']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'schedule': serializer.toJson<String>(schedule),
    };
  }

  HalaqatData copyWith({String? id, String? name, String? schedule}) =>
      HalaqatData(
        id: id ?? this.id,
        name: name ?? this.name,
        schedule: schedule ?? this.schedule,
      );
  HalaqatData copyWithCompanion(HalaqatCompanion data) {
    return HalaqatData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      schedule: data.schedule.present ? data.schedule.value : this.schedule,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HalaqatData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('schedule: $schedule')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, schedule);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HalaqatData &&
          other.id == this.id &&
          other.name == this.name &&
          other.schedule == this.schedule);
}

class HalaqatCompanion extends UpdateCompanion<HalaqatData> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> schedule;
  final Value<int> rowid;
  const HalaqatCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.schedule = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HalaqatCompanion.insert({
    required String id,
    required String name,
    this.schedule = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<HalaqatData> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? schedule,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (schedule != null) 'schedule': schedule,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HalaqatCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? schedule,
    Value<int>? rowid,
  }) {
    return HalaqatCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      schedule: schedule ?? this.schedule,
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
    if (schedule.present) {
      map['schedule'] = Variable<String>(schedule.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HalaqatCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('schedule: $schedule, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StudentsTable extends Students with TableInfo<$StudentsTable, Student> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StudentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _globalStudentIdMeta = const VerificationMeta(
    'globalStudentId',
  );
  @override
  late final GeneratedColumn<String> globalStudentId = GeneratedColumn<String>(
    'global_student_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fullNameMeta = const VerificationMeta(
    'fullName',
  );
  @override
  late final GeneratedColumn<String> fullName = GeneratedColumn<String>(
    'full_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _genderMeta = const VerificationMeta('gender');
  @override
  late final GeneratedColumn<String> gender = GeneratedColumn<String>(
    'gender',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _birthDateMeta = const VerificationMeta(
    'birthDate',
  );
  @override
  late final GeneratedColumn<String> birthDate = GeneratedColumn<String>(
    'birth_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    globalStudentId,
    fullName,
    gender,
    birthDate,
    status,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'students';
  @override
  VerificationContext validateIntegrity(
    Insertable<Student> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('global_student_id')) {
      context.handle(
        _globalStudentIdMeta,
        globalStudentId.isAcceptableOrUnknown(
          data['global_student_id']!,
          _globalStudentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_globalStudentIdMeta);
    }
    if (data.containsKey('full_name')) {
      context.handle(
        _fullNameMeta,
        fullName.isAcceptableOrUnknown(data['full_name']!, _fullNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fullNameMeta);
    }
    if (data.containsKey('gender')) {
      context.handle(
        _genderMeta,
        gender.isAcceptableOrUnknown(data['gender']!, _genderMeta),
      );
    } else if (isInserting) {
      context.missing(_genderMeta);
    }
    if (data.containsKey('birth_date')) {
      context.handle(
        _birthDateMeta,
        birthDate.isAcceptableOrUnknown(data['birth_date']!, _birthDateMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Student map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Student(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      globalStudentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}global_student_id'],
      )!,
      fullName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}full_name'],
      )!,
      gender: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gender'],
      )!,
      birthDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}birth_date'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
    );
  }

  @override
  $StudentsTable createAlias(String alias) {
    return $StudentsTable(attachedDatabase, alias);
  }
}

class Student extends DataClass implements Insertable<Student> {
  final String id;
  final String globalStudentId;
  final String fullName;
  final String gender;
  final String? birthDate;
  final String status;
  const Student({
    required this.id,
    required this.globalStudentId,
    required this.fullName,
    required this.gender,
    this.birthDate,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['global_student_id'] = Variable<String>(globalStudentId);
    map['full_name'] = Variable<String>(fullName);
    map['gender'] = Variable<String>(gender);
    if (!nullToAbsent || birthDate != null) {
      map['birth_date'] = Variable<String>(birthDate);
    }
    map['status'] = Variable<String>(status);
    return map;
  }

  StudentsCompanion toCompanion(bool nullToAbsent) {
    return StudentsCompanion(
      id: Value(id),
      globalStudentId: Value(globalStudentId),
      fullName: Value(fullName),
      gender: Value(gender),
      birthDate: birthDate == null && nullToAbsent
          ? const Value.absent()
          : Value(birthDate),
      status: Value(status),
    );
  }

  factory Student.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Student(
      id: serializer.fromJson<String>(json['id']),
      globalStudentId: serializer.fromJson<String>(json['globalStudentId']),
      fullName: serializer.fromJson<String>(json['fullName']),
      gender: serializer.fromJson<String>(json['gender']),
      birthDate: serializer.fromJson<String?>(json['birthDate']),
      status: serializer.fromJson<String>(json['status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'globalStudentId': serializer.toJson<String>(globalStudentId),
      'fullName': serializer.toJson<String>(fullName),
      'gender': serializer.toJson<String>(gender),
      'birthDate': serializer.toJson<String?>(birthDate),
      'status': serializer.toJson<String>(status),
    };
  }

  Student copyWith({
    String? id,
    String? globalStudentId,
    String? fullName,
    String? gender,
    Value<String?> birthDate = const Value.absent(),
    String? status,
  }) => Student(
    id: id ?? this.id,
    globalStudentId: globalStudentId ?? this.globalStudentId,
    fullName: fullName ?? this.fullName,
    gender: gender ?? this.gender,
    birthDate: birthDate.present ? birthDate.value : this.birthDate,
    status: status ?? this.status,
  );
  Student copyWithCompanion(StudentsCompanion data) {
    return Student(
      id: data.id.present ? data.id.value : this.id,
      globalStudentId: data.globalStudentId.present
          ? data.globalStudentId.value
          : this.globalStudentId,
      fullName: data.fullName.present ? data.fullName.value : this.fullName,
      gender: data.gender.present ? data.gender.value : this.gender,
      birthDate: data.birthDate.present ? data.birthDate.value : this.birthDate,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Student(')
          ..write('id: $id, ')
          ..write('globalStudentId: $globalStudentId, ')
          ..write('fullName: $fullName, ')
          ..write('gender: $gender, ')
          ..write('birthDate: $birthDate, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, globalStudentId, fullName, gender, birthDate, status);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Student &&
          other.id == this.id &&
          other.globalStudentId == this.globalStudentId &&
          other.fullName == this.fullName &&
          other.gender == this.gender &&
          other.birthDate == this.birthDate &&
          other.status == this.status);
}

class StudentsCompanion extends UpdateCompanion<Student> {
  final Value<String> id;
  final Value<String> globalStudentId;
  final Value<String> fullName;
  final Value<String> gender;
  final Value<String?> birthDate;
  final Value<String> status;
  final Value<int> rowid;
  const StudentsCompanion({
    this.id = const Value.absent(),
    this.globalStudentId = const Value.absent(),
    this.fullName = const Value.absent(),
    this.gender = const Value.absent(),
    this.birthDate = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StudentsCompanion.insert({
    required String id,
    required String globalStudentId,
    required String fullName,
    required String gender,
    this.birthDate = const Value.absent(),
    required String status,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       globalStudentId = Value(globalStudentId),
       fullName = Value(fullName),
       gender = Value(gender),
       status = Value(status);
  static Insertable<Student> custom({
    Expression<String>? id,
    Expression<String>? globalStudentId,
    Expression<String>? fullName,
    Expression<String>? gender,
    Expression<String>? birthDate,
    Expression<String>? status,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (globalStudentId != null) 'global_student_id': globalStudentId,
      if (fullName != null) 'full_name': fullName,
      if (gender != null) 'gender': gender,
      if (birthDate != null) 'birth_date': birthDate,
      if (status != null) 'status': status,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StudentsCompanion copyWith({
    Value<String>? id,
    Value<String>? globalStudentId,
    Value<String>? fullName,
    Value<String>? gender,
    Value<String?>? birthDate,
    Value<String>? status,
    Value<int>? rowid,
  }) {
    return StudentsCompanion(
      id: id ?? this.id,
      globalStudentId: globalStudentId ?? this.globalStudentId,
      fullName: fullName ?? this.fullName,
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      status: status ?? this.status,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (globalStudentId.present) {
      map['global_student_id'] = Variable<String>(globalStudentId.value);
    }
    if (fullName.present) {
      map['full_name'] = Variable<String>(fullName.value);
    }
    if (gender.present) {
      map['gender'] = Variable<String>(gender.value);
    }
    if (birthDate.present) {
      map['birth_date'] = Variable<String>(birthDate.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StudentsCompanion(')
          ..write('id: $id, ')
          ..write('globalStudentId: $globalStudentId, ')
          ..write('fullName: $fullName, ')
          ..write('gender: $gender, ')
          ..write('birthDate: $birthDate, ')
          ..write('status: $status, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EnrollmentsTable extends Enrollments
    with TableInfo<$EnrollmentsTable, Enrollment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EnrollmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _studentIdMeta = const VerificationMeta(
    'studentId',
  );
  @override
  late final GeneratedColumn<String> studentId = GeneratedColumn<String>(
    'student_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _halaqaIdMeta = const VerificationMeta(
    'halaqaId',
  );
  @override
  late final GeneratedColumn<String> halaqaId = GeneratedColumn<String>(
    'halaqa_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fromDateMeta = const VerificationMeta(
    'fromDate',
  );
  @override
  late final GeneratedColumn<String> fromDate = GeneratedColumn<String>(
    'from_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toDateMeta = const VerificationMeta('toDate');
  @override
  late final GeneratedColumn<String> toDate = GeneratedColumn<String>(
    'to_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    studentId,
    halaqaId,
    fromDate,
    toDate,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'enrollments';
  @override
  VerificationContext validateIntegrity(
    Insertable<Enrollment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('student_id')) {
      context.handle(
        _studentIdMeta,
        studentId.isAcceptableOrUnknown(data['student_id']!, _studentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_studentIdMeta);
    }
    if (data.containsKey('halaqa_id')) {
      context.handle(
        _halaqaIdMeta,
        halaqaId.isAcceptableOrUnknown(data['halaqa_id']!, _halaqaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_halaqaIdMeta);
    }
    if (data.containsKey('from_date')) {
      context.handle(
        _fromDateMeta,
        fromDate.isAcceptableOrUnknown(data['from_date']!, _fromDateMeta),
      );
    } else if (isInserting) {
      context.missing(_fromDateMeta);
    }
    if (data.containsKey('to_date')) {
      context.handle(
        _toDateMeta,
        toDate.isAcceptableOrUnknown(data['to_date']!, _toDateMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Enrollment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Enrollment(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      studentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}student_id'],
      )!,
      halaqaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}halaqa_id'],
      )!,
      fromDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}from_date'],
      )!,
      toDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}to_date'],
      ),
    );
  }

  @override
  $EnrollmentsTable createAlias(String alias) {
    return $EnrollmentsTable(attachedDatabase, alias);
  }
}

class Enrollment extends DataClass implements Insertable<Enrollment> {
  final String id;
  final String studentId;
  final String halaqaId;
  final String fromDate;
  final String? toDate;
  const Enrollment({
    required this.id,
    required this.studentId,
    required this.halaqaId,
    required this.fromDate,
    this.toDate,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['student_id'] = Variable<String>(studentId);
    map['halaqa_id'] = Variable<String>(halaqaId);
    map['from_date'] = Variable<String>(fromDate);
    if (!nullToAbsent || toDate != null) {
      map['to_date'] = Variable<String>(toDate);
    }
    return map;
  }

  EnrollmentsCompanion toCompanion(bool nullToAbsent) {
    return EnrollmentsCompanion(
      id: Value(id),
      studentId: Value(studentId),
      halaqaId: Value(halaqaId),
      fromDate: Value(fromDate),
      toDate: toDate == null && nullToAbsent
          ? const Value.absent()
          : Value(toDate),
    );
  }

  factory Enrollment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Enrollment(
      id: serializer.fromJson<String>(json['id']),
      studentId: serializer.fromJson<String>(json['studentId']),
      halaqaId: serializer.fromJson<String>(json['halaqaId']),
      fromDate: serializer.fromJson<String>(json['fromDate']),
      toDate: serializer.fromJson<String?>(json['toDate']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'studentId': serializer.toJson<String>(studentId),
      'halaqaId': serializer.toJson<String>(halaqaId),
      'fromDate': serializer.toJson<String>(fromDate),
      'toDate': serializer.toJson<String?>(toDate),
    };
  }

  Enrollment copyWith({
    String? id,
    String? studentId,
    String? halaqaId,
    String? fromDate,
    Value<String?> toDate = const Value.absent(),
  }) => Enrollment(
    id: id ?? this.id,
    studentId: studentId ?? this.studentId,
    halaqaId: halaqaId ?? this.halaqaId,
    fromDate: fromDate ?? this.fromDate,
    toDate: toDate.present ? toDate.value : this.toDate,
  );
  Enrollment copyWithCompanion(EnrollmentsCompanion data) {
    return Enrollment(
      id: data.id.present ? data.id.value : this.id,
      studentId: data.studentId.present ? data.studentId.value : this.studentId,
      halaqaId: data.halaqaId.present ? data.halaqaId.value : this.halaqaId,
      fromDate: data.fromDate.present ? data.fromDate.value : this.fromDate,
      toDate: data.toDate.present ? data.toDate.value : this.toDate,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Enrollment(')
          ..write('id: $id, ')
          ..write('studentId: $studentId, ')
          ..write('halaqaId: $halaqaId, ')
          ..write('fromDate: $fromDate, ')
          ..write('toDate: $toDate')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, studentId, halaqaId, fromDate, toDate);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Enrollment &&
          other.id == this.id &&
          other.studentId == this.studentId &&
          other.halaqaId == this.halaqaId &&
          other.fromDate == this.fromDate &&
          other.toDate == this.toDate);
}

class EnrollmentsCompanion extends UpdateCompanion<Enrollment> {
  final Value<String> id;
  final Value<String> studentId;
  final Value<String> halaqaId;
  final Value<String> fromDate;
  final Value<String?> toDate;
  final Value<int> rowid;
  const EnrollmentsCompanion({
    this.id = const Value.absent(),
    this.studentId = const Value.absent(),
    this.halaqaId = const Value.absent(),
    this.fromDate = const Value.absent(),
    this.toDate = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EnrollmentsCompanion.insert({
    required String id,
    required String studentId,
    required String halaqaId,
    required String fromDate,
    this.toDate = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       studentId = Value(studentId),
       halaqaId = Value(halaqaId),
       fromDate = Value(fromDate);
  static Insertable<Enrollment> custom({
    Expression<String>? id,
    Expression<String>? studentId,
    Expression<String>? halaqaId,
    Expression<String>? fromDate,
    Expression<String>? toDate,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (studentId != null) 'student_id': studentId,
      if (halaqaId != null) 'halaqa_id': halaqaId,
      if (fromDate != null) 'from_date': fromDate,
      if (toDate != null) 'to_date': toDate,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EnrollmentsCompanion copyWith({
    Value<String>? id,
    Value<String>? studentId,
    Value<String>? halaqaId,
    Value<String>? fromDate,
    Value<String?>? toDate,
    Value<int>? rowid,
  }) {
    return EnrollmentsCompanion(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      halaqaId: halaqaId ?? this.halaqaId,
      fromDate: fromDate ?? this.fromDate,
      toDate: toDate ?? this.toDate,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (studentId.present) {
      map['student_id'] = Variable<String>(studentId.value);
    }
    if (halaqaId.present) {
      map['halaqa_id'] = Variable<String>(halaqaId.value);
    }
    if (fromDate.present) {
      map['from_date'] = Variable<String>(fromDate.value);
    }
    if (toDate.present) {
      map['to_date'] = Variable<String>(toDate.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EnrollmentsCompanion(')
          ..write('id: $id, ')
          ..write('studentId: $studentId, ')
          ..write('halaqaId: $halaqaId, ')
          ..write('fromDate: $fromDate, ')
          ..write('toDate: $toDate, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlansTable extends Plans with TableInfo<$PlansTable, Plan> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlansTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _studentIdMeta = const VerificationMeta(
    'studentId',
  );
  @override
  late final GeneratedColumn<String> studentId = GeneratedColumn<String>(
    'student_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _directionMeta = const VerificationMeta(
    'direction',
  );
  @override
  late final GeneratedColumn<String> direction = GeneratedColumn<String>(
    'direction',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startSurahMeta = const VerificationMeta(
    'startSurah',
  );
  @override
  late final GeneratedColumn<int> startSurah = GeneratedColumn<int>(
    'start_surah',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startAyahMeta = const VerificationMeta(
    'startAyah',
  );
  @override
  late final GeneratedColumn<int> startAyah = GeneratedColumn<int>(
    'start_ayah',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dailyNewAyahsMeta = const VerificationMeta(
    'dailyNewAyahs',
  );
  @override
  late final GeneratedColumn<double> dailyNewAyahs = GeneratedColumn<double>(
    'daily_new_ayahs',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dailyNewLinesMeta = const VerificationMeta(
    'dailyNewLines',
  );
  @override
  late final GeneratedColumn<double> dailyNewLines = GeneratedColumn<double>(
    'daily_new_lines',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dailyNewThumnsMeta = const VerificationMeta(
    'dailyNewThumns',
  );
  @override
  late final GeneratedColumn<double> dailyNewThumns = GeneratedColumn<double>(
    'daily_new_thumns',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _minorReviewPagesMeta = const VerificationMeta(
    'minorReviewPages',
  );
  @override
  late final GeneratedColumn<double> minorReviewPages = GeneratedColumn<double>(
    'minor_review_pages',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _majorReviewJuzMeta = const VerificationMeta(
    'majorReviewJuz',
  );
  @override
  late final GeneratedColumn<double> majorReviewJuz = GeneratedColumn<double>(
    'major_review_juz',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _majorReviewThumnsMeta = const VerificationMeta(
    'majorReviewThumns',
  );
  @override
  late final GeneratedColumn<double> majorReviewThumns =
      GeneratedColumn<double>(
        'major_review_thumns',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    studentId,
    direction,
    startSurah,
    startAyah,
    dailyNewAyahs,
    dailyNewLines,
    dailyNewThumns,
    minorReviewPages,
    majorReviewJuz,
    majorReviewThumns,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'plans';
  @override
  VerificationContext validateIntegrity(
    Insertable<Plan> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('student_id')) {
      context.handle(
        _studentIdMeta,
        studentId.isAcceptableOrUnknown(data['student_id']!, _studentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_studentIdMeta);
    }
    if (data.containsKey('direction')) {
      context.handle(
        _directionMeta,
        direction.isAcceptableOrUnknown(data['direction']!, _directionMeta),
      );
    } else if (isInserting) {
      context.missing(_directionMeta);
    }
    if (data.containsKey('start_surah')) {
      context.handle(
        _startSurahMeta,
        startSurah.isAcceptableOrUnknown(data['start_surah']!, _startSurahMeta),
      );
    } else if (isInserting) {
      context.missing(_startSurahMeta);
    }
    if (data.containsKey('start_ayah')) {
      context.handle(
        _startAyahMeta,
        startAyah.isAcceptableOrUnknown(data['start_ayah']!, _startAyahMeta),
      );
    } else if (isInserting) {
      context.missing(_startAyahMeta);
    }
    if (data.containsKey('daily_new_ayahs')) {
      context.handle(
        _dailyNewAyahsMeta,
        dailyNewAyahs.isAcceptableOrUnknown(
          data['daily_new_ayahs']!,
          _dailyNewAyahsMeta,
        ),
      );
    }
    if (data.containsKey('daily_new_lines')) {
      context.handle(
        _dailyNewLinesMeta,
        dailyNewLines.isAcceptableOrUnknown(
          data['daily_new_lines']!,
          _dailyNewLinesMeta,
        ),
      );
    }
    if (data.containsKey('daily_new_thumns')) {
      context.handle(
        _dailyNewThumnsMeta,
        dailyNewThumns.isAcceptableOrUnknown(
          data['daily_new_thumns']!,
          _dailyNewThumnsMeta,
        ),
      );
    }
    if (data.containsKey('minor_review_pages')) {
      context.handle(
        _minorReviewPagesMeta,
        minorReviewPages.isAcceptableOrUnknown(
          data['minor_review_pages']!,
          _minorReviewPagesMeta,
        ),
      );
    }
    if (data.containsKey('major_review_juz')) {
      context.handle(
        _majorReviewJuzMeta,
        majorReviewJuz.isAcceptableOrUnknown(
          data['major_review_juz']!,
          _majorReviewJuzMeta,
        ),
      );
    }
    if (data.containsKey('major_review_thumns')) {
      context.handle(
        _majorReviewThumnsMeta,
        majorReviewThumns.isAcceptableOrUnknown(
          data['major_review_thumns']!,
          _majorReviewThumnsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {studentId};
  @override
  Plan map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Plan(
      studentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}student_id'],
      )!,
      direction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}direction'],
      )!,
      startSurah: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_surah'],
      )!,
      startAyah: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_ayah'],
      )!,
      dailyNewAyahs: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}daily_new_ayahs'],
      ),
      dailyNewLines: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}daily_new_lines'],
      ),
      dailyNewThumns: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}daily_new_thumns'],
      ),
      minorReviewPages: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}minor_review_pages'],
      ),
      majorReviewJuz: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}major_review_juz'],
      ),
      majorReviewThumns: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}major_review_thumns'],
      ),
    );
  }

  @override
  $PlansTable createAlias(String alias) {
    return $PlansTable(attachedDatabase, alias);
  }
}

class Plan extends DataClass implements Insertable<Plan> {
  final String studentId;
  final String direction;
  final int startSurah;
  final int startAyah;
  final double? dailyNewAyahs;
  final double? dailyNewLines;
  final double? dailyNewThumns;
  final double? minorReviewPages;
  final double? majorReviewJuz;
  final double? majorReviewThumns;
  const Plan({
    required this.studentId,
    required this.direction,
    required this.startSurah,
    required this.startAyah,
    this.dailyNewAyahs,
    this.dailyNewLines,
    this.dailyNewThumns,
    this.minorReviewPages,
    this.majorReviewJuz,
    this.majorReviewThumns,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['student_id'] = Variable<String>(studentId);
    map['direction'] = Variable<String>(direction);
    map['start_surah'] = Variable<int>(startSurah);
    map['start_ayah'] = Variable<int>(startAyah);
    if (!nullToAbsent || dailyNewAyahs != null) {
      map['daily_new_ayahs'] = Variable<double>(dailyNewAyahs);
    }
    if (!nullToAbsent || dailyNewLines != null) {
      map['daily_new_lines'] = Variable<double>(dailyNewLines);
    }
    if (!nullToAbsent || dailyNewThumns != null) {
      map['daily_new_thumns'] = Variable<double>(dailyNewThumns);
    }
    if (!nullToAbsent || minorReviewPages != null) {
      map['minor_review_pages'] = Variable<double>(minorReviewPages);
    }
    if (!nullToAbsent || majorReviewJuz != null) {
      map['major_review_juz'] = Variable<double>(majorReviewJuz);
    }
    if (!nullToAbsent || majorReviewThumns != null) {
      map['major_review_thumns'] = Variable<double>(majorReviewThumns);
    }
    return map;
  }

  PlansCompanion toCompanion(bool nullToAbsent) {
    return PlansCompanion(
      studentId: Value(studentId),
      direction: Value(direction),
      startSurah: Value(startSurah),
      startAyah: Value(startAyah),
      dailyNewAyahs: dailyNewAyahs == null && nullToAbsent
          ? const Value.absent()
          : Value(dailyNewAyahs),
      dailyNewLines: dailyNewLines == null && nullToAbsent
          ? const Value.absent()
          : Value(dailyNewLines),
      dailyNewThumns: dailyNewThumns == null && nullToAbsent
          ? const Value.absent()
          : Value(dailyNewThumns),
      minorReviewPages: minorReviewPages == null && nullToAbsent
          ? const Value.absent()
          : Value(minorReviewPages),
      majorReviewJuz: majorReviewJuz == null && nullToAbsent
          ? const Value.absent()
          : Value(majorReviewJuz),
      majorReviewThumns: majorReviewThumns == null && nullToAbsent
          ? const Value.absent()
          : Value(majorReviewThumns),
    );
  }

  factory Plan.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Plan(
      studentId: serializer.fromJson<String>(json['studentId']),
      direction: serializer.fromJson<String>(json['direction']),
      startSurah: serializer.fromJson<int>(json['startSurah']),
      startAyah: serializer.fromJson<int>(json['startAyah']),
      dailyNewAyahs: serializer.fromJson<double?>(json['dailyNewAyahs']),
      dailyNewLines: serializer.fromJson<double?>(json['dailyNewLines']),
      dailyNewThumns: serializer.fromJson<double?>(json['dailyNewThumns']),
      minorReviewPages: serializer.fromJson<double?>(json['minorReviewPages']),
      majorReviewJuz: serializer.fromJson<double?>(json['majorReviewJuz']),
      majorReviewThumns: serializer.fromJson<double?>(
        json['majorReviewThumns'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'studentId': serializer.toJson<String>(studentId),
      'direction': serializer.toJson<String>(direction),
      'startSurah': serializer.toJson<int>(startSurah),
      'startAyah': serializer.toJson<int>(startAyah),
      'dailyNewAyahs': serializer.toJson<double?>(dailyNewAyahs),
      'dailyNewLines': serializer.toJson<double?>(dailyNewLines),
      'dailyNewThumns': serializer.toJson<double?>(dailyNewThumns),
      'minorReviewPages': serializer.toJson<double?>(minorReviewPages),
      'majorReviewJuz': serializer.toJson<double?>(majorReviewJuz),
      'majorReviewThumns': serializer.toJson<double?>(majorReviewThumns),
    };
  }

  Plan copyWith({
    String? studentId,
    String? direction,
    int? startSurah,
    int? startAyah,
    Value<double?> dailyNewAyahs = const Value.absent(),
    Value<double?> dailyNewLines = const Value.absent(),
    Value<double?> dailyNewThumns = const Value.absent(),
    Value<double?> minorReviewPages = const Value.absent(),
    Value<double?> majorReviewJuz = const Value.absent(),
    Value<double?> majorReviewThumns = const Value.absent(),
  }) => Plan(
    studentId: studentId ?? this.studentId,
    direction: direction ?? this.direction,
    startSurah: startSurah ?? this.startSurah,
    startAyah: startAyah ?? this.startAyah,
    dailyNewAyahs: dailyNewAyahs.present
        ? dailyNewAyahs.value
        : this.dailyNewAyahs,
    dailyNewLines: dailyNewLines.present
        ? dailyNewLines.value
        : this.dailyNewLines,
    dailyNewThumns: dailyNewThumns.present
        ? dailyNewThumns.value
        : this.dailyNewThumns,
    minorReviewPages: minorReviewPages.present
        ? minorReviewPages.value
        : this.minorReviewPages,
    majorReviewJuz: majorReviewJuz.present
        ? majorReviewJuz.value
        : this.majorReviewJuz,
    majorReviewThumns: majorReviewThumns.present
        ? majorReviewThumns.value
        : this.majorReviewThumns,
  );
  Plan copyWithCompanion(PlansCompanion data) {
    return Plan(
      studentId: data.studentId.present ? data.studentId.value : this.studentId,
      direction: data.direction.present ? data.direction.value : this.direction,
      startSurah: data.startSurah.present
          ? data.startSurah.value
          : this.startSurah,
      startAyah: data.startAyah.present ? data.startAyah.value : this.startAyah,
      dailyNewAyahs: data.dailyNewAyahs.present
          ? data.dailyNewAyahs.value
          : this.dailyNewAyahs,
      dailyNewLines: data.dailyNewLines.present
          ? data.dailyNewLines.value
          : this.dailyNewLines,
      dailyNewThumns: data.dailyNewThumns.present
          ? data.dailyNewThumns.value
          : this.dailyNewThumns,
      minorReviewPages: data.minorReviewPages.present
          ? data.minorReviewPages.value
          : this.minorReviewPages,
      majorReviewJuz: data.majorReviewJuz.present
          ? data.majorReviewJuz.value
          : this.majorReviewJuz,
      majorReviewThumns: data.majorReviewThumns.present
          ? data.majorReviewThumns.value
          : this.majorReviewThumns,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Plan(')
          ..write('studentId: $studentId, ')
          ..write('direction: $direction, ')
          ..write('startSurah: $startSurah, ')
          ..write('startAyah: $startAyah, ')
          ..write('dailyNewAyahs: $dailyNewAyahs, ')
          ..write('dailyNewLines: $dailyNewLines, ')
          ..write('dailyNewThumns: $dailyNewThumns, ')
          ..write('minorReviewPages: $minorReviewPages, ')
          ..write('majorReviewJuz: $majorReviewJuz, ')
          ..write('majorReviewThumns: $majorReviewThumns')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    studentId,
    direction,
    startSurah,
    startAyah,
    dailyNewAyahs,
    dailyNewLines,
    dailyNewThumns,
    minorReviewPages,
    majorReviewJuz,
    majorReviewThumns,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Plan &&
          other.studentId == this.studentId &&
          other.direction == this.direction &&
          other.startSurah == this.startSurah &&
          other.startAyah == this.startAyah &&
          other.dailyNewAyahs == this.dailyNewAyahs &&
          other.dailyNewLines == this.dailyNewLines &&
          other.dailyNewThumns == this.dailyNewThumns &&
          other.minorReviewPages == this.minorReviewPages &&
          other.majorReviewJuz == this.majorReviewJuz &&
          other.majorReviewThumns == this.majorReviewThumns);
}

class PlansCompanion extends UpdateCompanion<Plan> {
  final Value<String> studentId;
  final Value<String> direction;
  final Value<int> startSurah;
  final Value<int> startAyah;
  final Value<double?> dailyNewAyahs;
  final Value<double?> dailyNewLines;
  final Value<double?> dailyNewThumns;
  final Value<double?> minorReviewPages;
  final Value<double?> majorReviewJuz;
  final Value<double?> majorReviewThumns;
  final Value<int> rowid;
  const PlansCompanion({
    this.studentId = const Value.absent(),
    this.direction = const Value.absent(),
    this.startSurah = const Value.absent(),
    this.startAyah = const Value.absent(),
    this.dailyNewAyahs = const Value.absent(),
    this.dailyNewLines = const Value.absent(),
    this.dailyNewThumns = const Value.absent(),
    this.minorReviewPages = const Value.absent(),
    this.majorReviewJuz = const Value.absent(),
    this.majorReviewThumns = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlansCompanion.insert({
    required String studentId,
    required String direction,
    required int startSurah,
    required int startAyah,
    this.dailyNewAyahs = const Value.absent(),
    this.dailyNewLines = const Value.absent(),
    this.dailyNewThumns = const Value.absent(),
    this.minorReviewPages = const Value.absent(),
    this.majorReviewJuz = const Value.absent(),
    this.majorReviewThumns = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : studentId = Value(studentId),
       direction = Value(direction),
       startSurah = Value(startSurah),
       startAyah = Value(startAyah);
  static Insertable<Plan> custom({
    Expression<String>? studentId,
    Expression<String>? direction,
    Expression<int>? startSurah,
    Expression<int>? startAyah,
    Expression<double>? dailyNewAyahs,
    Expression<double>? dailyNewLines,
    Expression<double>? dailyNewThumns,
    Expression<double>? minorReviewPages,
    Expression<double>? majorReviewJuz,
    Expression<double>? majorReviewThumns,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (studentId != null) 'student_id': studentId,
      if (direction != null) 'direction': direction,
      if (startSurah != null) 'start_surah': startSurah,
      if (startAyah != null) 'start_ayah': startAyah,
      if (dailyNewAyahs != null) 'daily_new_ayahs': dailyNewAyahs,
      if (dailyNewLines != null) 'daily_new_lines': dailyNewLines,
      if (dailyNewThumns != null) 'daily_new_thumns': dailyNewThumns,
      if (minorReviewPages != null) 'minor_review_pages': minorReviewPages,
      if (majorReviewJuz != null) 'major_review_juz': majorReviewJuz,
      if (majorReviewThumns != null) 'major_review_thumns': majorReviewThumns,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlansCompanion copyWith({
    Value<String>? studentId,
    Value<String>? direction,
    Value<int>? startSurah,
    Value<int>? startAyah,
    Value<double?>? dailyNewAyahs,
    Value<double?>? dailyNewLines,
    Value<double?>? dailyNewThumns,
    Value<double?>? minorReviewPages,
    Value<double?>? majorReviewJuz,
    Value<double?>? majorReviewThumns,
    Value<int>? rowid,
  }) {
    return PlansCompanion(
      studentId: studentId ?? this.studentId,
      direction: direction ?? this.direction,
      startSurah: startSurah ?? this.startSurah,
      startAyah: startAyah ?? this.startAyah,
      dailyNewAyahs: dailyNewAyahs ?? this.dailyNewAyahs,
      dailyNewLines: dailyNewLines ?? this.dailyNewLines,
      dailyNewThumns: dailyNewThumns ?? this.dailyNewThumns,
      minorReviewPages: minorReviewPages ?? this.minorReviewPages,
      majorReviewJuz: majorReviewJuz ?? this.majorReviewJuz,
      majorReviewThumns: majorReviewThumns ?? this.majorReviewThumns,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (studentId.present) {
      map['student_id'] = Variable<String>(studentId.value);
    }
    if (direction.present) {
      map['direction'] = Variable<String>(direction.value);
    }
    if (startSurah.present) {
      map['start_surah'] = Variable<int>(startSurah.value);
    }
    if (startAyah.present) {
      map['start_ayah'] = Variable<int>(startAyah.value);
    }
    if (dailyNewAyahs.present) {
      map['daily_new_ayahs'] = Variable<double>(dailyNewAyahs.value);
    }
    if (dailyNewLines.present) {
      map['daily_new_lines'] = Variable<double>(dailyNewLines.value);
    }
    if (dailyNewThumns.present) {
      map['daily_new_thumns'] = Variable<double>(dailyNewThumns.value);
    }
    if (minorReviewPages.present) {
      map['minor_review_pages'] = Variable<double>(minorReviewPages.value);
    }
    if (majorReviewJuz.present) {
      map['major_review_juz'] = Variable<double>(majorReviewJuz.value);
    }
    if (majorReviewThumns.present) {
      map['major_review_thumns'] = Variable<double>(majorReviewThumns.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlansCompanion(')
          ..write('studentId: $studentId, ')
          ..write('direction: $direction, ')
          ..write('startSurah: $startSurah, ')
          ..write('startAyah: $startAyah, ')
          ..write('dailyNewAyahs: $dailyNewAyahs, ')
          ..write('dailyNewLines: $dailyNewLines, ')
          ..write('dailyNewThumns: $dailyNewThumns, ')
          ..write('minorReviewPages: $minorReviewPages, ')
          ..write('majorReviewJuz: $majorReviewJuz, ')
          ..write('majorReviewThumns: $majorReviewThumns, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecitationEventsTable extends RecitationEvents
    with TableInfo<$RecitationEventsTable, RecitationEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecitationEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _studentIdMeta = const VerificationMeta(
    'studentId',
  );
  @override
  late final GeneratedColumn<String> studentId = GeneratedColumn<String>(
    'student_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _halaqaIdMeta = const VerificationMeta(
    'halaqaId',
  );
  @override
  late final GeneratedColumn<String> halaqaId = GeneratedColumn<String>(
    'halaqa_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _teacherMembershipIdMeta =
      const VerificationMeta('teacherMembershipId');
  @override
  late final GeneratedColumn<String> teacherMembershipId =
      GeneratedColumn<String>(
        'teacher_membership_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _correctsEventIdMeta = const VerificationMeta(
    'correctsEventId',
  );
  @override
  late final GeneratedColumn<String> correctsEventId = GeneratedColumn<String>(
    'corrects_event_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mushafEditionIdMeta = const VerificationMeta(
    'mushafEditionId',
  );
  @override
  late final GeneratedColumn<String> mushafEditionId = GeneratedColumn<String>(
    'mushaf_edition_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionSlotMeta = const VerificationMeta(
    'sessionSlot',
  );
  @override
  late final GeneratedColumn<int> sessionSlot = GeneratedColumn<int>(
    'session_slot',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fromSurahMeta = const VerificationMeta(
    'fromSurah',
  );
  @override
  late final GeneratedColumn<int> fromSurah = GeneratedColumn<int>(
    'from_surah',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fromAyahMeta = const VerificationMeta(
    'fromAyah',
  );
  @override
  late final GeneratedColumn<int> fromAyah = GeneratedColumn<int>(
    'from_ayah',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toSurahMeta = const VerificationMeta(
    'toSurah',
  );
  @override
  late final GeneratedColumn<int> toSurah = GeneratedColumn<int>(
    'to_surah',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toAyahMeta = const VerificationMeta('toAyah');
  @override
  late final GeneratedColumn<int> toAyah = GeneratedColumn<int>(
    'to_ayah',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _gradeMeta = const VerificationMeta('grade');
  @override
  late final GeneratedColumn<int> grade = GeneratedColumn<int>(
    'grade',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _errorTagsMeta = const VerificationMeta(
    'errorTags',
  );
  @override
  late final GeneratedColumn<String> errorTags = GeneratedColumn<String>(
    'error_tags',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recordedAtMeta = const VerificationMeta(
    'recordedAt',
  );
  @override
  late final GeneratedColumn<String> recordedAt = GeneratedColumn<String>(
    'recorded_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta(
    'receivedAt',
  );
  @override
  late final GeneratedColumn<String> receivedAt = GeneratedColumn<String>(
    'received_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    studentId,
    halaqaId,
    teacherMembershipId,
    type,
    correctsEventId,
    mushafEditionId,
    sessionSlot,
    fromSurah,
    fromAyah,
    toSurah,
    toAyah,
    grade,
    errorTags,
    note,
    recordedAt,
    receivedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recitation_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecitationEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('student_id')) {
      context.handle(
        _studentIdMeta,
        studentId.isAcceptableOrUnknown(data['student_id']!, _studentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_studentIdMeta);
    }
    if (data.containsKey('halaqa_id')) {
      context.handle(
        _halaqaIdMeta,
        halaqaId.isAcceptableOrUnknown(data['halaqa_id']!, _halaqaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_halaqaIdMeta);
    }
    if (data.containsKey('teacher_membership_id')) {
      context.handle(
        _teacherMembershipIdMeta,
        teacherMembershipId.isAcceptableOrUnknown(
          data['teacher_membership_id']!,
          _teacherMembershipIdMeta,
        ),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('corrects_event_id')) {
      context.handle(
        _correctsEventIdMeta,
        correctsEventId.isAcceptableOrUnknown(
          data['corrects_event_id']!,
          _correctsEventIdMeta,
        ),
      );
    }
    if (data.containsKey('mushaf_edition_id')) {
      context.handle(
        _mushafEditionIdMeta,
        mushafEditionId.isAcceptableOrUnknown(
          data['mushaf_edition_id']!,
          _mushafEditionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_mushafEditionIdMeta);
    }
    if (data.containsKey('session_slot')) {
      context.handle(
        _sessionSlotMeta,
        sessionSlot.isAcceptableOrUnknown(
          data['session_slot']!,
          _sessionSlotMeta,
        ),
      );
    }
    if (data.containsKey('from_surah')) {
      context.handle(
        _fromSurahMeta,
        fromSurah.isAcceptableOrUnknown(data['from_surah']!, _fromSurahMeta),
      );
    } else if (isInserting) {
      context.missing(_fromSurahMeta);
    }
    if (data.containsKey('from_ayah')) {
      context.handle(
        _fromAyahMeta,
        fromAyah.isAcceptableOrUnknown(data['from_ayah']!, _fromAyahMeta),
      );
    } else if (isInserting) {
      context.missing(_fromAyahMeta);
    }
    if (data.containsKey('to_surah')) {
      context.handle(
        _toSurahMeta,
        toSurah.isAcceptableOrUnknown(data['to_surah']!, _toSurahMeta),
      );
    } else if (isInserting) {
      context.missing(_toSurahMeta);
    }
    if (data.containsKey('to_ayah')) {
      context.handle(
        _toAyahMeta,
        toAyah.isAcceptableOrUnknown(data['to_ayah']!, _toAyahMeta),
      );
    } else if (isInserting) {
      context.missing(_toAyahMeta);
    }
    if (data.containsKey('grade')) {
      context.handle(
        _gradeMeta,
        grade.isAcceptableOrUnknown(data['grade']!, _gradeMeta),
      );
    } else if (isInserting) {
      context.missing(_gradeMeta);
    }
    if (data.containsKey('error_tags')) {
      context.handle(
        _errorTagsMeta,
        errorTags.isAcceptableOrUnknown(data['error_tags']!, _errorTagsMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('recorded_at')) {
      context.handle(
        _recordedAtMeta,
        recordedAt.isAcceptableOrUnknown(data['recorded_at']!, _recordedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMeta);
    }
    if (data.containsKey('received_at')) {
      context.handle(
        _receivedAtMeta,
        receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecitationEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecitationEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      studentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}student_id'],
      )!,
      halaqaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}halaqa_id'],
      )!,
      teacherMembershipId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}teacher_membership_id'],
      ),
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      correctsEventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}corrects_event_id'],
      ),
      mushafEditionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mushaf_edition_id'],
      )!,
      sessionSlot: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}session_slot'],
      ),
      fromSurah: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}from_surah'],
      )!,
      fromAyah: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}from_ayah'],
      )!,
      toSurah: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}to_surah'],
      )!,
      toAyah: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}to_ayah'],
      )!,
      grade: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}grade'],
      )!,
      errorTags: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_tags'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      recordedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recorded_at'],
      )!,
      receivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}received_at'],
      ),
    );
  }

  @override
  $RecitationEventsTable createAlias(String alias) {
    return $RecitationEventsTable(attachedDatabase, alias);
  }
}

class RecitationEvent extends DataClass implements Insertable<RecitationEvent> {
  final String id;
  final String studentId;
  final String halaqaId;
  final String? teacherMembershipId;
  final String type;
  final String? correctsEventId;
  final String mushafEditionId;
  final int? sessionSlot;
  final int fromSurah;
  final int fromAyah;
  final int toSurah;
  final int toAyah;
  final int grade;
  final String errorTags;
  final String? note;
  final String recordedAt;
  final String? receivedAt;
  const RecitationEvent({
    required this.id,
    required this.studentId,
    required this.halaqaId,
    this.teacherMembershipId,
    required this.type,
    this.correctsEventId,
    required this.mushafEditionId,
    this.sessionSlot,
    required this.fromSurah,
    required this.fromAyah,
    required this.toSurah,
    required this.toAyah,
    required this.grade,
    required this.errorTags,
    this.note,
    required this.recordedAt,
    this.receivedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['student_id'] = Variable<String>(studentId);
    map['halaqa_id'] = Variable<String>(halaqaId);
    if (!nullToAbsent || teacherMembershipId != null) {
      map['teacher_membership_id'] = Variable<String>(teacherMembershipId);
    }
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || correctsEventId != null) {
      map['corrects_event_id'] = Variable<String>(correctsEventId);
    }
    map['mushaf_edition_id'] = Variable<String>(mushafEditionId);
    if (!nullToAbsent || sessionSlot != null) {
      map['session_slot'] = Variable<int>(sessionSlot);
    }
    map['from_surah'] = Variable<int>(fromSurah);
    map['from_ayah'] = Variable<int>(fromAyah);
    map['to_surah'] = Variable<int>(toSurah);
    map['to_ayah'] = Variable<int>(toAyah);
    map['grade'] = Variable<int>(grade);
    map['error_tags'] = Variable<String>(errorTags);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['recorded_at'] = Variable<String>(recordedAt);
    if (!nullToAbsent || receivedAt != null) {
      map['received_at'] = Variable<String>(receivedAt);
    }
    return map;
  }

  RecitationEventsCompanion toCompanion(bool nullToAbsent) {
    return RecitationEventsCompanion(
      id: Value(id),
      studentId: Value(studentId),
      halaqaId: Value(halaqaId),
      teacherMembershipId: teacherMembershipId == null && nullToAbsent
          ? const Value.absent()
          : Value(teacherMembershipId),
      type: Value(type),
      correctsEventId: correctsEventId == null && nullToAbsent
          ? const Value.absent()
          : Value(correctsEventId),
      mushafEditionId: Value(mushafEditionId),
      sessionSlot: sessionSlot == null && nullToAbsent
          ? const Value.absent()
          : Value(sessionSlot),
      fromSurah: Value(fromSurah),
      fromAyah: Value(fromAyah),
      toSurah: Value(toSurah),
      toAyah: Value(toAyah),
      grade: Value(grade),
      errorTags: Value(errorTags),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      recordedAt: Value(recordedAt),
      receivedAt: receivedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(receivedAt),
    );
  }

  factory RecitationEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecitationEvent(
      id: serializer.fromJson<String>(json['id']),
      studentId: serializer.fromJson<String>(json['studentId']),
      halaqaId: serializer.fromJson<String>(json['halaqaId']),
      teacherMembershipId: serializer.fromJson<String?>(
        json['teacherMembershipId'],
      ),
      type: serializer.fromJson<String>(json['type']),
      correctsEventId: serializer.fromJson<String?>(json['correctsEventId']),
      mushafEditionId: serializer.fromJson<String>(json['mushafEditionId']),
      sessionSlot: serializer.fromJson<int?>(json['sessionSlot']),
      fromSurah: serializer.fromJson<int>(json['fromSurah']),
      fromAyah: serializer.fromJson<int>(json['fromAyah']),
      toSurah: serializer.fromJson<int>(json['toSurah']),
      toAyah: serializer.fromJson<int>(json['toAyah']),
      grade: serializer.fromJson<int>(json['grade']),
      errorTags: serializer.fromJson<String>(json['errorTags']),
      note: serializer.fromJson<String?>(json['note']),
      recordedAt: serializer.fromJson<String>(json['recordedAt']),
      receivedAt: serializer.fromJson<String?>(json['receivedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'studentId': serializer.toJson<String>(studentId),
      'halaqaId': serializer.toJson<String>(halaqaId),
      'teacherMembershipId': serializer.toJson<String?>(teacherMembershipId),
      'type': serializer.toJson<String>(type),
      'correctsEventId': serializer.toJson<String?>(correctsEventId),
      'mushafEditionId': serializer.toJson<String>(mushafEditionId),
      'sessionSlot': serializer.toJson<int?>(sessionSlot),
      'fromSurah': serializer.toJson<int>(fromSurah),
      'fromAyah': serializer.toJson<int>(fromAyah),
      'toSurah': serializer.toJson<int>(toSurah),
      'toAyah': serializer.toJson<int>(toAyah),
      'grade': serializer.toJson<int>(grade),
      'errorTags': serializer.toJson<String>(errorTags),
      'note': serializer.toJson<String?>(note),
      'recordedAt': serializer.toJson<String>(recordedAt),
      'receivedAt': serializer.toJson<String?>(receivedAt),
    };
  }

  RecitationEvent copyWith({
    String? id,
    String? studentId,
    String? halaqaId,
    Value<String?> teacherMembershipId = const Value.absent(),
    String? type,
    Value<String?> correctsEventId = const Value.absent(),
    String? mushafEditionId,
    Value<int?> sessionSlot = const Value.absent(),
    int? fromSurah,
    int? fromAyah,
    int? toSurah,
    int? toAyah,
    int? grade,
    String? errorTags,
    Value<String?> note = const Value.absent(),
    String? recordedAt,
    Value<String?> receivedAt = const Value.absent(),
  }) => RecitationEvent(
    id: id ?? this.id,
    studentId: studentId ?? this.studentId,
    halaqaId: halaqaId ?? this.halaqaId,
    teacherMembershipId: teacherMembershipId.present
        ? teacherMembershipId.value
        : this.teacherMembershipId,
    type: type ?? this.type,
    correctsEventId: correctsEventId.present
        ? correctsEventId.value
        : this.correctsEventId,
    mushafEditionId: mushafEditionId ?? this.mushafEditionId,
    sessionSlot: sessionSlot.present ? sessionSlot.value : this.sessionSlot,
    fromSurah: fromSurah ?? this.fromSurah,
    fromAyah: fromAyah ?? this.fromAyah,
    toSurah: toSurah ?? this.toSurah,
    toAyah: toAyah ?? this.toAyah,
    grade: grade ?? this.grade,
    errorTags: errorTags ?? this.errorTags,
    note: note.present ? note.value : this.note,
    recordedAt: recordedAt ?? this.recordedAt,
    receivedAt: receivedAt.present ? receivedAt.value : this.receivedAt,
  );
  RecitationEvent copyWithCompanion(RecitationEventsCompanion data) {
    return RecitationEvent(
      id: data.id.present ? data.id.value : this.id,
      studentId: data.studentId.present ? data.studentId.value : this.studentId,
      halaqaId: data.halaqaId.present ? data.halaqaId.value : this.halaqaId,
      teacherMembershipId: data.teacherMembershipId.present
          ? data.teacherMembershipId.value
          : this.teacherMembershipId,
      type: data.type.present ? data.type.value : this.type,
      correctsEventId: data.correctsEventId.present
          ? data.correctsEventId.value
          : this.correctsEventId,
      mushafEditionId: data.mushafEditionId.present
          ? data.mushafEditionId.value
          : this.mushafEditionId,
      sessionSlot: data.sessionSlot.present
          ? data.sessionSlot.value
          : this.sessionSlot,
      fromSurah: data.fromSurah.present ? data.fromSurah.value : this.fromSurah,
      fromAyah: data.fromAyah.present ? data.fromAyah.value : this.fromAyah,
      toSurah: data.toSurah.present ? data.toSurah.value : this.toSurah,
      toAyah: data.toAyah.present ? data.toAyah.value : this.toAyah,
      grade: data.grade.present ? data.grade.value : this.grade,
      errorTags: data.errorTags.present ? data.errorTags.value : this.errorTags,
      note: data.note.present ? data.note.value : this.note,
      recordedAt: data.recordedAt.present
          ? data.recordedAt.value
          : this.recordedAt,
      receivedAt: data.receivedAt.present
          ? data.receivedAt.value
          : this.receivedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecitationEvent(')
          ..write('id: $id, ')
          ..write('studentId: $studentId, ')
          ..write('halaqaId: $halaqaId, ')
          ..write('teacherMembershipId: $teacherMembershipId, ')
          ..write('type: $type, ')
          ..write('correctsEventId: $correctsEventId, ')
          ..write('mushafEditionId: $mushafEditionId, ')
          ..write('sessionSlot: $sessionSlot, ')
          ..write('fromSurah: $fromSurah, ')
          ..write('fromAyah: $fromAyah, ')
          ..write('toSurah: $toSurah, ')
          ..write('toAyah: $toAyah, ')
          ..write('grade: $grade, ')
          ..write('errorTags: $errorTags, ')
          ..write('note: $note, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('receivedAt: $receivedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    studentId,
    halaqaId,
    teacherMembershipId,
    type,
    correctsEventId,
    mushafEditionId,
    sessionSlot,
    fromSurah,
    fromAyah,
    toSurah,
    toAyah,
    grade,
    errorTags,
    note,
    recordedAt,
    receivedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecitationEvent &&
          other.id == this.id &&
          other.studentId == this.studentId &&
          other.halaqaId == this.halaqaId &&
          other.teacherMembershipId == this.teacherMembershipId &&
          other.type == this.type &&
          other.correctsEventId == this.correctsEventId &&
          other.mushafEditionId == this.mushafEditionId &&
          other.sessionSlot == this.sessionSlot &&
          other.fromSurah == this.fromSurah &&
          other.fromAyah == this.fromAyah &&
          other.toSurah == this.toSurah &&
          other.toAyah == this.toAyah &&
          other.grade == this.grade &&
          other.errorTags == this.errorTags &&
          other.note == this.note &&
          other.recordedAt == this.recordedAt &&
          other.receivedAt == this.receivedAt);
}

class RecitationEventsCompanion extends UpdateCompanion<RecitationEvent> {
  final Value<String> id;
  final Value<String> studentId;
  final Value<String> halaqaId;
  final Value<String?> teacherMembershipId;
  final Value<String> type;
  final Value<String?> correctsEventId;
  final Value<String> mushafEditionId;
  final Value<int?> sessionSlot;
  final Value<int> fromSurah;
  final Value<int> fromAyah;
  final Value<int> toSurah;
  final Value<int> toAyah;
  final Value<int> grade;
  final Value<String> errorTags;
  final Value<String?> note;
  final Value<String> recordedAt;
  final Value<String?> receivedAt;
  final Value<int> rowid;
  const RecitationEventsCompanion({
    this.id = const Value.absent(),
    this.studentId = const Value.absent(),
    this.halaqaId = const Value.absent(),
    this.teacherMembershipId = const Value.absent(),
    this.type = const Value.absent(),
    this.correctsEventId = const Value.absent(),
    this.mushafEditionId = const Value.absent(),
    this.sessionSlot = const Value.absent(),
    this.fromSurah = const Value.absent(),
    this.fromAyah = const Value.absent(),
    this.toSurah = const Value.absent(),
    this.toAyah = const Value.absent(),
    this.grade = const Value.absent(),
    this.errorTags = const Value.absent(),
    this.note = const Value.absent(),
    this.recordedAt = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecitationEventsCompanion.insert({
    required String id,
    required String studentId,
    required String halaqaId,
    this.teacherMembershipId = const Value.absent(),
    required String type,
    this.correctsEventId = const Value.absent(),
    required String mushafEditionId,
    this.sessionSlot = const Value.absent(),
    required int fromSurah,
    required int fromAyah,
    required int toSurah,
    required int toAyah,
    required int grade,
    this.errorTags = const Value.absent(),
    this.note = const Value.absent(),
    required String recordedAt,
    this.receivedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       studentId = Value(studentId),
       halaqaId = Value(halaqaId),
       type = Value(type),
       mushafEditionId = Value(mushafEditionId),
       fromSurah = Value(fromSurah),
       fromAyah = Value(fromAyah),
       toSurah = Value(toSurah),
       toAyah = Value(toAyah),
       grade = Value(grade),
       recordedAt = Value(recordedAt);
  static Insertable<RecitationEvent> custom({
    Expression<String>? id,
    Expression<String>? studentId,
    Expression<String>? halaqaId,
    Expression<String>? teacherMembershipId,
    Expression<String>? type,
    Expression<String>? correctsEventId,
    Expression<String>? mushafEditionId,
    Expression<int>? sessionSlot,
    Expression<int>? fromSurah,
    Expression<int>? fromAyah,
    Expression<int>? toSurah,
    Expression<int>? toAyah,
    Expression<int>? grade,
    Expression<String>? errorTags,
    Expression<String>? note,
    Expression<String>? recordedAt,
    Expression<String>? receivedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (studentId != null) 'student_id': studentId,
      if (halaqaId != null) 'halaqa_id': halaqaId,
      if (teacherMembershipId != null)
        'teacher_membership_id': teacherMembershipId,
      if (type != null) 'type': type,
      if (correctsEventId != null) 'corrects_event_id': correctsEventId,
      if (mushafEditionId != null) 'mushaf_edition_id': mushafEditionId,
      if (sessionSlot != null) 'session_slot': sessionSlot,
      if (fromSurah != null) 'from_surah': fromSurah,
      if (fromAyah != null) 'from_ayah': fromAyah,
      if (toSurah != null) 'to_surah': toSurah,
      if (toAyah != null) 'to_ayah': toAyah,
      if (grade != null) 'grade': grade,
      if (errorTags != null) 'error_tags': errorTags,
      if (note != null) 'note': note,
      if (recordedAt != null) 'recorded_at': recordedAt,
      if (receivedAt != null) 'received_at': receivedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecitationEventsCompanion copyWith({
    Value<String>? id,
    Value<String>? studentId,
    Value<String>? halaqaId,
    Value<String?>? teacherMembershipId,
    Value<String>? type,
    Value<String?>? correctsEventId,
    Value<String>? mushafEditionId,
    Value<int?>? sessionSlot,
    Value<int>? fromSurah,
    Value<int>? fromAyah,
    Value<int>? toSurah,
    Value<int>? toAyah,
    Value<int>? grade,
    Value<String>? errorTags,
    Value<String?>? note,
    Value<String>? recordedAt,
    Value<String?>? receivedAt,
    Value<int>? rowid,
  }) {
    return RecitationEventsCompanion(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      halaqaId: halaqaId ?? this.halaqaId,
      teacherMembershipId: teacherMembershipId ?? this.teacherMembershipId,
      type: type ?? this.type,
      correctsEventId: correctsEventId ?? this.correctsEventId,
      mushafEditionId: mushafEditionId ?? this.mushafEditionId,
      sessionSlot: sessionSlot ?? this.sessionSlot,
      fromSurah: fromSurah ?? this.fromSurah,
      fromAyah: fromAyah ?? this.fromAyah,
      toSurah: toSurah ?? this.toSurah,
      toAyah: toAyah ?? this.toAyah,
      grade: grade ?? this.grade,
      errorTags: errorTags ?? this.errorTags,
      note: note ?? this.note,
      recordedAt: recordedAt ?? this.recordedAt,
      receivedAt: receivedAt ?? this.receivedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (studentId.present) {
      map['student_id'] = Variable<String>(studentId.value);
    }
    if (halaqaId.present) {
      map['halaqa_id'] = Variable<String>(halaqaId.value);
    }
    if (teacherMembershipId.present) {
      map['teacher_membership_id'] = Variable<String>(
        teacherMembershipId.value,
      );
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (correctsEventId.present) {
      map['corrects_event_id'] = Variable<String>(correctsEventId.value);
    }
    if (mushafEditionId.present) {
      map['mushaf_edition_id'] = Variable<String>(mushafEditionId.value);
    }
    if (sessionSlot.present) {
      map['session_slot'] = Variable<int>(sessionSlot.value);
    }
    if (fromSurah.present) {
      map['from_surah'] = Variable<int>(fromSurah.value);
    }
    if (fromAyah.present) {
      map['from_ayah'] = Variable<int>(fromAyah.value);
    }
    if (toSurah.present) {
      map['to_surah'] = Variable<int>(toSurah.value);
    }
    if (toAyah.present) {
      map['to_ayah'] = Variable<int>(toAyah.value);
    }
    if (grade.present) {
      map['grade'] = Variable<int>(grade.value);
    }
    if (errorTags.present) {
      map['error_tags'] = Variable<String>(errorTags.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (recordedAt.present) {
      map['recorded_at'] = Variable<String>(recordedAt.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<String>(receivedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecitationEventsCompanion(')
          ..write('id: $id, ')
          ..write('studentId: $studentId, ')
          ..write('halaqaId: $halaqaId, ')
          ..write('teacherMembershipId: $teacherMembershipId, ')
          ..write('type: $type, ')
          ..write('correctsEventId: $correctsEventId, ')
          ..write('mushafEditionId: $mushafEditionId, ')
          ..write('sessionSlot: $sessionSlot, ')
          ..write('fromSurah: $fromSurah, ')
          ..write('fromAyah: $fromAyah, ')
          ..write('toSurah: $toSurah, ')
          ..write('toAyah: $toAyah, ')
          ..write('grade: $grade, ')
          ..write('errorTags: $errorTags, ')
          ..write('note: $note, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AttendanceEventsTable extends AttendanceEvents
    with TableInfo<$AttendanceEventsTable, AttendanceEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AttendanceEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _studentIdMeta = const VerificationMeta(
    'studentId',
  );
  @override
  late final GeneratedColumn<String> studentId = GeneratedColumn<String>(
    'student_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _halaqaIdMeta = const VerificationMeta(
    'halaqaId',
  );
  @override
  late final GeneratedColumn<String> halaqaId = GeneratedColumn<String>(
    'halaqa_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionDateMeta = const VerificationMeta(
    'sessionDate',
  );
  @override
  late final GeneratedColumn<String> sessionDate = GeneratedColumn<String>(
    'session_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionSlotMeta = const VerificationMeta(
    'sessionSlot',
  );
  @override
  late final GeneratedColumn<int> sessionSlot = GeneratedColumn<int>(
    'session_slot',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedAtMeta = const VerificationMeta(
    'recordedAt',
  );
  @override
  late final GeneratedColumn<String> recordedAt = GeneratedColumn<String>(
    'recorded_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta(
    'receivedAt',
  );
  @override
  late final GeneratedColumn<String> receivedAt = GeneratedColumn<String>(
    'received_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    studentId,
    halaqaId,
    sessionDate,
    sessionSlot,
    status,
    recordedAt,
    receivedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'attendance_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<AttendanceEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('student_id')) {
      context.handle(
        _studentIdMeta,
        studentId.isAcceptableOrUnknown(data['student_id']!, _studentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_studentIdMeta);
    }
    if (data.containsKey('halaqa_id')) {
      context.handle(
        _halaqaIdMeta,
        halaqaId.isAcceptableOrUnknown(data['halaqa_id']!, _halaqaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_halaqaIdMeta);
    }
    if (data.containsKey('session_date')) {
      context.handle(
        _sessionDateMeta,
        sessionDate.isAcceptableOrUnknown(
          data['session_date']!,
          _sessionDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sessionDateMeta);
    }
    if (data.containsKey('session_slot')) {
      context.handle(
        _sessionSlotMeta,
        sessionSlot.isAcceptableOrUnknown(
          data['session_slot']!,
          _sessionSlotMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sessionSlotMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('recorded_at')) {
      context.handle(
        _recordedAtMeta,
        recordedAt.isAcceptableOrUnknown(data['recorded_at']!, _recordedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMeta);
    }
    if (data.containsKey('received_at')) {
      context.handle(
        _receivedAtMeta,
        receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AttendanceEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AttendanceEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      studentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}student_id'],
      )!,
      halaqaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}halaqa_id'],
      )!,
      sessionDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_date'],
      )!,
      sessionSlot: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}session_slot'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      recordedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recorded_at'],
      )!,
      receivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}received_at'],
      ),
    );
  }

  @override
  $AttendanceEventsTable createAlias(String alias) {
    return $AttendanceEventsTable(attachedDatabase, alias);
  }
}

class AttendanceEvent extends DataClass implements Insertable<AttendanceEvent> {
  final String id;
  final String studentId;
  final String halaqaId;
  final String sessionDate;
  final int sessionSlot;
  final String status;
  final String recordedAt;
  final String? receivedAt;
  const AttendanceEvent({
    required this.id,
    required this.studentId,
    required this.halaqaId,
    required this.sessionDate,
    required this.sessionSlot,
    required this.status,
    required this.recordedAt,
    this.receivedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['student_id'] = Variable<String>(studentId);
    map['halaqa_id'] = Variable<String>(halaqaId);
    map['session_date'] = Variable<String>(sessionDate);
    map['session_slot'] = Variable<int>(sessionSlot);
    map['status'] = Variable<String>(status);
    map['recorded_at'] = Variable<String>(recordedAt);
    if (!nullToAbsent || receivedAt != null) {
      map['received_at'] = Variable<String>(receivedAt);
    }
    return map;
  }

  AttendanceEventsCompanion toCompanion(bool nullToAbsent) {
    return AttendanceEventsCompanion(
      id: Value(id),
      studentId: Value(studentId),
      halaqaId: Value(halaqaId),
      sessionDate: Value(sessionDate),
      sessionSlot: Value(sessionSlot),
      status: Value(status),
      recordedAt: Value(recordedAt),
      receivedAt: receivedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(receivedAt),
    );
  }

  factory AttendanceEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AttendanceEvent(
      id: serializer.fromJson<String>(json['id']),
      studentId: serializer.fromJson<String>(json['studentId']),
      halaqaId: serializer.fromJson<String>(json['halaqaId']),
      sessionDate: serializer.fromJson<String>(json['sessionDate']),
      sessionSlot: serializer.fromJson<int>(json['sessionSlot']),
      status: serializer.fromJson<String>(json['status']),
      recordedAt: serializer.fromJson<String>(json['recordedAt']),
      receivedAt: serializer.fromJson<String?>(json['receivedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'studentId': serializer.toJson<String>(studentId),
      'halaqaId': serializer.toJson<String>(halaqaId),
      'sessionDate': serializer.toJson<String>(sessionDate),
      'sessionSlot': serializer.toJson<int>(sessionSlot),
      'status': serializer.toJson<String>(status),
      'recordedAt': serializer.toJson<String>(recordedAt),
      'receivedAt': serializer.toJson<String?>(receivedAt),
    };
  }

  AttendanceEvent copyWith({
    String? id,
    String? studentId,
    String? halaqaId,
    String? sessionDate,
    int? sessionSlot,
    String? status,
    String? recordedAt,
    Value<String?> receivedAt = const Value.absent(),
  }) => AttendanceEvent(
    id: id ?? this.id,
    studentId: studentId ?? this.studentId,
    halaqaId: halaqaId ?? this.halaqaId,
    sessionDate: sessionDate ?? this.sessionDate,
    sessionSlot: sessionSlot ?? this.sessionSlot,
    status: status ?? this.status,
    recordedAt: recordedAt ?? this.recordedAt,
    receivedAt: receivedAt.present ? receivedAt.value : this.receivedAt,
  );
  AttendanceEvent copyWithCompanion(AttendanceEventsCompanion data) {
    return AttendanceEvent(
      id: data.id.present ? data.id.value : this.id,
      studentId: data.studentId.present ? data.studentId.value : this.studentId,
      halaqaId: data.halaqaId.present ? data.halaqaId.value : this.halaqaId,
      sessionDate: data.sessionDate.present
          ? data.sessionDate.value
          : this.sessionDate,
      sessionSlot: data.sessionSlot.present
          ? data.sessionSlot.value
          : this.sessionSlot,
      status: data.status.present ? data.status.value : this.status,
      recordedAt: data.recordedAt.present
          ? data.recordedAt.value
          : this.recordedAt,
      receivedAt: data.receivedAt.present
          ? data.receivedAt.value
          : this.receivedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AttendanceEvent(')
          ..write('id: $id, ')
          ..write('studentId: $studentId, ')
          ..write('halaqaId: $halaqaId, ')
          ..write('sessionDate: $sessionDate, ')
          ..write('sessionSlot: $sessionSlot, ')
          ..write('status: $status, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('receivedAt: $receivedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    studentId,
    halaqaId,
    sessionDate,
    sessionSlot,
    status,
    recordedAt,
    receivedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AttendanceEvent &&
          other.id == this.id &&
          other.studentId == this.studentId &&
          other.halaqaId == this.halaqaId &&
          other.sessionDate == this.sessionDate &&
          other.sessionSlot == this.sessionSlot &&
          other.status == this.status &&
          other.recordedAt == this.recordedAt &&
          other.receivedAt == this.receivedAt);
}

class AttendanceEventsCompanion extends UpdateCompanion<AttendanceEvent> {
  final Value<String> id;
  final Value<String> studentId;
  final Value<String> halaqaId;
  final Value<String> sessionDate;
  final Value<int> sessionSlot;
  final Value<String> status;
  final Value<String> recordedAt;
  final Value<String?> receivedAt;
  final Value<int> rowid;
  const AttendanceEventsCompanion({
    this.id = const Value.absent(),
    this.studentId = const Value.absent(),
    this.halaqaId = const Value.absent(),
    this.sessionDate = const Value.absent(),
    this.sessionSlot = const Value.absent(),
    this.status = const Value.absent(),
    this.recordedAt = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AttendanceEventsCompanion.insert({
    required String id,
    required String studentId,
    required String halaqaId,
    required String sessionDate,
    required int sessionSlot,
    required String status,
    required String recordedAt,
    this.receivedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       studentId = Value(studentId),
       halaqaId = Value(halaqaId),
       sessionDate = Value(sessionDate),
       sessionSlot = Value(sessionSlot),
       status = Value(status),
       recordedAt = Value(recordedAt);
  static Insertable<AttendanceEvent> custom({
    Expression<String>? id,
    Expression<String>? studentId,
    Expression<String>? halaqaId,
    Expression<String>? sessionDate,
    Expression<int>? sessionSlot,
    Expression<String>? status,
    Expression<String>? recordedAt,
    Expression<String>? receivedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (studentId != null) 'student_id': studentId,
      if (halaqaId != null) 'halaqa_id': halaqaId,
      if (sessionDate != null) 'session_date': sessionDate,
      if (sessionSlot != null) 'session_slot': sessionSlot,
      if (status != null) 'status': status,
      if (recordedAt != null) 'recorded_at': recordedAt,
      if (receivedAt != null) 'received_at': receivedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AttendanceEventsCompanion copyWith({
    Value<String>? id,
    Value<String>? studentId,
    Value<String>? halaqaId,
    Value<String>? sessionDate,
    Value<int>? sessionSlot,
    Value<String>? status,
    Value<String>? recordedAt,
    Value<String?>? receivedAt,
    Value<int>? rowid,
  }) {
    return AttendanceEventsCompanion(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      halaqaId: halaqaId ?? this.halaqaId,
      sessionDate: sessionDate ?? this.sessionDate,
      sessionSlot: sessionSlot ?? this.sessionSlot,
      status: status ?? this.status,
      recordedAt: recordedAt ?? this.recordedAt,
      receivedAt: receivedAt ?? this.receivedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (studentId.present) {
      map['student_id'] = Variable<String>(studentId.value);
    }
    if (halaqaId.present) {
      map['halaqa_id'] = Variable<String>(halaqaId.value);
    }
    if (sessionDate.present) {
      map['session_date'] = Variable<String>(sessionDate.value);
    }
    if (sessionSlot.present) {
      map['session_slot'] = Variable<int>(sessionSlot.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (recordedAt.present) {
      map['recorded_at'] = Variable<String>(recordedAt.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<String>(receivedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AttendanceEventsCompanion(')
          ..write('id: $id, ')
          ..write('studentId: $studentId, ')
          ..write('halaqaId: $halaqaId, ')
          ..write('sessionDate: $sessionDate, ')
          ..write('sessionSlot: $sessionSlot, ')
          ..write('status: $status, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FeatureFlagsTable extends FeatureFlags
    with TableInfo<$FeatureFlagsTable, FeatureFlag> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FeatureFlagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _featureMeta = const VerificationMeta(
    'feature',
  );
  @override
  late final GeneratedColumn<String> feature = GeneratedColumn<String>(
    'feature',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [feature, enabled];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'feature_flags';
  @override
  VerificationContext validateIntegrity(
    Insertable<FeatureFlag> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('feature')) {
      context.handle(
        _featureMeta,
        feature.isAcceptableOrUnknown(data['feature']!, _featureMeta),
      );
    } else if (isInserting) {
      context.missing(_featureMeta);
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    } else if (isInserting) {
      context.missing(_enabledMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {feature};
  @override
  FeatureFlag map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FeatureFlag(
      feature: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feature'],
      )!,
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
    );
  }

  @override
  $FeatureFlagsTable createAlias(String alias) {
    return $FeatureFlagsTable(attachedDatabase, alias);
  }
}

class FeatureFlag extends DataClass implements Insertable<FeatureFlag> {
  final String feature;
  final bool enabled;
  const FeatureFlag({required this.feature, required this.enabled});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['feature'] = Variable<String>(feature);
    map['enabled'] = Variable<bool>(enabled);
    return map;
  }

  FeatureFlagsCompanion toCompanion(bool nullToAbsent) {
    return FeatureFlagsCompanion(
      feature: Value(feature),
      enabled: Value(enabled),
    );
  }

  factory FeatureFlag.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FeatureFlag(
      feature: serializer.fromJson<String>(json['feature']),
      enabled: serializer.fromJson<bool>(json['enabled']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'feature': serializer.toJson<String>(feature),
      'enabled': serializer.toJson<bool>(enabled),
    };
  }

  FeatureFlag copyWith({String? feature, bool? enabled}) => FeatureFlag(
    feature: feature ?? this.feature,
    enabled: enabled ?? this.enabled,
  );
  FeatureFlag copyWithCompanion(FeatureFlagsCompanion data) {
    return FeatureFlag(
      feature: data.feature.present ? data.feature.value : this.feature,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FeatureFlag(')
          ..write('feature: $feature, ')
          ..write('enabled: $enabled')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(feature, enabled);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FeatureFlag &&
          other.feature == this.feature &&
          other.enabled == this.enabled);
}

class FeatureFlagsCompanion extends UpdateCompanion<FeatureFlag> {
  final Value<String> feature;
  final Value<bool> enabled;
  final Value<int> rowid;
  const FeatureFlagsCompanion({
    this.feature = const Value.absent(),
    this.enabled = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FeatureFlagsCompanion.insert({
    required String feature,
    required bool enabled,
    this.rowid = const Value.absent(),
  }) : feature = Value(feature),
       enabled = Value(enabled);
  static Insertable<FeatureFlag> custom({
    Expression<String>? feature,
    Expression<bool>? enabled,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (feature != null) 'feature': feature,
      if (enabled != null) 'enabled': enabled,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FeatureFlagsCompanion copyWith({
    Value<String>? feature,
    Value<bool>? enabled,
    Value<int>? rowid,
  }) {
    return FeatureFlagsCompanion(
      feature: feature ?? this.feature,
      enabled: enabled ?? this.enabled,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (feature.present) {
      map['feature'] = Variable<String>(feature.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FeatureFlagsCompanion(')
          ..write('feature: $feature, ')
          ..write('enabled: $enabled, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxTable extends Outbox with TableInfo<$OutboxTable, OutboxData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _seqMeta = const VerificationMeta('seq');
  @override
  late final GeneratedColumn<int> seq = GeneratedColumn<int>(
    'seq',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    seq,
    entityType,
    entityId,
    payload,
    createdAtMs,
    attempts,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('seq')) {
      context.handle(
        _seqMeta,
        seq.isAcceptableOrUnknown(data['seq']!, _seqMeta),
      );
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
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {seq};
  @override
  OutboxData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxData(
      seq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seq'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
    );
  }

  @override
  $OutboxTable createAlias(String alias) {
    return $OutboxTable(attachedDatabase, alias);
  }
}

class OutboxData extends DataClass implements Insertable<OutboxData> {
  final int seq;
  final String entityType;
  final String entityId;
  final String payload;
  final int createdAtMs;
  final int attempts;
  final String? lastError;
  const OutboxData({
    required this.seq,
    required this.entityType,
    required this.entityId,
    required this.payload,
    required this.createdAtMs,
    required this.attempts,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['seq'] = Variable<int>(seq);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    map['payload'] = Variable<String>(payload);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    map['attempts'] = Variable<int>(attempts);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  OutboxCompanion toCompanion(bool nullToAbsent) {
    return OutboxCompanion(
      seq: Value(seq),
      entityType: Value(entityType),
      entityId: Value(entityId),
      payload: Value(payload),
      createdAtMs: Value(createdAtMs),
      attempts: Value(attempts),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory OutboxData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxData(
      seq: serializer.fromJson<int>(json['seq']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      payload: serializer.fromJson<String>(json['payload']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
      attempts: serializer.fromJson<int>(json['attempts']),
      lastError: serializer.fromJson<String?>(json['lastError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'seq': serializer.toJson<int>(seq),
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<String>(entityId),
      'payload': serializer.toJson<String>(payload),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
      'attempts': serializer.toJson<int>(attempts),
      'lastError': serializer.toJson<String?>(lastError),
    };
  }

  OutboxData copyWith({
    int? seq,
    String? entityType,
    String? entityId,
    String? payload,
    int? createdAtMs,
    int? attempts,
    Value<String?> lastError = const Value.absent(),
  }) => OutboxData(
    seq: seq ?? this.seq,
    entityType: entityType ?? this.entityType,
    entityId: entityId ?? this.entityId,
    payload: payload ?? this.payload,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    attempts: attempts ?? this.attempts,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  OutboxData copyWithCompanion(OutboxCompanion data) {
    return OutboxData(
      seq: data.seq.present ? data.seq.value : this.seq,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxData(')
          ..write('seq: $seq, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('payload: $payload, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    seq,
    entityType,
    entityId,
    payload,
    createdAtMs,
    attempts,
    lastError,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxData &&
          other.seq == this.seq &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.payload == this.payload &&
          other.createdAtMs == this.createdAtMs &&
          other.attempts == this.attempts &&
          other.lastError == this.lastError);
}

class OutboxCompanion extends UpdateCompanion<OutboxData> {
  final Value<int> seq;
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<String> payload;
  final Value<int> createdAtMs;
  final Value<int> attempts;
  final Value<String?> lastError;
  const OutboxCompanion({
    this.seq = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.attempts = const Value.absent(),
    this.lastError = const Value.absent(),
  });
  OutboxCompanion.insert({
    this.seq = const Value.absent(),
    required String entityType,
    required String entityId,
    required String payload,
    required int createdAtMs,
    this.attempts = const Value.absent(),
    this.lastError = const Value.absent(),
  }) : entityType = Value(entityType),
       entityId = Value(entityId),
       payload = Value(payload),
       createdAtMs = Value(createdAtMs);
  static Insertable<OutboxData> custom({
    Expression<int>? seq,
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<String>? payload,
    Expression<int>? createdAtMs,
    Expression<int>? attempts,
    Expression<String>? lastError,
  }) {
    return RawValuesInsertable({
      if (seq != null) 'seq': seq,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (payload != null) 'payload': payload,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (attempts != null) 'attempts': attempts,
      if (lastError != null) 'last_error': lastError,
    });
  }

  OutboxCompanion copyWith({
    Value<int>? seq,
    Value<String>? entityType,
    Value<String>? entityId,
    Value<String>? payload,
    Value<int>? createdAtMs,
    Value<int>? attempts,
    Value<String?>? lastError,
  }) {
    return OutboxCompanion(
      seq: seq ?? this.seq,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      payload: payload ?? this.payload,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      attempts: attempts ?? this.attempts,
      lastError: lastError ?? this.lastError,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (seq.present) {
      map['seq'] = Variable<int>(seq.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxCompanion(')
          ..write('seq: $seq, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('payload: $payload, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }
}

class $SyncStateEntriesTable extends SyncStateEntries
    with TableInfo<$SyncStateEntriesTable, SyncStateEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncStateEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncStateEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SyncStateEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncStateEntry(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SyncStateEntriesTable createAlias(String alias) {
    return $SyncStateEntriesTable(attachedDatabase, alias);
  }
}

class SyncStateEntry extends DataClass implements Insertable<SyncStateEntry> {
  final String key;
  final String value;
  const SyncStateEntry({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SyncStateEntriesCompanion toCompanion(bool nullToAbsent) {
    return SyncStateEntriesCompanion(key: Value(key), value: Value(value));
  }

  factory SyncStateEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncStateEntry(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SyncStateEntry copyWith({String? key, String? value}) =>
      SyncStateEntry(key: key ?? this.key, value: value ?? this.value);
  SyncStateEntry copyWithCompanion(SyncStateEntriesCompanion data) {
    return SyncStateEntry(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateEntry(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncStateEntry &&
          other.key == this.key &&
          other.value == this.value);
}

class SyncStateEntriesCompanion extends UpdateCompanion<SyncStateEntry> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SyncStateEntriesCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncStateEntriesCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SyncStateEntry> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncStateEntriesCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SyncStateEntriesCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateEntriesCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PendingExamResultsTable extends PendingExamResults
    with TableInfo<$PendingExamResultsTable, PendingExamResult> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingExamResultsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, payload, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_exam_results';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingExamResult> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PendingExamResult map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingExamResult(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $PendingExamResultsTable createAlias(String alias) {
    return $PendingExamResultsTable(attachedDatabase, alias);
  }
}

class PendingExamResult extends DataClass
    implements Insertable<PendingExamResult> {
  final String id;
  final String payload;
  final String createdAt;
  const PendingExamResult({
    required this.id,
    required this.payload,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payload'] = Variable<String>(payload);
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  PendingExamResultsCompanion toCompanion(bool nullToAbsent) {
    return PendingExamResultsCompanion(
      id: Value(id),
      payload: Value(payload),
      createdAt: Value(createdAt),
    );
  }

  factory PendingExamResult.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingExamResult(
      id: serializer.fromJson<String>(json['id']),
      payload: serializer.fromJson<String>(json['payload']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'payload': serializer.toJson<String>(payload),
      'createdAt': serializer.toJson<String>(createdAt),
    };
  }

  PendingExamResult copyWith({
    String? id,
    String? payload,
    String? createdAt,
  }) => PendingExamResult(
    id: id ?? this.id,
    payload: payload ?? this.payload,
    createdAt: createdAt ?? this.createdAt,
  );
  PendingExamResult copyWithCompanion(PendingExamResultsCompanion data) {
    return PendingExamResult(
      id: data.id.present ? data.id.value : this.id,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingExamResult(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, payload, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingExamResult &&
          other.id == this.id &&
          other.payload == this.payload &&
          other.createdAt == this.createdAt);
}

class PendingExamResultsCompanion extends UpdateCompanion<PendingExamResult> {
  final Value<String> id;
  final Value<String> payload;
  final Value<String> createdAt;
  final Value<int> rowid;
  const PendingExamResultsCompanion({
    this.id = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingExamResultsCompanion.insert({
    required String id,
    required String payload,
    required String createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       payload = Value(payload),
       createdAt = Value(createdAt);
  static Insertable<PendingExamResult> custom({
    Expression<String>? id,
    Expression<String>? payload,
    Expression<String>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payload != null) 'payload': payload,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingExamResultsCompanion copyWith({
    Value<String>? id,
    Value<String>? payload,
    Value<String>? createdAt,
    Value<int>? rowid,
  }) {
    return PendingExamResultsCompanion(
      id: id ?? this.id,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingExamResultsCompanion(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $LocalMetaEntriesTable localMetaEntries = $LocalMetaEntriesTable(
    this,
  );
  late final $HalaqatTable halaqat = $HalaqatTable(this);
  late final $StudentsTable students = $StudentsTable(this);
  late final $EnrollmentsTable enrollments = $EnrollmentsTable(this);
  late final $PlansTable plans = $PlansTable(this);
  late final $RecitationEventsTable recitationEvents = $RecitationEventsTable(
    this,
  );
  late final $AttendanceEventsTable attendanceEvents = $AttendanceEventsTable(
    this,
  );
  late final $FeatureFlagsTable featureFlags = $FeatureFlagsTable(this);
  late final $OutboxTable outbox = $OutboxTable(this);
  late final $SyncStateEntriesTable syncStateEntries = $SyncStateEntriesTable(
    this,
  );
  late final $PendingExamResultsTable pendingExamResults =
      $PendingExamResultsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    localMetaEntries,
    halaqat,
    students,
    enrollments,
    plans,
    recitationEvents,
    attendanceEvents,
    featureFlags,
    outbox,
    syncStateEntries,
    pendingExamResults,
  ];
}

typedef $$LocalMetaEntriesTableCreateCompanionBuilder =
    LocalMetaEntriesCompanion Function({
      required String key,
      required String value,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$LocalMetaEntriesTableUpdateCompanionBuilder =
    LocalMetaEntriesCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$LocalMetaEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $LocalMetaEntriesTable> {
  $$LocalMetaEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalMetaEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalMetaEntriesTable> {
  $$LocalMetaEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalMetaEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalMetaEntriesTable> {
  $$LocalMetaEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalMetaEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalMetaEntriesTable,
          LocalMetaEntry,
          $$LocalMetaEntriesTableFilterComposer,
          $$LocalMetaEntriesTableOrderingComposer,
          $$LocalMetaEntriesTableAnnotationComposer,
          $$LocalMetaEntriesTableCreateCompanionBuilder,
          $$LocalMetaEntriesTableUpdateCompanionBuilder,
          (
            LocalMetaEntry,
            BaseReferences<
              _$AppDatabase,
              $LocalMetaEntriesTable,
              LocalMetaEntry
            >,
          ),
          LocalMetaEntry,
          PrefetchHooks Function()
        > {
  $$LocalMetaEntriesTableTableManager(
    _$AppDatabase db,
    $LocalMetaEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalMetaEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalMetaEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalMetaEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalMetaEntriesCompanion(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalMetaEntriesCompanion.insert(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalMetaEntriesTable, LocalMetaEntry>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalMetaEntriesTable,
                    LocalMetaEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalMetaEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalMetaEntriesTable,
      LocalMetaEntry,
      $$LocalMetaEntriesTableFilterComposer,
      $$LocalMetaEntriesTableOrderingComposer,
      $$LocalMetaEntriesTableAnnotationComposer,
      $$LocalMetaEntriesTableCreateCompanionBuilder,
      $$LocalMetaEntriesTableUpdateCompanionBuilder,
      (
        LocalMetaEntry,
        BaseReferences<_$AppDatabase, $LocalMetaEntriesTable, LocalMetaEntry>,
      ),
      LocalMetaEntry,
      PrefetchHooks Function()
    >;
typedef $$HalaqatTableCreateCompanionBuilder = HalaqatCompanion Function({
  required String id,
  required String name,
  Value<String> schedule,
  Value<int> rowid,
});
typedef $$HalaqatTableUpdateCompanionBuilder = HalaqatCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> schedule,
  Value<int> rowid,
});

class $$HalaqatTableFilterComposer
    extends Composer<_$AppDatabase, $HalaqatTable> {
  $$HalaqatTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get schedule => $composableBuilder(
    column: $table.schedule,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HalaqatTableOrderingComposer
    extends Composer<_$AppDatabase, $HalaqatTable> {
  $$HalaqatTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get schedule => $composableBuilder(
    column: $table.schedule,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HalaqatTableAnnotationComposer
    extends Composer<_$AppDatabase, $HalaqatTable> {
  $$HalaqatTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get schedule =>
      $composableBuilder(column: $table.schedule, builder: (column) => column);
}

class $$HalaqatTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HalaqatTable,
          HalaqatData,
          $$HalaqatTableFilterComposer,
          $$HalaqatTableOrderingComposer,
          $$HalaqatTableAnnotationComposer,
          $$HalaqatTableCreateCompanionBuilder,
          $$HalaqatTableUpdateCompanionBuilder,
          (
            HalaqatData,
            BaseReferences<_$AppDatabase, $HalaqatTable, HalaqatData>,
          ),
          HalaqatData,
          PrefetchHooks Function()
        > {
  $$HalaqatTableTableManager(_$AppDatabase db, $HalaqatTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HalaqatTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HalaqatTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HalaqatTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> schedule = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HalaqatCompanion(
                id: id,
                name: name,
                schedule: schedule,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String> schedule = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HalaqatCompanion.insert(
                id: id,
                name: name,
                schedule: schedule,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$HalaqatTable, HalaqatData>(table),
                  BaseReferences<_$AppDatabase, $HalaqatTable, HalaqatData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HalaqatTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HalaqatTable,
      HalaqatData,
      $$HalaqatTableFilterComposer,
      $$HalaqatTableOrderingComposer,
      $$HalaqatTableAnnotationComposer,
      $$HalaqatTableCreateCompanionBuilder,
      $$HalaqatTableUpdateCompanionBuilder,
      (HalaqatData, BaseReferences<_$AppDatabase, $HalaqatTable, HalaqatData>),
      HalaqatData,
      PrefetchHooks Function()
    >;
typedef $$StudentsTableCreateCompanionBuilder = StudentsCompanion Function({
  required String id,
  required String globalStudentId,
  required String fullName,
  required String gender,
  Value<String?> birthDate,
  required String status,
  Value<int> rowid,
});
typedef $$StudentsTableUpdateCompanionBuilder = StudentsCompanion Function({
  Value<String> id,
  Value<String> globalStudentId,
  Value<String> fullName,
  Value<String> gender,
  Value<String?> birthDate,
  Value<String> status,
  Value<int> rowid,
});

class $$StudentsTableFilterComposer
    extends Composer<_$AppDatabase, $StudentsTable> {
  $$StudentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get globalStudentId => $composableBuilder(
    column: $table.globalStudentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gender => $composableBuilder(
    column: $table.gender,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get birthDate => $composableBuilder(
    column: $table.birthDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StudentsTableOrderingComposer
    extends Composer<_$AppDatabase, $StudentsTable> {
  $$StudentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get globalStudentId => $composableBuilder(
    column: $table.globalStudentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gender => $composableBuilder(
    column: $table.gender,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get birthDate => $composableBuilder(
    column: $table.birthDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StudentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $StudentsTable> {
  $$StudentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get globalStudentId => $composableBuilder(
    column: $table.globalStudentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fullName =>
      $composableBuilder(column: $table.fullName, builder: (column) => column);

  GeneratedColumn<String> get gender =>
      $composableBuilder(column: $table.gender, builder: (column) => column);

  GeneratedColumn<String> get birthDate =>
      $composableBuilder(column: $table.birthDate, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);
}

class $$StudentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StudentsTable,
          Student,
          $$StudentsTableFilterComposer,
          $$StudentsTableOrderingComposer,
          $$StudentsTableAnnotationComposer,
          $$StudentsTableCreateCompanionBuilder,
          $$StudentsTableUpdateCompanionBuilder,
          (Student, BaseReferences<_$AppDatabase, $StudentsTable, Student>),
          Student,
          PrefetchHooks Function()
        > {
  $$StudentsTableTableManager(_$AppDatabase db, $StudentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StudentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StudentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StudentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> globalStudentId = const Value.absent(),
                Value<String> fullName = const Value.absent(),
                Value<String> gender = const Value.absent(),
                Value<String?> birthDate = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StudentsCompanion(
                id: id,
                globalStudentId: globalStudentId,
                fullName: fullName,
                gender: gender,
                birthDate: birthDate,
                status: status,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String globalStudentId,
                required String fullName,
                required String gender,
                Value<String?> birthDate = const Value.absent(),
                required String status,
                Value<int> rowid = const Value.absent(),
              }) => StudentsCompanion.insert(
                id: id,
                globalStudentId: globalStudentId,
                fullName: fullName,
                gender: gender,
                birthDate: birthDate,
                status: status,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StudentsTable, Student>(table),
                  BaseReferences<_$AppDatabase, $StudentsTable, Student>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StudentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StudentsTable,
      Student,
      $$StudentsTableFilterComposer,
      $$StudentsTableOrderingComposer,
      $$StudentsTableAnnotationComposer,
      $$StudentsTableCreateCompanionBuilder,
      $$StudentsTableUpdateCompanionBuilder,
      (Student, BaseReferences<_$AppDatabase, $StudentsTable, Student>),
      Student,
      PrefetchHooks Function()
    >;
typedef $$EnrollmentsTableCreateCompanionBuilder =
    EnrollmentsCompanion Function({
      required String id,
      required String studentId,
      required String halaqaId,
      required String fromDate,
      Value<String?> toDate,
      Value<int> rowid,
    });
typedef $$EnrollmentsTableUpdateCompanionBuilder =
    EnrollmentsCompanion Function({
      Value<String> id,
      Value<String> studentId,
      Value<String> halaqaId,
      Value<String> fromDate,
      Value<String?> toDate,
      Value<int> rowid,
    });

class $$EnrollmentsTableFilterComposer
    extends Composer<_$AppDatabase, $EnrollmentsTable> {
  $$EnrollmentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get studentId => $composableBuilder(
    column: $table.studentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get halaqaId => $composableBuilder(
    column: $table.halaqaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fromDate => $composableBuilder(
    column: $table.fromDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get toDate => $composableBuilder(
    column: $table.toDate,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EnrollmentsTableOrderingComposer
    extends Composer<_$AppDatabase, $EnrollmentsTable> {
  $$EnrollmentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get studentId => $composableBuilder(
    column: $table.studentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get halaqaId => $composableBuilder(
    column: $table.halaqaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fromDate => $composableBuilder(
    column: $table.fromDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toDate => $composableBuilder(
    column: $table.toDate,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EnrollmentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $EnrollmentsTable> {
  $$EnrollmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get studentId =>
      $composableBuilder(column: $table.studentId, builder: (column) => column);

  GeneratedColumn<String> get halaqaId =>
      $composableBuilder(column: $table.halaqaId, builder: (column) => column);

  GeneratedColumn<String> get fromDate =>
      $composableBuilder(column: $table.fromDate, builder: (column) => column);

  GeneratedColumn<String> get toDate =>
      $composableBuilder(column: $table.toDate, builder: (column) => column);
}

class $$EnrollmentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EnrollmentsTable,
          Enrollment,
          $$EnrollmentsTableFilterComposer,
          $$EnrollmentsTableOrderingComposer,
          $$EnrollmentsTableAnnotationComposer,
          $$EnrollmentsTableCreateCompanionBuilder,
          $$EnrollmentsTableUpdateCompanionBuilder,
          (
            Enrollment,
            BaseReferences<_$AppDatabase, $EnrollmentsTable, Enrollment>,
          ),
          Enrollment,
          PrefetchHooks Function()
        > {
  $$EnrollmentsTableTableManager(_$AppDatabase db, $EnrollmentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EnrollmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EnrollmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EnrollmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> studentId = const Value.absent(),
                Value<String> halaqaId = const Value.absent(),
                Value<String> fromDate = const Value.absent(),
                Value<String?> toDate = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EnrollmentsCompanion(
                id: id,
                studentId: studentId,
                halaqaId: halaqaId,
                fromDate: fromDate,
                toDate: toDate,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String studentId,
                required String halaqaId,
                required String fromDate,
                Value<String?> toDate = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EnrollmentsCompanion.insert(
                id: id,
                studentId: studentId,
                halaqaId: halaqaId,
                fromDate: fromDate,
                toDate: toDate,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EnrollmentsTable, Enrollment>(table),
                  BaseReferences<_$AppDatabase, $EnrollmentsTable, Enrollment>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EnrollmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EnrollmentsTable,
      Enrollment,
      $$EnrollmentsTableFilterComposer,
      $$EnrollmentsTableOrderingComposer,
      $$EnrollmentsTableAnnotationComposer,
      $$EnrollmentsTableCreateCompanionBuilder,
      $$EnrollmentsTableUpdateCompanionBuilder,
      (
        Enrollment,
        BaseReferences<_$AppDatabase, $EnrollmentsTable, Enrollment>,
      ),
      Enrollment,
      PrefetchHooks Function()
    >;
typedef $$PlansTableCreateCompanionBuilder = PlansCompanion Function({
  required String studentId,
  required String direction,
  required int startSurah,
  required int startAyah,
  Value<double?> dailyNewAyahs,
  Value<double?> dailyNewLines,
  Value<double?> dailyNewThumns,
  Value<double?> minorReviewPages,
  Value<double?> majorReviewJuz,
  Value<double?> majorReviewThumns,
  Value<int> rowid,
});
typedef $$PlansTableUpdateCompanionBuilder = PlansCompanion Function({
  Value<String> studentId,
  Value<String> direction,
  Value<int> startSurah,
  Value<int> startAyah,
  Value<double?> dailyNewAyahs,
  Value<double?> dailyNewLines,
  Value<double?> dailyNewThumns,
  Value<double?> minorReviewPages,
  Value<double?> majorReviewJuz,
  Value<double?> majorReviewThumns,
  Value<int> rowid,
});

class $$PlansTableFilterComposer extends Composer<_$AppDatabase, $PlansTable> {
  $$PlansTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get studentId => $composableBuilder(
    column: $table.studentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startSurah => $composableBuilder(
    column: $table.startSurah,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startAyah => $composableBuilder(
    column: $table.startAyah,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get dailyNewAyahs => $composableBuilder(
    column: $table.dailyNewAyahs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get dailyNewLines => $composableBuilder(
    column: $table.dailyNewLines,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get dailyNewThumns => $composableBuilder(
    column: $table.dailyNewThumns,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get minorReviewPages => $composableBuilder(
    column: $table.minorReviewPages,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get majorReviewJuz => $composableBuilder(
    column: $table.majorReviewJuz,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get majorReviewThumns => $composableBuilder(
    column: $table.majorReviewThumns,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PlansTableOrderingComposer
    extends Composer<_$AppDatabase, $PlansTable> {
  $$PlansTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get studentId => $composableBuilder(
    column: $table.studentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startSurah => $composableBuilder(
    column: $table.startSurah,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startAyah => $composableBuilder(
    column: $table.startAyah,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get dailyNewAyahs => $composableBuilder(
    column: $table.dailyNewAyahs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get dailyNewLines => $composableBuilder(
    column: $table.dailyNewLines,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get dailyNewThumns => $composableBuilder(
    column: $table.dailyNewThumns,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get minorReviewPages => $composableBuilder(
    column: $table.minorReviewPages,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get majorReviewJuz => $composableBuilder(
    column: $table.majorReviewJuz,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get majorReviewThumns => $composableBuilder(
    column: $table.majorReviewThumns,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlansTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlansTable> {
  $$PlansTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get studentId =>
      $composableBuilder(column: $table.studentId, builder: (column) => column);

  GeneratedColumn<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumn<int> get startSurah => $composableBuilder(
    column: $table.startSurah,
    builder: (column) => column,
  );

  GeneratedColumn<int> get startAyah =>
      $composableBuilder(column: $table.startAyah, builder: (column) => column);

  GeneratedColumn<double> get dailyNewAyahs => $composableBuilder(
    column: $table.dailyNewAyahs,
    builder: (column) => column,
  );

  GeneratedColumn<double> get dailyNewLines => $composableBuilder(
    column: $table.dailyNewLines,
    builder: (column) => column,
  );

  GeneratedColumn<double> get dailyNewThumns => $composableBuilder(
    column: $table.dailyNewThumns,
    builder: (column) => column,
  );

  GeneratedColumn<double> get minorReviewPages => $composableBuilder(
    column: $table.minorReviewPages,
    builder: (column) => column,
  );

  GeneratedColumn<double> get majorReviewJuz => $composableBuilder(
    column: $table.majorReviewJuz,
    builder: (column) => column,
  );

  GeneratedColumn<double> get majorReviewThumns => $composableBuilder(
    column: $table.majorReviewThumns,
    builder: (column) => column,
  );
}

class $$PlansTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlansTable,
          Plan,
          $$PlansTableFilterComposer,
          $$PlansTableOrderingComposer,
          $$PlansTableAnnotationComposer,
          $$PlansTableCreateCompanionBuilder,
          $$PlansTableUpdateCompanionBuilder,
          (Plan, BaseReferences<_$AppDatabase, $PlansTable, Plan>),
          Plan,
          PrefetchHooks Function()
        > {
  $$PlansTableTableManager(_$AppDatabase db, $PlansTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlansTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlansTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlansTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> studentId = const Value.absent(),
                Value<String> direction = const Value.absent(),
                Value<int> startSurah = const Value.absent(),
                Value<int> startAyah = const Value.absent(),
                Value<double?> dailyNewAyahs = const Value.absent(),
                Value<double?> dailyNewLines = const Value.absent(),
                Value<double?> dailyNewThumns = const Value.absent(),
                Value<double?> minorReviewPages = const Value.absent(),
                Value<double?> majorReviewJuz = const Value.absent(),
                Value<double?> majorReviewThumns = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlansCompanion(
                studentId: studentId,
                direction: direction,
                startSurah: startSurah,
                startAyah: startAyah,
                dailyNewAyahs: dailyNewAyahs,
                dailyNewLines: dailyNewLines,
                dailyNewThumns: dailyNewThumns,
                minorReviewPages: minorReviewPages,
                majorReviewJuz: majorReviewJuz,
                majorReviewThumns: majorReviewThumns,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String studentId,
                required String direction,
                required int startSurah,
                required int startAyah,
                Value<double?> dailyNewAyahs = const Value.absent(),
                Value<double?> dailyNewLines = const Value.absent(),
                Value<double?> dailyNewThumns = const Value.absent(),
                Value<double?> minorReviewPages = const Value.absent(),
                Value<double?> majorReviewJuz = const Value.absent(),
                Value<double?> majorReviewThumns = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlansCompanion.insert(
                studentId: studentId,
                direction: direction,
                startSurah: startSurah,
                startAyah: startAyah,
                dailyNewAyahs: dailyNewAyahs,
                dailyNewLines: dailyNewLines,
                dailyNewThumns: dailyNewThumns,
                minorReviewPages: minorReviewPages,
                majorReviewJuz: majorReviewJuz,
                majorReviewThumns: majorReviewThumns,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlansTable, Plan>(table),
                  BaseReferences<_$AppDatabase, $PlansTable, Plan>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PlansTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlansTable,
      Plan,
      $$PlansTableFilterComposer,
      $$PlansTableOrderingComposer,
      $$PlansTableAnnotationComposer,
      $$PlansTableCreateCompanionBuilder,
      $$PlansTableUpdateCompanionBuilder,
      (Plan, BaseReferences<_$AppDatabase, $PlansTable, Plan>),
      Plan,
      PrefetchHooks Function()
    >;
typedef $$RecitationEventsTableCreateCompanionBuilder =
    RecitationEventsCompanion Function({
      required String id,
      required String studentId,
      required String halaqaId,
      Value<String?> teacherMembershipId,
      required String type,
      Value<String?> correctsEventId,
      required String mushafEditionId,
      Value<int?> sessionSlot,
      required int fromSurah,
      required int fromAyah,
      required int toSurah,
      required int toAyah,
      required int grade,
      Value<String> errorTags,
      Value<String?> note,
      required String recordedAt,
      Value<String?> receivedAt,
      Value<int> rowid,
    });
typedef $$RecitationEventsTableUpdateCompanionBuilder =
    RecitationEventsCompanion Function({
      Value<String> id,
      Value<String> studentId,
      Value<String> halaqaId,
      Value<String?> teacherMembershipId,
      Value<String> type,
      Value<String?> correctsEventId,
      Value<String> mushafEditionId,
      Value<int?> sessionSlot,
      Value<int> fromSurah,
      Value<int> fromAyah,
      Value<int> toSurah,
      Value<int> toAyah,
      Value<int> grade,
      Value<String> errorTags,
      Value<String?> note,
      Value<String> recordedAt,
      Value<String?> receivedAt,
      Value<int> rowid,
    });

class $$RecitationEventsTableFilterComposer
    extends Composer<_$AppDatabase, $RecitationEventsTable> {
  $$RecitationEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get studentId => $composableBuilder(
    column: $table.studentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get halaqaId => $composableBuilder(
    column: $table.halaqaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get teacherMembershipId => $composableBuilder(
    column: $table.teacherMembershipId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get correctsEventId => $composableBuilder(
    column: $table.correctsEventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mushafEditionId => $composableBuilder(
    column: $table.mushafEditionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sessionSlot => $composableBuilder(
    column: $table.sessionSlot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fromSurah => $composableBuilder(
    column: $table.fromSurah,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fromAyah => $composableBuilder(
    column: $table.fromAyah,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get toSurah => $composableBuilder(
    column: $table.toSurah,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get toAyah => $composableBuilder(
    column: $table.toAyah,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get grade => $composableBuilder(
    column: $table.grade,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorTags => $composableBuilder(
    column: $table.errorTags,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RecitationEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $RecitationEventsTable> {
  $$RecitationEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get studentId => $composableBuilder(
    column: $table.studentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get halaqaId => $composableBuilder(
    column: $table.halaqaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get teacherMembershipId => $composableBuilder(
    column: $table.teacherMembershipId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get correctsEventId => $composableBuilder(
    column: $table.correctsEventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mushafEditionId => $composableBuilder(
    column: $table.mushafEditionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sessionSlot => $composableBuilder(
    column: $table.sessionSlot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fromSurah => $composableBuilder(
    column: $table.fromSurah,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fromAyah => $composableBuilder(
    column: $table.fromAyah,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get toSurah => $composableBuilder(
    column: $table.toSurah,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get toAyah => $composableBuilder(
    column: $table.toAyah,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get grade => $composableBuilder(
    column: $table.grade,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorTags => $composableBuilder(
    column: $table.errorTags,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RecitationEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RecitationEventsTable> {
  $$RecitationEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get studentId =>
      $composableBuilder(column: $table.studentId, builder: (column) => column);

  GeneratedColumn<String> get halaqaId =>
      $composableBuilder(column: $table.halaqaId, builder: (column) => column);

  GeneratedColumn<String> get teacherMembershipId => $composableBuilder(
    column: $table.teacherMembershipId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get correctsEventId => $composableBuilder(
    column: $table.correctsEventId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mushafEditionId => $composableBuilder(
    column: $table.mushafEditionId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sessionSlot => $composableBuilder(
    column: $table.sessionSlot,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fromSurah =>
      $composableBuilder(column: $table.fromSurah, builder: (column) => column);

  GeneratedColumn<int> get fromAyah =>
      $composableBuilder(column: $table.fromAyah, builder: (column) => column);

  GeneratedColumn<int> get toSurah =>
      $composableBuilder(column: $table.toSurah, builder: (column) => column);

  GeneratedColumn<int> get toAyah =>
      $composableBuilder(column: $table.toAyah, builder: (column) => column);

  GeneratedColumn<int> get grade =>
      $composableBuilder(column: $table.grade, builder: (column) => column);

  GeneratedColumn<String> get errorTags =>
      $composableBuilder(column: $table.errorTags, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => column,
  );
}

class $$RecitationEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RecitationEventsTable,
          RecitationEvent,
          $$RecitationEventsTableFilterComposer,
          $$RecitationEventsTableOrderingComposer,
          $$RecitationEventsTableAnnotationComposer,
          $$RecitationEventsTableCreateCompanionBuilder,
          $$RecitationEventsTableUpdateCompanionBuilder,
          (
            RecitationEvent,
            BaseReferences<
              _$AppDatabase,
              $RecitationEventsTable,
              RecitationEvent
            >,
          ),
          RecitationEvent,
          PrefetchHooks Function()
        > {
  $$RecitationEventsTableTableManager(
    _$AppDatabase db,
    $RecitationEventsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecitationEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecitationEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecitationEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> studentId = const Value.absent(),
                Value<String> halaqaId = const Value.absent(),
                Value<String?> teacherMembershipId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> correctsEventId = const Value.absent(),
                Value<String> mushafEditionId = const Value.absent(),
                Value<int?> sessionSlot = const Value.absent(),
                Value<int> fromSurah = const Value.absent(),
                Value<int> fromAyah = const Value.absent(),
                Value<int> toSurah = const Value.absent(),
                Value<int> toAyah = const Value.absent(),
                Value<int> grade = const Value.absent(),
                Value<String> errorTags = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> recordedAt = const Value.absent(),
                Value<String?> receivedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecitationEventsCompanion(
                id: id,
                studentId: studentId,
                halaqaId: halaqaId,
                teacherMembershipId: teacherMembershipId,
                type: type,
                correctsEventId: correctsEventId,
                mushafEditionId: mushafEditionId,
                sessionSlot: sessionSlot,
                fromSurah: fromSurah,
                fromAyah: fromAyah,
                toSurah: toSurah,
                toAyah: toAyah,
                grade: grade,
                errorTags: errorTags,
                note: note,
                recordedAt: recordedAt,
                receivedAt: receivedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String studentId,
                required String halaqaId,
                Value<String?> teacherMembershipId = const Value.absent(),
                required String type,
                Value<String?> correctsEventId = const Value.absent(),
                required String mushafEditionId,
                Value<int?> sessionSlot = const Value.absent(),
                required int fromSurah,
                required int fromAyah,
                required int toSurah,
                required int toAyah,
                required int grade,
                Value<String> errorTags = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required String recordedAt,
                Value<String?> receivedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecitationEventsCompanion.insert(
                id: id,
                studentId: studentId,
                halaqaId: halaqaId,
                teacherMembershipId: teacherMembershipId,
                type: type,
                correctsEventId: correctsEventId,
                mushafEditionId: mushafEditionId,
                sessionSlot: sessionSlot,
                fromSurah: fromSurah,
                fromAyah: fromAyah,
                toSurah: toSurah,
                toAyah: toAyah,
                grade: grade,
                errorTags: errorTags,
                note: note,
                recordedAt: recordedAt,
                receivedAt: receivedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RecitationEventsTable, RecitationEvent>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $RecitationEventsTable,
                    RecitationEvent
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RecitationEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RecitationEventsTable,
      RecitationEvent,
      $$RecitationEventsTableFilterComposer,
      $$RecitationEventsTableOrderingComposer,
      $$RecitationEventsTableAnnotationComposer,
      $$RecitationEventsTableCreateCompanionBuilder,
      $$RecitationEventsTableUpdateCompanionBuilder,
      (
        RecitationEvent,
        BaseReferences<_$AppDatabase, $RecitationEventsTable, RecitationEvent>,
      ),
      RecitationEvent,
      PrefetchHooks Function()
    >;
typedef $$AttendanceEventsTableCreateCompanionBuilder =
    AttendanceEventsCompanion Function({
      required String id,
      required String studentId,
      required String halaqaId,
      required String sessionDate,
      required int sessionSlot,
      required String status,
      required String recordedAt,
      Value<String?> receivedAt,
      Value<int> rowid,
    });
typedef $$AttendanceEventsTableUpdateCompanionBuilder =
    AttendanceEventsCompanion Function({
      Value<String> id,
      Value<String> studentId,
      Value<String> halaqaId,
      Value<String> sessionDate,
      Value<int> sessionSlot,
      Value<String> status,
      Value<String> recordedAt,
      Value<String?> receivedAt,
      Value<int> rowid,
    });

class $$AttendanceEventsTableFilterComposer
    extends Composer<_$AppDatabase, $AttendanceEventsTable> {
  $$AttendanceEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get studentId => $composableBuilder(
    column: $table.studentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get halaqaId => $composableBuilder(
    column: $table.halaqaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionDate => $composableBuilder(
    column: $table.sessionDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sessionSlot => $composableBuilder(
    column: $table.sessionSlot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AttendanceEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $AttendanceEventsTable> {
  $$AttendanceEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get studentId => $composableBuilder(
    column: $table.studentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get halaqaId => $composableBuilder(
    column: $table.halaqaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionDate => $composableBuilder(
    column: $table.sessionDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sessionSlot => $composableBuilder(
    column: $table.sessionSlot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AttendanceEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AttendanceEventsTable> {
  $$AttendanceEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get studentId =>
      $composableBuilder(column: $table.studentId, builder: (column) => column);

  GeneratedColumn<String> get halaqaId =>
      $composableBuilder(column: $table.halaqaId, builder: (column) => column);

  GeneratedColumn<String> get sessionDate => $composableBuilder(
    column: $table.sessionDate,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sessionSlot => $composableBuilder(
    column: $table.sessionSlot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => column,
  );
}

class $$AttendanceEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AttendanceEventsTable,
          AttendanceEvent,
          $$AttendanceEventsTableFilterComposer,
          $$AttendanceEventsTableOrderingComposer,
          $$AttendanceEventsTableAnnotationComposer,
          $$AttendanceEventsTableCreateCompanionBuilder,
          $$AttendanceEventsTableUpdateCompanionBuilder,
          (
            AttendanceEvent,
            BaseReferences<
              _$AppDatabase,
              $AttendanceEventsTable,
              AttendanceEvent
            >,
          ),
          AttendanceEvent,
          PrefetchHooks Function()
        > {
  $$AttendanceEventsTableTableManager(
    _$AppDatabase db,
    $AttendanceEventsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AttendanceEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AttendanceEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AttendanceEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> studentId = const Value.absent(),
                Value<String> halaqaId = const Value.absent(),
                Value<String> sessionDate = const Value.absent(),
                Value<int> sessionSlot = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> recordedAt = const Value.absent(),
                Value<String?> receivedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AttendanceEventsCompanion(
                id: id,
                studentId: studentId,
                halaqaId: halaqaId,
                sessionDate: sessionDate,
                sessionSlot: sessionSlot,
                status: status,
                recordedAt: recordedAt,
                receivedAt: receivedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String studentId,
                required String halaqaId,
                required String sessionDate,
                required int sessionSlot,
                required String status,
                required String recordedAt,
                Value<String?> receivedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AttendanceEventsCompanion.insert(
                id: id,
                studentId: studentId,
                halaqaId: halaqaId,
                sessionDate: sessionDate,
                sessionSlot: sessionSlot,
                status: status,
                recordedAt: recordedAt,
                receivedAt: receivedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AttendanceEventsTable, AttendanceEvent>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AttendanceEventsTable,
                    AttendanceEvent
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AttendanceEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AttendanceEventsTable,
      AttendanceEvent,
      $$AttendanceEventsTableFilterComposer,
      $$AttendanceEventsTableOrderingComposer,
      $$AttendanceEventsTableAnnotationComposer,
      $$AttendanceEventsTableCreateCompanionBuilder,
      $$AttendanceEventsTableUpdateCompanionBuilder,
      (
        AttendanceEvent,
        BaseReferences<_$AppDatabase, $AttendanceEventsTable, AttendanceEvent>,
      ),
      AttendanceEvent,
      PrefetchHooks Function()
    >;
typedef $$FeatureFlagsTableCreateCompanionBuilder =
    FeatureFlagsCompanion Function({
      required String feature,
      required bool enabled,
      Value<int> rowid,
    });
typedef $$FeatureFlagsTableUpdateCompanionBuilder =
    FeatureFlagsCompanion Function({
      Value<String> feature,
      Value<bool> enabled,
      Value<int> rowid,
    });

class $$FeatureFlagsTableFilterComposer
    extends Composer<_$AppDatabase, $FeatureFlagsTable> {
  $$FeatureFlagsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get feature => $composableBuilder(
    column: $table.feature,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FeatureFlagsTableOrderingComposer
    extends Composer<_$AppDatabase, $FeatureFlagsTable> {
  $$FeatureFlagsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get feature => $composableBuilder(
    column: $table.feature,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FeatureFlagsTableAnnotationComposer
    extends Composer<_$AppDatabase, $FeatureFlagsTable> {
  $$FeatureFlagsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get feature =>
      $composableBuilder(column: $table.feature, builder: (column) => column);

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);
}

class $$FeatureFlagsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FeatureFlagsTable,
          FeatureFlag,
          $$FeatureFlagsTableFilterComposer,
          $$FeatureFlagsTableOrderingComposer,
          $$FeatureFlagsTableAnnotationComposer,
          $$FeatureFlagsTableCreateCompanionBuilder,
          $$FeatureFlagsTableUpdateCompanionBuilder,
          (
            FeatureFlag,
            BaseReferences<_$AppDatabase, $FeatureFlagsTable, FeatureFlag>,
          ),
          FeatureFlag,
          PrefetchHooks Function()
        > {
  $$FeatureFlagsTableTableManager(_$AppDatabase db, $FeatureFlagsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FeatureFlagsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FeatureFlagsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FeatureFlagsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> feature = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FeatureFlagsCompanion(
                feature: feature,
                enabled: enabled,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String feature,
                required bool enabled,
                Value<int> rowid = const Value.absent(),
              }) => FeatureFlagsCompanion.insert(
                feature: feature,
                enabled: enabled,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FeatureFlagsTable, FeatureFlag>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $FeatureFlagsTable,
                    FeatureFlag
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FeatureFlagsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FeatureFlagsTable,
      FeatureFlag,
      $$FeatureFlagsTableFilterComposer,
      $$FeatureFlagsTableOrderingComposer,
      $$FeatureFlagsTableAnnotationComposer,
      $$FeatureFlagsTableCreateCompanionBuilder,
      $$FeatureFlagsTableUpdateCompanionBuilder,
      (
        FeatureFlag,
        BaseReferences<_$AppDatabase, $FeatureFlagsTable, FeatureFlag>,
      ),
      FeatureFlag,
      PrefetchHooks Function()
    >;
typedef $$OutboxTableCreateCompanionBuilder = OutboxCompanion Function({
  Value<int> seq,
  required String entityType,
  required String entityId,
  required String payload,
  required int createdAtMs,
  Value<int> attempts,
  Value<String?> lastError,
});
typedef $$OutboxTableUpdateCompanionBuilder = OutboxCompanion Function({
  Value<int> seq,
  Value<String> entityType,
  Value<String> entityId,
  Value<String> payload,
  Value<int> createdAtMs,
  Value<int> attempts,
  Value<String?> lastError,
});

class $$OutboxTableFilterComposer
    extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OutboxTableOrderingComposer
    extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutboxTableAnnotationComposer
    extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get seq =>
      $composableBuilder(column: $table.seq, builder: (column) => column);

  GeneratedColumn<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);
}

class $$OutboxTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutboxTable,
          OutboxData,
          $$OutboxTableFilterComposer,
          $$OutboxTableOrderingComposer,
          $$OutboxTableAnnotationComposer,
          $$OutboxTableCreateCompanionBuilder,
          $$OutboxTableUpdateCompanionBuilder,
          (OutboxData, BaseReferences<_$AppDatabase, $OutboxTable, OutboxData>),
          OutboxData,
          PrefetchHooks Function()
        > {
  $$OutboxTableTableManager(_$AppDatabase db, $OutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
              }) => OutboxCompanion(
                seq: seq,
                entityType: entityType,
                entityId: entityId,
                payload: payload,
                createdAtMs: createdAtMs,
                attempts: attempts,
                lastError: lastError,
              ),
          createCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                required String entityType,
                required String entityId,
                required String payload,
                required int createdAtMs,
                Value<int> attempts = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
              }) => OutboxCompanion.insert(
                seq: seq,
                entityType: entityType,
                entityId: entityId,
                payload: payload,
                createdAtMs: createdAtMs,
                attempts: attempts,
                lastError: lastError,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutboxTable, OutboxData>(table),
                  BaseReferences<_$AppDatabase, $OutboxTable, OutboxData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutboxTable,
      OutboxData,
      $$OutboxTableFilterComposer,
      $$OutboxTableOrderingComposer,
      $$OutboxTableAnnotationComposer,
      $$OutboxTableCreateCompanionBuilder,
      $$OutboxTableUpdateCompanionBuilder,
      (OutboxData, BaseReferences<_$AppDatabase, $OutboxTable, OutboxData>),
      OutboxData,
      PrefetchHooks Function()
    >;
typedef $$SyncStateEntriesTableCreateCompanionBuilder =
    SyncStateEntriesCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$SyncStateEntriesTableUpdateCompanionBuilder =
    SyncStateEntriesCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$SyncStateEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $SyncStateEntriesTable> {
  $$SyncStateEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncStateEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncStateEntriesTable> {
  $$SyncStateEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncStateEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncStateEntriesTable> {
  $$SyncStateEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SyncStateEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncStateEntriesTable,
          SyncStateEntry,
          $$SyncStateEntriesTableFilterComposer,
          $$SyncStateEntriesTableOrderingComposer,
          $$SyncStateEntriesTableAnnotationComposer,
          $$SyncStateEntriesTableCreateCompanionBuilder,
          $$SyncStateEntriesTableUpdateCompanionBuilder,
          (
            SyncStateEntry,
            BaseReferences<
              _$AppDatabase,
              $SyncStateEntriesTable,
              SyncStateEntry
            >,
          ),
          SyncStateEntry,
          PrefetchHooks Function()
        > {
  $$SyncStateEntriesTableTableManager(
    _$AppDatabase db,
    $SyncStateEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncStateEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncStateEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncStateEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SyncStateEntriesCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => SyncStateEntriesCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncStateEntriesTable, SyncStateEntry>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncStateEntriesTable,
                    SyncStateEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncStateEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncStateEntriesTable,
      SyncStateEntry,
      $$SyncStateEntriesTableFilterComposer,
      $$SyncStateEntriesTableOrderingComposer,
      $$SyncStateEntriesTableAnnotationComposer,
      $$SyncStateEntriesTableCreateCompanionBuilder,
      $$SyncStateEntriesTableUpdateCompanionBuilder,
      (
        SyncStateEntry,
        BaseReferences<_$AppDatabase, $SyncStateEntriesTable, SyncStateEntry>,
      ),
      SyncStateEntry,
      PrefetchHooks Function()
    >;
typedef $$PendingExamResultsTableCreateCompanionBuilder =
    PendingExamResultsCompanion Function({
      required String id,
      required String payload,
      required String createdAt,
      Value<int> rowid,
    });
typedef $$PendingExamResultsTableUpdateCompanionBuilder =
    PendingExamResultsCompanion Function({
      Value<String> id,
      Value<String> payload,
      Value<String> createdAt,
      Value<int> rowid,
    });

class $$PendingExamResultsTableFilterComposer
    extends Composer<_$AppDatabase, $PendingExamResultsTable> {
  $$PendingExamResultsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingExamResultsTableOrderingComposer
    extends Composer<_$AppDatabase, $PendingExamResultsTable> {
  $$PendingExamResultsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingExamResultsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PendingExamResultsTable> {
  $$PendingExamResultsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$PendingExamResultsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PendingExamResultsTable,
          PendingExamResult,
          $$PendingExamResultsTableFilterComposer,
          $$PendingExamResultsTableOrderingComposer,
          $$PendingExamResultsTableAnnotationComposer,
          $$PendingExamResultsTableCreateCompanionBuilder,
          $$PendingExamResultsTableUpdateCompanionBuilder,
          (
            PendingExamResult,
            BaseReferences<
              _$AppDatabase,
              $PendingExamResultsTable,
              PendingExamResult
            >,
          ),
          PendingExamResult,
          PrefetchHooks Function()
        > {
  $$PendingExamResultsTableTableManager(
    _$AppDatabase db,
    $PendingExamResultsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingExamResultsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingExamResultsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingExamResultsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingExamResultsCompanion(
                id: id,
                payload: payload,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String payload,
                required String createdAt,
                Value<int> rowid = const Value.absent(),
              }) => PendingExamResultsCompanion.insert(
                id: id,
                payload: payload,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PendingExamResultsTable, PendingExamResult>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $PendingExamResultsTable,
                    PendingExamResult
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingExamResultsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PendingExamResultsTable,
      PendingExamResult,
      $$PendingExamResultsTableFilterComposer,
      $$PendingExamResultsTableOrderingComposer,
      $$PendingExamResultsTableAnnotationComposer,
      $$PendingExamResultsTableCreateCompanionBuilder,
      $$PendingExamResultsTableUpdateCompanionBuilder,
      (
        PendingExamResult,
        BaseReferences<
          _$AppDatabase,
          $PendingExamResultsTable,
          PendingExamResult
        >,
      ),
      PendingExamResult,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$LocalMetaEntriesTableTableManager get localMetaEntries =>
      $$LocalMetaEntriesTableTableManager(_db, _db.localMetaEntries);
  $$HalaqatTableTableManager get halaqat =>
      $$HalaqatTableTableManager(_db, _db.halaqat);
  $$StudentsTableTableManager get students =>
      $$StudentsTableTableManager(_db, _db.students);
  $$EnrollmentsTableTableManager get enrollments =>
      $$EnrollmentsTableTableManager(_db, _db.enrollments);
  $$PlansTableTableManager get plans =>
      $$PlansTableTableManager(_db, _db.plans);
  $$RecitationEventsTableTableManager get recitationEvents =>
      $$RecitationEventsTableTableManager(_db, _db.recitationEvents);
  $$AttendanceEventsTableTableManager get attendanceEvents =>
      $$AttendanceEventsTableTableManager(_db, _db.attendanceEvents);
  $$FeatureFlagsTableTableManager get featureFlags =>
      $$FeatureFlagsTableTableManager(_db, _db.featureFlags);
  $$OutboxTableTableManager get outbox =>
      $$OutboxTableTableManager(_db, _db.outbox);
  $$SyncStateEntriesTableTableManager get syncStateEntries =>
      $$SyncStateEntriesTableTableManager(_db, _db.syncStateEntries);
  $$PendingExamResultsTableTableManager get pendingExamResults =>
      $$PendingExamResultsTableTableManager(_db, _db.pendingExamResults);
}
