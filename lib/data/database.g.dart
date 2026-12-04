// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $RawEventsTable extends RawEvents with TableInfo<$RawEventsTable, RawEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RawEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _packageNameMeta = const VerificationMeta('packageName');
  @override
  late final GeneratedColumn<String> packageName = GeneratedColumn<String>(
    'package_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _classNameMeta = const VerificationMeta('className');
  @override
  late final GeneratedColumn<String> className = GeneratedColumn<String>(
    'class_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<int> type = GeneratedColumn<int>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timestampMeta = const VerificationMeta('timestamp');
  @override
  late final GeneratedColumn<int> timestamp = GeneratedColumn<int>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, packageName, className, type, timestamp];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'raw_events';
  @override
  VerificationContext validateIntegrity(Insertable<RawEvent> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('package_name')) {
      context.handle(
        _packageNameMeta,
        packageName.isAcceptableOrUnknown(data['package_name']!, _packageNameMeta),
      );
    } else if (isInserting) {
      context.missing(_packageNameMeta);
    }
    if (data.containsKey('class_name')) {
      context.handle(
        _classNameMeta,
        className.isAcceptableOrUnknown(data['class_name']!, _classNameMeta),
      );
    }
    if (data.containsKey('type')) {
      context.handle(_typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {timestamp, packageName, className, type},
  ];
  @override
  RawEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RawEvent(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      packageName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_name'],
      )!,
      className: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}class_name'],
      )!,
      type: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}type'])!,
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}timestamp'],
      )!,
    );
  }

  @override
  $RawEventsTable createAlias(String alias) {
    return $RawEventsTable(attachedDatabase, alias);
  }
}

class RawEvent extends DataClass implements Insertable<RawEvent> {
  final int id;
  final String packageName;
  final String className;
  final int type;

  /// Millisekunden seit 1970 (UTC)
  final int timestamp;
  const RawEvent({
    required this.id,
    required this.packageName,
    required this.className,
    required this.type,
    required this.timestamp,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['package_name'] = Variable<String>(packageName);
    map['class_name'] = Variable<String>(className);
    map['type'] = Variable<int>(type);
    map['timestamp'] = Variable<int>(timestamp);
    return map;
  }

  RawEventsCompanion toCompanion(bool nullToAbsent) {
    return RawEventsCompanion(
      id: Value(id),
      packageName: Value(packageName),
      className: Value(className),
      type: Value(type),
      timestamp: Value(timestamp),
    );
  }

  factory RawEvent.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RawEvent(
      id: serializer.fromJson<int>(json['id']),
      packageName: serializer.fromJson<String>(json['packageName']),
      className: serializer.fromJson<String>(json['className']),
      type: serializer.fromJson<int>(json['type']),
      timestamp: serializer.fromJson<int>(json['timestamp']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'packageName': serializer.toJson<String>(packageName),
      'className': serializer.toJson<String>(className),
      'type': serializer.toJson<int>(type),
      'timestamp': serializer.toJson<int>(timestamp),
    };
  }

  RawEvent copyWith({int? id, String? packageName, String? className, int? type, int? timestamp}) =>
      RawEvent(
        id: id ?? this.id,
        packageName: packageName ?? this.packageName,
        className: className ?? this.className,
        type: type ?? this.type,
        timestamp: timestamp ?? this.timestamp,
      );
  RawEvent copyWithCompanion(RawEventsCompanion data) {
    return RawEvent(
      id: data.id.present ? data.id.value : this.id,
      packageName: data.packageName.present ? data.packageName.value : this.packageName,
      className: data.className.present ? data.className.value : this.className,
      type: data.type.present ? data.type.value : this.type,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RawEvent(')
          ..write('id: $id, ')
          ..write('packageName: $packageName, ')
          ..write('className: $className, ')
          ..write('type: $type, ')
          ..write('timestamp: $timestamp')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, packageName, className, type, timestamp);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RawEvent &&
          other.id == this.id &&
          other.packageName == this.packageName &&
          other.className == this.className &&
          other.type == this.type &&
          other.timestamp == this.timestamp);
}

class RawEventsCompanion extends UpdateCompanion<RawEvent> {
  final Value<int> id;
  final Value<String> packageName;
  final Value<String> className;
  final Value<int> type;
  final Value<int> timestamp;
  const RawEventsCompanion({
    this.id = const Value.absent(),
    this.packageName = const Value.absent(),
    this.className = const Value.absent(),
    this.type = const Value.absent(),
    this.timestamp = const Value.absent(),
  });
  RawEventsCompanion.insert({
    this.id = const Value.absent(),
    required String packageName,
    this.className = const Value.absent(),
    required int type,
    required int timestamp,
  }) : packageName = Value(packageName),
       type = Value(type),
       timestamp = Value(timestamp);
  static Insertable<RawEvent> custom({
    Expression<int>? id,
    Expression<String>? packageName,
    Expression<String>? className,
    Expression<int>? type,
    Expression<int>? timestamp,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (packageName != null) 'package_name': packageName,
      if (className != null) 'class_name': className,
      if (type != null) 'type': type,
      if (timestamp != null) 'timestamp': timestamp,
    });
  }

  RawEventsCompanion copyWith({
    Value<int>? id,
    Value<String>? packageName,
    Value<String>? className,
    Value<int>? type,
    Value<int>? timestamp,
  }) {
    return RawEventsCompanion(
      id: id ?? this.id,
      packageName: packageName ?? this.packageName,
      className: className ?? this.className,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (packageName.present) {
      map['package_name'] = Variable<String>(packageName.value);
    }
    if (className.present) {
      map['class_name'] = Variable<String>(className.value);
    }
    if (type.present) {
      map['type'] = Variable<int>(type.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<int>(timestamp.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RawEventsCompanion(')
          ..write('id: $id, ')
          ..write('packageName: $packageName, ')
          ..write('className: $className, ')
          ..write('type: $type, ')
          ..write('timestamp: $timestamp')
          ..write(')'))
        .toString();
  }
}

class $AppsTable extends Apps with TableInfo<$AppsTable, App> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _packageNameMeta = const VerificationMeta('packageName');
  @override
  late final GeneratedColumn<String> packageName = GeneratedColumn<String>(
    'package_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta('category');
  @override
  late final GeneratedColumn<int> category = GeneratedColumn<int>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(-1),
  );
  static const VerificationMeta _isSystemMeta = const VerificationMeta('isSystem');
  @override
  late final GeneratedColumn<bool> isSystem = GeneratedColumn<bool>(
    'is_system',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_system" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isLauncherMeta = const VerificationMeta('isLauncher');
  @override
  late final GeneratedColumn<bool> isLauncher = GeneratedColumn<bool>(
    'is_launcher',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_launcher" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hintMeta = const VerificationMeta('hint');
  @override
  late final GeneratedColumn<String> hint = GeneratedColumn<String>(
    'hint',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [packageName, label, category, isSystem, isLauncher, hint];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'apps';
  @override
  VerificationContext validateIntegrity(Insertable<App> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('package_name')) {
      context.handle(
        _packageNameMeta,
        packageName.isAcceptableOrUnknown(data['package_name']!, _packageNameMeta),
      );
    } else if (isInserting) {
      context.missing(_packageNameMeta);
    }
    if (data.containsKey('label')) {
      context.handle(_labelMeta, label.isAcceptableOrUnknown(data['label']!, _labelMeta));
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('is_system')) {
      context.handle(
        _isSystemMeta,
        isSystem.isAcceptableOrUnknown(data['is_system']!, _isSystemMeta),
      );
    }
    if (data.containsKey('is_launcher')) {
      context.handle(
        _isLauncherMeta,
        isLauncher.isAcceptableOrUnknown(data['is_launcher']!, _isLauncherMeta),
      );
    }
    if (data.containsKey('hint')) {
      context.handle(_hintMeta, hint.isAcceptableOrUnknown(data['hint']!, _hintMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {packageName};
  @override
  App map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return App(
      packageName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_name'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category'],
      )!,
      isSystem: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_system'],
      )!,
      isLauncher: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_launcher'],
      )!,
      hint: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}hint']),
    );
  }

  @override
  $AppsTable createAlias(String alias) {
    return $AppsTable(attachedDatabase, alias);
  }
}

class App extends DataClass implements Insertable<App> {
  final String packageName;
  final String label;
  final int category;
  final bool isSystem;

  /// Standard-Startbildschirm (seit Schema 2)
  final bool isLauncher;

  /// Rolle laut System für die Kategorie-Erkennung (seit Schema 7)
  final String? hint;
  const App({
    required this.packageName,
    required this.label,
    required this.category,
    required this.isSystem,
    required this.isLauncher,
    this.hint,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['package_name'] = Variable<String>(packageName);
    map['label'] = Variable<String>(label);
    map['category'] = Variable<int>(category);
    map['is_system'] = Variable<bool>(isSystem);
    map['is_launcher'] = Variable<bool>(isLauncher);
    if (!nullToAbsent || hint != null) {
      map['hint'] = Variable<String>(hint);
    }
    return map;
  }

  AppsCompanion toCompanion(bool nullToAbsent) {
    return AppsCompanion(
      packageName: Value(packageName),
      label: Value(label),
      category: Value(category),
      isSystem: Value(isSystem),
      isLauncher: Value(isLauncher),
      hint: hint == null && nullToAbsent ? const Value.absent() : Value(hint),
    );
  }

  factory App.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return App(
      packageName: serializer.fromJson<String>(json['packageName']),
      label: serializer.fromJson<String>(json['label']),
      category: serializer.fromJson<int>(json['category']),
      isSystem: serializer.fromJson<bool>(json['isSystem']),
      isLauncher: serializer.fromJson<bool>(json['isLauncher']),
      hint: serializer.fromJson<String?>(json['hint']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'packageName': serializer.toJson<String>(packageName),
      'label': serializer.toJson<String>(label),
      'category': serializer.toJson<int>(category),
      'isSystem': serializer.toJson<bool>(isSystem),
      'isLauncher': serializer.toJson<bool>(isLauncher),
      'hint': serializer.toJson<String?>(hint),
    };
  }

  App copyWith({
    String? packageName,
    String? label,
    int? category,
    bool? isSystem,
    bool? isLauncher,
    Value<String?> hint = const Value.absent(),
  }) => App(
    packageName: packageName ?? this.packageName,
    label: label ?? this.label,
    category: category ?? this.category,
    isSystem: isSystem ?? this.isSystem,
    isLauncher: isLauncher ?? this.isLauncher,
    hint: hint.present ? hint.value : this.hint,
  );
  App copyWithCompanion(AppsCompanion data) {
    return App(
      packageName: data.packageName.present ? data.packageName.value : this.packageName,
      label: data.label.present ? data.label.value : this.label,
      category: data.category.present ? data.category.value : this.category,
      isSystem: data.isSystem.present ? data.isSystem.value : this.isSystem,
      isLauncher: data.isLauncher.present ? data.isLauncher.value : this.isLauncher,
      hint: data.hint.present ? data.hint.value : this.hint,
    );
  }

  @override
  String toString() {
    return (StringBuffer('App(')
          ..write('packageName: $packageName, ')
          ..write('label: $label, ')
          ..write('category: $category, ')
          ..write('isSystem: $isSystem, ')
          ..write('isLauncher: $isLauncher, ')
          ..write('hint: $hint')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(packageName, label, category, isSystem, isLauncher, hint);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is App &&
          other.packageName == this.packageName &&
          other.label == this.label &&
          other.category == this.category &&
          other.isSystem == this.isSystem &&
          other.isLauncher == this.isLauncher &&
          other.hint == this.hint);
}

class AppsCompanion extends UpdateCompanion<App> {
  final Value<String> packageName;
  final Value<String> label;
  final Value<int> category;
  final Value<bool> isSystem;
  final Value<bool> isLauncher;
  final Value<String?> hint;
  final Value<int> rowid;
  const AppsCompanion({
    this.packageName = const Value.absent(),
    this.label = const Value.absent(),
    this.category = const Value.absent(),
    this.isSystem = const Value.absent(),
    this.isLauncher = const Value.absent(),
    this.hint = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppsCompanion.insert({
    required String packageName,
    required String label,
    this.category = const Value.absent(),
    this.isSystem = const Value.absent(),
    this.isLauncher = const Value.absent(),
    this.hint = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : packageName = Value(packageName),
       label = Value(label);
  static Insertable<App> custom({
    Expression<String>? packageName,
    Expression<String>? label,
    Expression<int>? category,
    Expression<bool>? isSystem,
    Expression<bool>? isLauncher,
    Expression<String>? hint,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (packageName != null) 'package_name': packageName,
      if (label != null) 'label': label,
      if (category != null) 'category': category,
      if (isSystem != null) 'is_system': isSystem,
      if (isLauncher != null) 'is_launcher': isLauncher,
      if (hint != null) 'hint': hint,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppsCompanion copyWith({
    Value<String>? packageName,
    Value<String>? label,
    Value<int>? category,
    Value<bool>? isSystem,
    Value<bool>? isLauncher,
    Value<String?>? hint,
    Value<int>? rowid,
  }) {
    return AppsCompanion(
      packageName: packageName ?? this.packageName,
      label: label ?? this.label,
      category: category ?? this.category,
      isSystem: isSystem ?? this.isSystem,
      isLauncher: isLauncher ?? this.isLauncher,
      hint: hint ?? this.hint,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (packageName.present) {
      map['package_name'] = Variable<String>(packageName.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (category.present) {
      map['category'] = Variable<int>(category.value);
    }
    if (isSystem.present) {
      map['is_system'] = Variable<bool>(isSystem.value);
    }
    if (isLauncher.present) {
      map['is_launcher'] = Variable<bool>(isLauncher.value);
    }
    if (hint.present) {
      map['hint'] = Variable<String>(hint.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppsCompanion(')
          ..write('packageName: $packageName, ')
          ..write('label: $label, ')
          ..write('category: $category, ')
          ..write('isSystem: $isSystem, ')
          ..write('isLauncher: $isLauncher, ')
          ..write('hint: $hint, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MetaTable extends Meta with TableInfo<$MetaTable, MetaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MetaTable(this.attachedDatabase, [this._alias]);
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
  static const String $name = 'meta';
  @override
  VerificationContext validateIntegrity(Insertable<MetaData> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(_keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(_valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  MetaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MetaData(
      key: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $MetaTable createAlias(String alias) {
    return $MetaTable(attachedDatabase, alias);
  }
}

class MetaData extends DataClass implements Insertable<MetaData> {
  final String key;
  final String value;
  const MetaData({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  MetaCompanion toCompanion(bool nullToAbsent) {
    return MetaCompanion(key: Value(key), value: Value(value));
  }

  factory MetaData.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MetaData(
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

  MetaData copyWith({String? key, String? value}) =>
      MetaData(key: key ?? this.key, value: value ?? this.value);
  MetaData copyWithCompanion(MetaCompanion data) {
    return MetaData(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MetaData(')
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
      (other is MetaData && other.key == this.key && other.value == this.value);
}

class MetaCompanion extends UpdateCompanion<MetaData> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const MetaCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MetaCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<MetaData> custom({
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

  MetaCompanion copyWith({Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return MetaCompanion(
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
    return (StringBuffer('MetaCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SessionsTable extends Sessions with TableInfo<$SessionsTable, StoredSession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _dayKeyMeta = const VerificationMeta('dayKey');
  @override
  late final GeneratedColumn<int> dayKey = GeneratedColumn<int>(
    'day_key',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _packageNameMeta = const VerificationMeta('packageName');
  @override
  late final GeneratedColumn<String> packageName = GeneratedColumn<String>(
    'package_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startMeta = const VerificationMeta('start');
  @override
  late final GeneratedColumn<int> start = GeneratedColumn<int>(
    'start',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endMeta = const VerificationMeta('end');
  @override
  late final GeneratedColumn<int> end = GeneratedColumn<int>(
    'end',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<int> type = GeneratedColumn<int>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, dayKey, packageName, start, end, type];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoredSession> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('day_key')) {
      context.handle(_dayKeyMeta, dayKey.isAcceptableOrUnknown(data['day_key']!, _dayKeyMeta));
    } else if (isInserting) {
      context.missing(_dayKeyMeta);
    }
    if (data.containsKey('package_name')) {
      context.handle(
        _packageNameMeta,
        packageName.isAcceptableOrUnknown(data['package_name']!, _packageNameMeta),
      );
    } else if (isInserting) {
      context.missing(_packageNameMeta);
    }
    if (data.containsKey('start')) {
      context.handle(_startMeta, start.isAcceptableOrUnknown(data['start']!, _startMeta));
    } else if (isInserting) {
      context.missing(_startMeta);
    }
    if (data.containsKey('end')) {
      context.handle(_endMeta, end.isAcceptableOrUnknown(data['end']!, _endMeta));
    } else if (isInserting) {
      context.missing(_endMeta);
    }
    if (data.containsKey('type')) {
      context.handle(_typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StoredSession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoredSession(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      dayKey: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day_key'],
      )!,
      packageName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_name'],
      )!,
      start: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}start'])!,
      end: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}end'])!,
      type: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}type'])!,
    );
  }

  @override
  $SessionsTable createAlias(String alias) {
    return $SessionsTable(attachedDatabase, alias);
  }
}

class StoredSession extends DataClass implements Insertable<StoredSession> {
  final int id;

  /// Tag als Zahl, z. B. 20261201
  final int dayKey;
  final String packageName;
  final int start;
  final int end;

  /// 0 = aktiv, 1 = Hintergrund-Dienst (Index von SessionType)
  final int type;
  const StoredSession({
    required this.id,
    required this.dayKey,
    required this.packageName,
    required this.start,
    required this.end,
    required this.type,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['day_key'] = Variable<int>(dayKey);
    map['package_name'] = Variable<String>(packageName);
    map['start'] = Variable<int>(start);
    map['end'] = Variable<int>(end);
    map['type'] = Variable<int>(type);
    return map;
  }

  SessionsCompanion toCompanion(bool nullToAbsent) {
    return SessionsCompanion(
      id: Value(id),
      dayKey: Value(dayKey),
      packageName: Value(packageName),
      start: Value(start),
      end: Value(end),
      type: Value(type),
    );
  }

  factory StoredSession.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoredSession(
      id: serializer.fromJson<int>(json['id']),
      dayKey: serializer.fromJson<int>(json['dayKey']),
      packageName: serializer.fromJson<String>(json['packageName']),
      start: serializer.fromJson<int>(json['start']),
      end: serializer.fromJson<int>(json['end']),
      type: serializer.fromJson<int>(json['type']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'dayKey': serializer.toJson<int>(dayKey),
      'packageName': serializer.toJson<String>(packageName),
      'start': serializer.toJson<int>(start),
      'end': serializer.toJson<int>(end),
      'type': serializer.toJson<int>(type),
    };
  }

  StoredSession copyWith({
    int? id,
    int? dayKey,
    String? packageName,
    int? start,
    int? end,
    int? type,
  }) => StoredSession(
    id: id ?? this.id,
    dayKey: dayKey ?? this.dayKey,
    packageName: packageName ?? this.packageName,
    start: start ?? this.start,
    end: end ?? this.end,
    type: type ?? this.type,
  );
  StoredSession copyWithCompanion(SessionsCompanion data) {
    return StoredSession(
      id: data.id.present ? data.id.value : this.id,
      dayKey: data.dayKey.present ? data.dayKey.value : this.dayKey,
      packageName: data.packageName.present ? data.packageName.value : this.packageName,
      start: data.start.present ? data.start.value : this.start,
      end: data.end.present ? data.end.value : this.end,
      type: data.type.present ? data.type.value : this.type,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredSession(')
          ..write('id: $id, ')
          ..write('dayKey: $dayKey, ')
          ..write('packageName: $packageName, ')
          ..write('start: $start, ')
          ..write('end: $end, ')
          ..write('type: $type')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, dayKey, packageName, start, end, type);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredSession &&
          other.id == this.id &&
          other.dayKey == this.dayKey &&
          other.packageName == this.packageName &&
          other.start == this.start &&
          other.end == this.end &&
          other.type == this.type);
}

class SessionsCompanion extends UpdateCompanion<StoredSession> {
  final Value<int> id;
  final Value<int> dayKey;
  final Value<String> packageName;
  final Value<int> start;
  final Value<int> end;
  final Value<int> type;
  const SessionsCompanion({
    this.id = const Value.absent(),
    this.dayKey = const Value.absent(),
    this.packageName = const Value.absent(),
    this.start = const Value.absent(),
    this.end = const Value.absent(),
    this.type = const Value.absent(),
  });
  SessionsCompanion.insert({
    this.id = const Value.absent(),
    required int dayKey,
    required String packageName,
    required int start,
    required int end,
    required int type,
  }) : dayKey = Value(dayKey),
       packageName = Value(packageName),
       start = Value(start),
       end = Value(end),
       type = Value(type);
  static Insertable<StoredSession> custom({
    Expression<int>? id,
    Expression<int>? dayKey,
    Expression<String>? packageName,
    Expression<int>? start,
    Expression<int>? end,
    Expression<int>? type,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (dayKey != null) 'day_key': dayKey,
      if (packageName != null) 'package_name': packageName,
      if (start != null) 'start': start,
      if (end != null) 'end': end,
      if (type != null) 'type': type,
    });
  }

  SessionsCompanion copyWith({
    Value<int>? id,
    Value<int>? dayKey,
    Value<String>? packageName,
    Value<int>? start,
    Value<int>? end,
    Value<int>? type,
  }) {
    return SessionsCompanion(
      id: id ?? this.id,
      dayKey: dayKey ?? this.dayKey,
      packageName: packageName ?? this.packageName,
      start: start ?? this.start,
      end: end ?? this.end,
      type: type ?? this.type,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (dayKey.present) {
      map['day_key'] = Variable<int>(dayKey.value);
    }
    if (packageName.present) {
      map['package_name'] = Variable<String>(packageName.value);
    }
    if (start.present) {
      map['start'] = Variable<int>(start.value);
    }
    if (end.present) {
      map['end'] = Variable<int>(end.value);
    }
    if (type.present) {
      map['type'] = Variable<int>(type.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionsCompanion(')
          ..write('id: $id, ')
          ..write('dayKey: $dayKey, ')
          ..write('packageName: $packageName, ')
          ..write('start: $start, ')
          ..write('end: $end, ')
          ..write('type: $type')
          ..write(')'))
        .toString();
  }
}

class $DailyAppStatsTable extends DailyAppStats with TableInfo<$DailyAppStatsTable, DailyAppStat> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailyAppStatsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dayKeyMeta = const VerificationMeta('dayKey');
  @override
  late final GeneratedColumn<int> dayKey = GeneratedColumn<int>(
    'day_key',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _packageNameMeta = const VerificationMeta('packageName');
  @override
  late final GeneratedColumn<String> packageName = GeneratedColumn<String>(
    'package_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _activeMsMeta = const VerificationMeta('activeMs');
  @override
  late final GeneratedColumn<int> activeMs = GeneratedColumn<int>(
    'active_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serviceMsMeta = const VerificationMeta('serviceMs');
  @override
  late final GeneratedColumn<int> serviceMs = GeneratedColumn<int>(
    'service_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _launchesMeta = const VerificationMeta('launches');
  @override
  late final GeneratedColumn<int> launches = GeneratedColumn<int>(
    'launches',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mediaMsMeta = const VerificationMeta('mediaMs');
  @override
  late final GeneratedColumn<int> mediaMs = GeneratedColumn<int>(
    'media_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _notificationsMeta = const VerificationMeta('notifications');
  @override
  late final GeneratedColumn<int> notifications = GeneratedColumn<int>(
    'notifications',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _mediaPlaysMeta = const VerificationMeta('mediaPlays');
  @override
  late final GeneratedColumn<int> mediaPlays = GeneratedColumn<int>(
    'media_plays',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _reactionMsMeta = const VerificationMeta('reactionMs');
  @override
  late final GeneratedColumn<int> reactionMs = GeneratedColumn<int>(
    'reaction_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _reactionsMeta = const VerificationMeta('reactions');
  @override
  late final GeneratedColumn<int> reactions = GeneratedColumn<int>(
    'reactions',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _scrollMarathonsMeta = const VerificationMeta('scrollMarathons');
  @override
  late final GeneratedColumn<int> scrollMarathons = GeneratedColumn<int>(
    'scroll_marathons',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    dayKey,
    packageName,
    activeMs,
    serviceMs,
    launches,
    mediaMs,
    notifications,
    mediaPlays,
    reactionMs,
    reactions,
    scrollMarathons,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_app_stats';
  @override
  VerificationContext validateIntegrity(
    Insertable<DailyAppStat> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('day_key')) {
      context.handle(_dayKeyMeta, dayKey.isAcceptableOrUnknown(data['day_key']!, _dayKeyMeta));
    } else if (isInserting) {
      context.missing(_dayKeyMeta);
    }
    if (data.containsKey('package_name')) {
      context.handle(
        _packageNameMeta,
        packageName.isAcceptableOrUnknown(data['package_name']!, _packageNameMeta),
      );
    } else if (isInserting) {
      context.missing(_packageNameMeta);
    }
    if (data.containsKey('active_ms')) {
      context.handle(
        _activeMsMeta,
        activeMs.isAcceptableOrUnknown(data['active_ms']!, _activeMsMeta),
      );
    } else if (isInserting) {
      context.missing(_activeMsMeta);
    }
    if (data.containsKey('service_ms')) {
      context.handle(
        _serviceMsMeta,
        serviceMs.isAcceptableOrUnknown(data['service_ms']!, _serviceMsMeta),
      );
    } else if (isInserting) {
      context.missing(_serviceMsMeta);
    }
    if (data.containsKey('launches')) {
      context.handle(
        _launchesMeta,
        launches.isAcceptableOrUnknown(data['launches']!, _launchesMeta),
      );
    } else if (isInserting) {
      context.missing(_launchesMeta);
    }
    if (data.containsKey('media_ms')) {
      context.handle(_mediaMsMeta, mediaMs.isAcceptableOrUnknown(data['media_ms']!, _mediaMsMeta));
    }
    if (data.containsKey('notifications')) {
      context.handle(
        _notificationsMeta,
        notifications.isAcceptableOrUnknown(data['notifications']!, _notificationsMeta),
      );
    }
    if (data.containsKey('media_plays')) {
      context.handle(
        _mediaPlaysMeta,
        mediaPlays.isAcceptableOrUnknown(data['media_plays']!, _mediaPlaysMeta),
      );
    }
    if (data.containsKey('reaction_ms')) {
      context.handle(
        _reactionMsMeta,
        reactionMs.isAcceptableOrUnknown(data['reaction_ms']!, _reactionMsMeta),
      );
    }
    if (data.containsKey('reactions')) {
      context.handle(
        _reactionsMeta,
        reactions.isAcceptableOrUnknown(data['reactions']!, _reactionsMeta),
      );
    }
    if (data.containsKey('scroll_marathons')) {
      context.handle(
        _scrollMarathonsMeta,
        scrollMarathons.isAcceptableOrUnknown(data['scroll_marathons']!, _scrollMarathonsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {dayKey, packageName};
  @override
  DailyAppStat map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DailyAppStat(
      dayKey: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day_key'],
      )!,
      packageName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_name'],
      )!,
      activeMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}active_ms'],
      )!,
      serviceMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}service_ms'],
      )!,
      launches: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}launches'],
      )!,
      mediaMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}media_ms'],
      )!,
      notifications: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}notifications'],
      )!,
      mediaPlays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}media_plays'],
      )!,
      reactionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reaction_ms'],
      )!,
      reactions: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reactions'],
      )!,
      scrollMarathons: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}scroll_marathons'],
      )!,
    );
  }

  @override
  $DailyAppStatsTable createAlias(String alias) {
    return $DailyAppStatsTable(attachedDatabase, alias);
  }
}

class DailyAppStat extends DataClass implements Insertable<DailyAppStat> {
  final int dayKey;
  final String packageName;
  final int activeMs;
  final int serviceMs;
  final int launches;

  /// Medienwiedergabe (seit Schema 4, M5)
  final int mediaMs;

  /// Anzahl Benachrichtigungen (seit Schema 5)
  final int notifications;

  /// Seit Schema 12: gestartete Wiedergaben, Reaktionszeit auf
  /// Benachrichtigungen (Summe ms + Anzahl), Scroll-Marathons
  final int mediaPlays;
  final int reactionMs;
  final int reactions;
  final int scrollMarathons;
  const DailyAppStat({
    required this.dayKey,
    required this.packageName,
    required this.activeMs,
    required this.serviceMs,
    required this.launches,
    required this.mediaMs,
    required this.notifications,
    required this.mediaPlays,
    required this.reactionMs,
    required this.reactions,
    required this.scrollMarathons,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['day_key'] = Variable<int>(dayKey);
    map['package_name'] = Variable<String>(packageName);
    map['active_ms'] = Variable<int>(activeMs);
    map['service_ms'] = Variable<int>(serviceMs);
    map['launches'] = Variable<int>(launches);
    map['media_ms'] = Variable<int>(mediaMs);
    map['notifications'] = Variable<int>(notifications);
    map['media_plays'] = Variable<int>(mediaPlays);
    map['reaction_ms'] = Variable<int>(reactionMs);
    map['reactions'] = Variable<int>(reactions);
    map['scroll_marathons'] = Variable<int>(scrollMarathons);
    return map;
  }

  DailyAppStatsCompanion toCompanion(bool nullToAbsent) {
    return DailyAppStatsCompanion(
      dayKey: Value(dayKey),
      packageName: Value(packageName),
      activeMs: Value(activeMs),
      serviceMs: Value(serviceMs),
      launches: Value(launches),
      mediaMs: Value(mediaMs),
      notifications: Value(notifications),
      mediaPlays: Value(mediaPlays),
      reactionMs: Value(reactionMs),
      reactions: Value(reactions),
      scrollMarathons: Value(scrollMarathons),
    );
  }

  factory DailyAppStat.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DailyAppStat(
      dayKey: serializer.fromJson<int>(json['dayKey']),
      packageName: serializer.fromJson<String>(json['packageName']),
      activeMs: serializer.fromJson<int>(json['activeMs']),
      serviceMs: serializer.fromJson<int>(json['serviceMs']),
      launches: serializer.fromJson<int>(json['launches']),
      mediaMs: serializer.fromJson<int>(json['mediaMs']),
      notifications: serializer.fromJson<int>(json['notifications']),
      mediaPlays: serializer.fromJson<int>(json['mediaPlays']),
      reactionMs: serializer.fromJson<int>(json['reactionMs']),
      reactions: serializer.fromJson<int>(json['reactions']),
      scrollMarathons: serializer.fromJson<int>(json['scrollMarathons']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'dayKey': serializer.toJson<int>(dayKey),
      'packageName': serializer.toJson<String>(packageName),
      'activeMs': serializer.toJson<int>(activeMs),
      'serviceMs': serializer.toJson<int>(serviceMs),
      'launches': serializer.toJson<int>(launches),
      'mediaMs': serializer.toJson<int>(mediaMs),
      'notifications': serializer.toJson<int>(notifications),
      'mediaPlays': serializer.toJson<int>(mediaPlays),
      'reactionMs': serializer.toJson<int>(reactionMs),
      'reactions': serializer.toJson<int>(reactions),
      'scrollMarathons': serializer.toJson<int>(scrollMarathons),
    };
  }

  DailyAppStat copyWith({
    int? dayKey,
    String? packageName,
    int? activeMs,
    int? serviceMs,
    int? launches,
    int? mediaMs,
    int? notifications,
    int? mediaPlays,
    int? reactionMs,
    int? reactions,
    int? scrollMarathons,
  }) => DailyAppStat(
    dayKey: dayKey ?? this.dayKey,
    packageName: packageName ?? this.packageName,
    activeMs: activeMs ?? this.activeMs,
    serviceMs: serviceMs ?? this.serviceMs,
    launches: launches ?? this.launches,
    mediaMs: mediaMs ?? this.mediaMs,
    notifications: notifications ?? this.notifications,
    mediaPlays: mediaPlays ?? this.mediaPlays,
    reactionMs: reactionMs ?? this.reactionMs,
    reactions: reactions ?? this.reactions,
    scrollMarathons: scrollMarathons ?? this.scrollMarathons,
  );
  DailyAppStat copyWithCompanion(DailyAppStatsCompanion data) {
    return DailyAppStat(
      dayKey: data.dayKey.present ? data.dayKey.value : this.dayKey,
      packageName: data.packageName.present ? data.packageName.value : this.packageName,
      activeMs: data.activeMs.present ? data.activeMs.value : this.activeMs,
      serviceMs: data.serviceMs.present ? data.serviceMs.value : this.serviceMs,
      launches: data.launches.present ? data.launches.value : this.launches,
      mediaMs: data.mediaMs.present ? data.mediaMs.value : this.mediaMs,
      notifications: data.notifications.present ? data.notifications.value : this.notifications,
      mediaPlays: data.mediaPlays.present ? data.mediaPlays.value : this.mediaPlays,
      reactionMs: data.reactionMs.present ? data.reactionMs.value : this.reactionMs,
      reactions: data.reactions.present ? data.reactions.value : this.reactions,
      scrollMarathons: data.scrollMarathons.present
          ? data.scrollMarathons.value
          : this.scrollMarathons,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DailyAppStat(')
          ..write('dayKey: $dayKey, ')
          ..write('packageName: $packageName, ')
          ..write('activeMs: $activeMs, ')
          ..write('serviceMs: $serviceMs, ')
          ..write('launches: $launches, ')
          ..write('mediaMs: $mediaMs, ')
          ..write('notifications: $notifications, ')
          ..write('mediaPlays: $mediaPlays, ')
          ..write('reactionMs: $reactionMs, ')
          ..write('reactions: $reactions, ')
          ..write('scrollMarathons: $scrollMarathons')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    dayKey,
    packageName,
    activeMs,
    serviceMs,
    launches,
    mediaMs,
    notifications,
    mediaPlays,
    reactionMs,
    reactions,
    scrollMarathons,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DailyAppStat &&
          other.dayKey == this.dayKey &&
          other.packageName == this.packageName &&
          other.activeMs == this.activeMs &&
          other.serviceMs == this.serviceMs &&
          other.launches == this.launches &&
          other.mediaMs == this.mediaMs &&
          other.notifications == this.notifications &&
          other.mediaPlays == this.mediaPlays &&
          other.reactionMs == this.reactionMs &&
          other.reactions == this.reactions &&
          other.scrollMarathons == this.scrollMarathons);
}

class DailyAppStatsCompanion extends UpdateCompanion<DailyAppStat> {
  final Value<int> dayKey;
  final Value<String> packageName;
  final Value<int> activeMs;
  final Value<int> serviceMs;
  final Value<int> launches;
  final Value<int> mediaMs;
  final Value<int> notifications;
  final Value<int> mediaPlays;
  final Value<int> reactionMs;
  final Value<int> reactions;
  final Value<int> scrollMarathons;
  final Value<int> rowid;
  const DailyAppStatsCompanion({
    this.dayKey = const Value.absent(),
    this.packageName = const Value.absent(),
    this.activeMs = const Value.absent(),
    this.serviceMs = const Value.absent(),
    this.launches = const Value.absent(),
    this.mediaMs = const Value.absent(),
    this.notifications = const Value.absent(),
    this.mediaPlays = const Value.absent(),
    this.reactionMs = const Value.absent(),
    this.reactions = const Value.absent(),
    this.scrollMarathons = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DailyAppStatsCompanion.insert({
    required int dayKey,
    required String packageName,
    required int activeMs,
    required int serviceMs,
    required int launches,
    this.mediaMs = const Value.absent(),
    this.notifications = const Value.absent(),
    this.mediaPlays = const Value.absent(),
    this.reactionMs = const Value.absent(),
    this.reactions = const Value.absent(),
    this.scrollMarathons = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : dayKey = Value(dayKey),
       packageName = Value(packageName),
       activeMs = Value(activeMs),
       serviceMs = Value(serviceMs),
       launches = Value(launches);
  static Insertable<DailyAppStat> custom({
    Expression<int>? dayKey,
    Expression<String>? packageName,
    Expression<int>? activeMs,
    Expression<int>? serviceMs,
    Expression<int>? launches,
    Expression<int>? mediaMs,
    Expression<int>? notifications,
    Expression<int>? mediaPlays,
    Expression<int>? reactionMs,
    Expression<int>? reactions,
    Expression<int>? scrollMarathons,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (dayKey != null) 'day_key': dayKey,
      if (packageName != null) 'package_name': packageName,
      if (activeMs != null) 'active_ms': activeMs,
      if (serviceMs != null) 'service_ms': serviceMs,
      if (launches != null) 'launches': launches,
      if (mediaMs != null) 'media_ms': mediaMs,
      if (notifications != null) 'notifications': notifications,
      if (mediaPlays != null) 'media_plays': mediaPlays,
      if (reactionMs != null) 'reaction_ms': reactionMs,
      if (reactions != null) 'reactions': reactions,
      if (scrollMarathons != null) 'scroll_marathons': scrollMarathons,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DailyAppStatsCompanion copyWith({
    Value<int>? dayKey,
    Value<String>? packageName,
    Value<int>? activeMs,
    Value<int>? serviceMs,
    Value<int>? launches,
    Value<int>? mediaMs,
    Value<int>? notifications,
    Value<int>? mediaPlays,
    Value<int>? reactionMs,
    Value<int>? reactions,
    Value<int>? scrollMarathons,
    Value<int>? rowid,
  }) {
    return DailyAppStatsCompanion(
      dayKey: dayKey ?? this.dayKey,
      packageName: packageName ?? this.packageName,
      activeMs: activeMs ?? this.activeMs,
      serviceMs: serviceMs ?? this.serviceMs,
      launches: launches ?? this.launches,
      mediaMs: mediaMs ?? this.mediaMs,
      notifications: notifications ?? this.notifications,
      mediaPlays: mediaPlays ?? this.mediaPlays,
      reactionMs: reactionMs ?? this.reactionMs,
      reactions: reactions ?? this.reactions,
      scrollMarathons: scrollMarathons ?? this.scrollMarathons,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (dayKey.present) {
      map['day_key'] = Variable<int>(dayKey.value);
    }
    if (packageName.present) {
      map['package_name'] = Variable<String>(packageName.value);
    }
    if (activeMs.present) {
      map['active_ms'] = Variable<int>(activeMs.value);
    }
    if (serviceMs.present) {
      map['service_ms'] = Variable<int>(serviceMs.value);
    }
    if (launches.present) {
      map['launches'] = Variable<int>(launches.value);
    }
    if (mediaMs.present) {
      map['media_ms'] = Variable<int>(mediaMs.value);
    }
    if (notifications.present) {
      map['notifications'] = Variable<int>(notifications.value);
    }
    if (mediaPlays.present) {
      map['media_plays'] = Variable<int>(mediaPlays.value);
    }
    if (reactionMs.present) {
      map['reaction_ms'] = Variable<int>(reactionMs.value);
    }
    if (reactions.present) {
      map['reactions'] = Variable<int>(reactions.value);
    }
    if (scrollMarathons.present) {
      map['scroll_marathons'] = Variable<int>(scrollMarathons.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DailyAppStatsCompanion(')
          ..write('dayKey: $dayKey, ')
          ..write('packageName: $packageName, ')
          ..write('activeMs: $activeMs, ')
          ..write('serviceMs: $serviceMs, ')
          ..write('launches: $launches, ')
          ..write('mediaMs: $mediaMs, ')
          ..write('notifications: $notifications, ')
          ..write('mediaPlays: $mediaPlays, ')
          ..write('reactionMs: $reactionMs, ')
          ..write('reactions: $reactions, ')
          ..write('scrollMarathons: $scrollMarathons, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DailyStatsTable extends DailyStats with TableInfo<$DailyStatsTable, DailyStat> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailyStatsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dayKeyMeta = const VerificationMeta('dayKey');
  @override
  late final GeneratedColumn<int> dayKey = GeneratedColumn<int>(
    'day_key',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _screenOnMsMeta = const VerificationMeta('screenOnMs');
  @override
  late final GeneratedColumn<int> screenOnMs = GeneratedColumn<int>(
    'screen_on_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _appTimeMsMeta = const VerificationMeta('appTimeMs');
  @override
  late final GeneratedColumn<int> appTimeMs = GeneratedColumn<int>(
    'app_time_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unlocksMeta = const VerificationMeta('unlocks');
  @override
  late final GeneratedColumn<int> unlocks = GeneratedColumn<int>(
    'unlocks',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _backgroundMsMeta = const VerificationMeta('backgroundMs');
  @override
  late final GeneratedColumn<int> backgroundMs = GeneratedColumn<int>(
    'background_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _computedAtMeta = const VerificationMeta('computedAt');
  @override
  late final GeneratedColumn<int> computedAt = GeneratedColumn<int>(
    'computed_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _longestSessionMsMeta = const VerificationMeta('longestSessionMs');
  @override
  late final GeneratedColumn<int> longestSessionMs = GeneratedColumn<int>(
    'longest_session_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nightMsMeta = const VerificationMeta('nightMs');
  @override
  late final GeneratedColumn<int> nightMs = GeneratedColumn<int>(
    'night_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _earlyMsMeta = const VerificationMeta('earlyMs');
  @override
  late final GeneratedColumn<int> earlyMs = GeneratedColumn<int>(
    'early_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _goldenMsMeta = const VerificationMeta('goldenMs');
  @override
  late final GeneratedColumn<int> goldenMs = GeneratedColumn<int>(
    'golden_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hourlySecMeta = const VerificationMeta('hourlySec');
  @override
  late final GeneratedColumn<String> hourlySec = GeneratedColumn<String>(
    'hourly_sec',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scrollMarathonsMeta = const VerificationMeta('scrollMarathons');
  @override
  late final GeneratedColumn<int> scrollMarathons = GeneratedColumn<int>(
    'scroll_marathons',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _longestScrollMsMeta = const VerificationMeta('longestScrollMs');
  @override
  late final GeneratedColumn<int> longestScrollMs = GeneratedColumn<int>(
    'longest_scroll_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _longestScrollPkgMeta = const VerificationMeta('longestScrollPkg');
  @override
  late final GeneratedColumn<String> longestScrollPkg = GeneratedColumn<String>(
    'longest_scroll_pkg',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    dayKey,
    screenOnMs,
    appTimeMs,
    unlocks,
    backgroundMs,
    computedAt,
    longestSessionMs,
    nightMs,
    earlyMs,
    goldenMs,
    hourlySec,
    scrollMarathons,
    longestScrollMs,
    longestScrollPkg,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_stats';
  @override
  VerificationContext validateIntegrity(
    Insertable<DailyStat> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('day_key')) {
      context.handle(_dayKeyMeta, dayKey.isAcceptableOrUnknown(data['day_key']!, _dayKeyMeta));
    }
    if (data.containsKey('screen_on_ms')) {
      context.handle(
        _screenOnMsMeta,
        screenOnMs.isAcceptableOrUnknown(data['screen_on_ms']!, _screenOnMsMeta),
      );
    } else if (isInserting) {
      context.missing(_screenOnMsMeta);
    }
    if (data.containsKey('app_time_ms')) {
      context.handle(
        _appTimeMsMeta,
        appTimeMs.isAcceptableOrUnknown(data['app_time_ms']!, _appTimeMsMeta),
      );
    } else if (isInserting) {
      context.missing(_appTimeMsMeta);
    }
    if (data.containsKey('unlocks')) {
      context.handle(_unlocksMeta, unlocks.isAcceptableOrUnknown(data['unlocks']!, _unlocksMeta));
    } else if (isInserting) {
      context.missing(_unlocksMeta);
    }
    if (data.containsKey('background_ms')) {
      context.handle(
        _backgroundMsMeta,
        backgroundMs.isAcceptableOrUnknown(data['background_ms']!, _backgroundMsMeta),
      );
    }
    if (data.containsKey('computed_at')) {
      context.handle(
        _computedAtMeta,
        computedAt.isAcceptableOrUnknown(data['computed_at']!, _computedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_computedAtMeta);
    }
    if (data.containsKey('longest_session_ms')) {
      context.handle(
        _longestSessionMsMeta,
        longestSessionMs.isAcceptableOrUnknown(data['longest_session_ms']!, _longestSessionMsMeta),
      );
    }
    if (data.containsKey('night_ms')) {
      context.handle(_nightMsMeta, nightMs.isAcceptableOrUnknown(data['night_ms']!, _nightMsMeta));
    }
    if (data.containsKey('early_ms')) {
      context.handle(_earlyMsMeta, earlyMs.isAcceptableOrUnknown(data['early_ms']!, _earlyMsMeta));
    }
    if (data.containsKey('golden_ms')) {
      context.handle(
        _goldenMsMeta,
        goldenMs.isAcceptableOrUnknown(data['golden_ms']!, _goldenMsMeta),
      );
    }
    if (data.containsKey('hourly_sec')) {
      context.handle(
        _hourlySecMeta,
        hourlySec.isAcceptableOrUnknown(data['hourly_sec']!, _hourlySecMeta),
      );
    }
    if (data.containsKey('scroll_marathons')) {
      context.handle(
        _scrollMarathonsMeta,
        scrollMarathons.isAcceptableOrUnknown(data['scroll_marathons']!, _scrollMarathonsMeta),
      );
    }
    if (data.containsKey('longest_scroll_ms')) {
      context.handle(
        _longestScrollMsMeta,
        longestScrollMs.isAcceptableOrUnknown(data['longest_scroll_ms']!, _longestScrollMsMeta),
      );
    }
    if (data.containsKey('longest_scroll_pkg')) {
      context.handle(
        _longestScrollPkgMeta,
        longestScrollPkg.isAcceptableOrUnknown(data['longest_scroll_pkg']!, _longestScrollPkgMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {dayKey};
  @override
  DailyStat map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DailyStat(
      dayKey: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day_key'],
      )!,
      screenOnMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}screen_on_ms'],
      )!,
      appTimeMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}app_time_ms'],
      )!,
      unlocks: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unlocks'],
      )!,
      backgroundMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}background_ms'],
      )!,
      computedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}computed_at'],
      )!,
      longestSessionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}longest_session_ms'],
      ),
      nightMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}night_ms'],
      ),
      earlyMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}early_ms'],
      ),
      goldenMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}golden_ms'],
      ),
      hourlySec: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hourly_sec'],
      ),
      scrollMarathons: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}scroll_marathons'],
      )!,
      longestScrollMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}longest_scroll_ms'],
      )!,
      longestScrollPkg: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}longest_scroll_pkg'],
      ),
    );
  }

  @override
  $DailyStatsTable createAlias(String alias) {
    return $DailyStatsTable(attachedDatabase, alias);
  }
}

class DailyStat extends DataClass implements Insertable<DailyStat> {
  final int dayKey;
  final int screenOnMs;

  /// Aktive Zeit aller Apps ohne Startbildschirm, Überlappungen einfach gezählt
  final int appTimeMs;
  final int unlocks;

  /// Hintergrund-Zeit aller Apps, gleichzeitige Dienste einfach gezählt
  /// (seit Schema 8)
  final int backgroundMs;

  /// Wann berechnet (ms seit 1970)
  final int computedAt;

  /// Vorberechnet für Erfolge und Tagesaufgaben (seit Schema 10; null =
  /// noch nicht berechnet, wird aus den Sitzungen nachgeholt):
  /// längste Sitzung, Nutzung 0–4 Uhr, 5–7 Uhr und in der goldenen Stunde.
  final int? longestSessionMs;
  final int? nightMs;
  final int? earlyMs;
  final int? goldenMs;

  /// App-Zeit pro Stunde (24 Werte in Sekunden, mit Komma getrennt; seit
  /// Schema 11, null = wird aus den Sitzungen nachgeholt). Für den Erfolg
  /// "Rund um die Uhr" (Zeit in bestimmten Tageszeiten).
  final String? hourlySec;

  /// Scroll-Marathons des Tages (seit Schema 12): Anzahl, längster und
  /// in welcher App
  final int scrollMarathons;
  final int longestScrollMs;
  final String? longestScrollPkg;
  const DailyStat({
    required this.dayKey,
    required this.screenOnMs,
    required this.appTimeMs,
    required this.unlocks,
    required this.backgroundMs,
    required this.computedAt,
    this.longestSessionMs,
    this.nightMs,
    this.earlyMs,
    this.goldenMs,
    this.hourlySec,
    required this.scrollMarathons,
    required this.longestScrollMs,
    this.longestScrollPkg,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['day_key'] = Variable<int>(dayKey);
    map['screen_on_ms'] = Variable<int>(screenOnMs);
    map['app_time_ms'] = Variable<int>(appTimeMs);
    map['unlocks'] = Variable<int>(unlocks);
    map['background_ms'] = Variable<int>(backgroundMs);
    map['computed_at'] = Variable<int>(computedAt);
    if (!nullToAbsent || longestSessionMs != null) {
      map['longest_session_ms'] = Variable<int>(longestSessionMs);
    }
    if (!nullToAbsent || nightMs != null) {
      map['night_ms'] = Variable<int>(nightMs);
    }
    if (!nullToAbsent || earlyMs != null) {
      map['early_ms'] = Variable<int>(earlyMs);
    }
    if (!nullToAbsent || goldenMs != null) {
      map['golden_ms'] = Variable<int>(goldenMs);
    }
    if (!nullToAbsent || hourlySec != null) {
      map['hourly_sec'] = Variable<String>(hourlySec);
    }
    map['scroll_marathons'] = Variable<int>(scrollMarathons);
    map['longest_scroll_ms'] = Variable<int>(longestScrollMs);
    if (!nullToAbsent || longestScrollPkg != null) {
      map['longest_scroll_pkg'] = Variable<String>(longestScrollPkg);
    }
    return map;
  }

  DailyStatsCompanion toCompanion(bool nullToAbsent) {
    return DailyStatsCompanion(
      dayKey: Value(dayKey),
      screenOnMs: Value(screenOnMs),
      appTimeMs: Value(appTimeMs),
      unlocks: Value(unlocks),
      backgroundMs: Value(backgroundMs),
      computedAt: Value(computedAt),
      longestSessionMs: longestSessionMs == null && nullToAbsent
          ? const Value.absent()
          : Value(longestSessionMs),
      nightMs: nightMs == null && nullToAbsent ? const Value.absent() : Value(nightMs),
      earlyMs: earlyMs == null && nullToAbsent ? const Value.absent() : Value(earlyMs),
      goldenMs: goldenMs == null && nullToAbsent ? const Value.absent() : Value(goldenMs),
      hourlySec: hourlySec == null && nullToAbsent ? const Value.absent() : Value(hourlySec),
      scrollMarathons: Value(scrollMarathons),
      longestScrollMs: Value(longestScrollMs),
      longestScrollPkg: longestScrollPkg == null && nullToAbsent
          ? const Value.absent()
          : Value(longestScrollPkg),
    );
  }

  factory DailyStat.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DailyStat(
      dayKey: serializer.fromJson<int>(json['dayKey']),
      screenOnMs: serializer.fromJson<int>(json['screenOnMs']),
      appTimeMs: serializer.fromJson<int>(json['appTimeMs']),
      unlocks: serializer.fromJson<int>(json['unlocks']),
      backgroundMs: serializer.fromJson<int>(json['backgroundMs']),
      computedAt: serializer.fromJson<int>(json['computedAt']),
      longestSessionMs: serializer.fromJson<int?>(json['longestSessionMs']),
      nightMs: serializer.fromJson<int?>(json['nightMs']),
      earlyMs: serializer.fromJson<int?>(json['earlyMs']),
      goldenMs: serializer.fromJson<int?>(json['goldenMs']),
      hourlySec: serializer.fromJson<String?>(json['hourlySec']),
      scrollMarathons: serializer.fromJson<int>(json['scrollMarathons']),
      longestScrollMs: serializer.fromJson<int>(json['longestScrollMs']),
      longestScrollPkg: serializer.fromJson<String?>(json['longestScrollPkg']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'dayKey': serializer.toJson<int>(dayKey),
      'screenOnMs': serializer.toJson<int>(screenOnMs),
      'appTimeMs': serializer.toJson<int>(appTimeMs),
      'unlocks': serializer.toJson<int>(unlocks),
      'backgroundMs': serializer.toJson<int>(backgroundMs),
      'computedAt': serializer.toJson<int>(computedAt),
      'longestSessionMs': serializer.toJson<int?>(longestSessionMs),
      'nightMs': serializer.toJson<int?>(nightMs),
      'earlyMs': serializer.toJson<int?>(earlyMs),
      'goldenMs': serializer.toJson<int?>(goldenMs),
      'hourlySec': serializer.toJson<String?>(hourlySec),
      'scrollMarathons': serializer.toJson<int>(scrollMarathons),
      'longestScrollMs': serializer.toJson<int>(longestScrollMs),
      'longestScrollPkg': serializer.toJson<String?>(longestScrollPkg),
    };
  }

  DailyStat copyWith({
    int? dayKey,
    int? screenOnMs,
    int? appTimeMs,
    int? unlocks,
    int? backgroundMs,
    int? computedAt,
    Value<int?> longestSessionMs = const Value.absent(),
    Value<int?> nightMs = const Value.absent(),
    Value<int?> earlyMs = const Value.absent(),
    Value<int?> goldenMs = const Value.absent(),
    Value<String?> hourlySec = const Value.absent(),
    int? scrollMarathons,
    int? longestScrollMs,
    Value<String?> longestScrollPkg = const Value.absent(),
  }) => DailyStat(
    dayKey: dayKey ?? this.dayKey,
    screenOnMs: screenOnMs ?? this.screenOnMs,
    appTimeMs: appTimeMs ?? this.appTimeMs,
    unlocks: unlocks ?? this.unlocks,
    backgroundMs: backgroundMs ?? this.backgroundMs,
    computedAt: computedAt ?? this.computedAt,
    longestSessionMs: longestSessionMs.present ? longestSessionMs.value : this.longestSessionMs,
    nightMs: nightMs.present ? nightMs.value : this.nightMs,
    earlyMs: earlyMs.present ? earlyMs.value : this.earlyMs,
    goldenMs: goldenMs.present ? goldenMs.value : this.goldenMs,
    hourlySec: hourlySec.present ? hourlySec.value : this.hourlySec,
    scrollMarathons: scrollMarathons ?? this.scrollMarathons,
    longestScrollMs: longestScrollMs ?? this.longestScrollMs,
    longestScrollPkg: longestScrollPkg.present ? longestScrollPkg.value : this.longestScrollPkg,
  );
  DailyStat copyWithCompanion(DailyStatsCompanion data) {
    return DailyStat(
      dayKey: data.dayKey.present ? data.dayKey.value : this.dayKey,
      screenOnMs: data.screenOnMs.present ? data.screenOnMs.value : this.screenOnMs,
      appTimeMs: data.appTimeMs.present ? data.appTimeMs.value : this.appTimeMs,
      unlocks: data.unlocks.present ? data.unlocks.value : this.unlocks,
      backgroundMs: data.backgroundMs.present ? data.backgroundMs.value : this.backgroundMs,
      computedAt: data.computedAt.present ? data.computedAt.value : this.computedAt,
      longestSessionMs: data.longestSessionMs.present
          ? data.longestSessionMs.value
          : this.longestSessionMs,
      nightMs: data.nightMs.present ? data.nightMs.value : this.nightMs,
      earlyMs: data.earlyMs.present ? data.earlyMs.value : this.earlyMs,
      goldenMs: data.goldenMs.present ? data.goldenMs.value : this.goldenMs,
      hourlySec: data.hourlySec.present ? data.hourlySec.value : this.hourlySec,
      scrollMarathons: data.scrollMarathons.present
          ? data.scrollMarathons.value
          : this.scrollMarathons,
      longestScrollMs: data.longestScrollMs.present
          ? data.longestScrollMs.value
          : this.longestScrollMs,
      longestScrollPkg: data.longestScrollPkg.present
          ? data.longestScrollPkg.value
          : this.longestScrollPkg,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DailyStat(')
          ..write('dayKey: $dayKey, ')
          ..write('screenOnMs: $screenOnMs, ')
          ..write('appTimeMs: $appTimeMs, ')
          ..write('unlocks: $unlocks, ')
          ..write('backgroundMs: $backgroundMs, ')
          ..write('computedAt: $computedAt, ')
          ..write('longestSessionMs: $longestSessionMs, ')
          ..write('nightMs: $nightMs, ')
          ..write('earlyMs: $earlyMs, ')
          ..write('goldenMs: $goldenMs, ')
          ..write('hourlySec: $hourlySec, ')
          ..write('scrollMarathons: $scrollMarathons, ')
          ..write('longestScrollMs: $longestScrollMs, ')
          ..write('longestScrollPkg: $longestScrollPkg')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    dayKey,
    screenOnMs,
    appTimeMs,
    unlocks,
    backgroundMs,
    computedAt,
    longestSessionMs,
    nightMs,
    earlyMs,
    goldenMs,
    hourlySec,
    scrollMarathons,
    longestScrollMs,
    longestScrollPkg,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DailyStat &&
          other.dayKey == this.dayKey &&
          other.screenOnMs == this.screenOnMs &&
          other.appTimeMs == this.appTimeMs &&
          other.unlocks == this.unlocks &&
          other.backgroundMs == this.backgroundMs &&
          other.computedAt == this.computedAt &&
          other.longestSessionMs == this.longestSessionMs &&
          other.nightMs == this.nightMs &&
          other.earlyMs == this.earlyMs &&
          other.goldenMs == this.goldenMs &&
          other.hourlySec == this.hourlySec &&
          other.scrollMarathons == this.scrollMarathons &&
          other.longestScrollMs == this.longestScrollMs &&
          other.longestScrollPkg == this.longestScrollPkg);
}

class DailyStatsCompanion extends UpdateCompanion<DailyStat> {
  final Value<int> dayKey;
  final Value<int> screenOnMs;
  final Value<int> appTimeMs;
  final Value<int> unlocks;
  final Value<int> backgroundMs;
  final Value<int> computedAt;
  final Value<int?> longestSessionMs;
  final Value<int?> nightMs;
  final Value<int?> earlyMs;
  final Value<int?> goldenMs;
  final Value<String?> hourlySec;
  final Value<int> scrollMarathons;
  final Value<int> longestScrollMs;
  final Value<String?> longestScrollPkg;
  const DailyStatsCompanion({
    this.dayKey = const Value.absent(),
    this.screenOnMs = const Value.absent(),
    this.appTimeMs = const Value.absent(),
    this.unlocks = const Value.absent(),
    this.backgroundMs = const Value.absent(),
    this.computedAt = const Value.absent(),
    this.longestSessionMs = const Value.absent(),
    this.nightMs = const Value.absent(),
    this.earlyMs = const Value.absent(),
    this.goldenMs = const Value.absent(),
    this.hourlySec = const Value.absent(),
    this.scrollMarathons = const Value.absent(),
    this.longestScrollMs = const Value.absent(),
    this.longestScrollPkg = const Value.absent(),
  });
  DailyStatsCompanion.insert({
    this.dayKey = const Value.absent(),
    required int screenOnMs,
    required int appTimeMs,
    required int unlocks,
    this.backgroundMs = const Value.absent(),
    required int computedAt,
    this.longestSessionMs = const Value.absent(),
    this.nightMs = const Value.absent(),
    this.earlyMs = const Value.absent(),
    this.goldenMs = const Value.absent(),
    this.hourlySec = const Value.absent(),
    this.scrollMarathons = const Value.absent(),
    this.longestScrollMs = const Value.absent(),
    this.longestScrollPkg = const Value.absent(),
  }) : screenOnMs = Value(screenOnMs),
       appTimeMs = Value(appTimeMs),
       unlocks = Value(unlocks),
       computedAt = Value(computedAt);
  static Insertable<DailyStat> custom({
    Expression<int>? dayKey,
    Expression<int>? screenOnMs,
    Expression<int>? appTimeMs,
    Expression<int>? unlocks,
    Expression<int>? backgroundMs,
    Expression<int>? computedAt,
    Expression<int>? longestSessionMs,
    Expression<int>? nightMs,
    Expression<int>? earlyMs,
    Expression<int>? goldenMs,
    Expression<String>? hourlySec,
    Expression<int>? scrollMarathons,
    Expression<int>? longestScrollMs,
    Expression<String>? longestScrollPkg,
  }) {
    return RawValuesInsertable({
      if (dayKey != null) 'day_key': dayKey,
      if (screenOnMs != null) 'screen_on_ms': screenOnMs,
      if (appTimeMs != null) 'app_time_ms': appTimeMs,
      if (unlocks != null) 'unlocks': unlocks,
      if (backgroundMs != null) 'background_ms': backgroundMs,
      if (computedAt != null) 'computed_at': computedAt,
      if (longestSessionMs != null) 'longest_session_ms': longestSessionMs,
      if (nightMs != null) 'night_ms': nightMs,
      if (earlyMs != null) 'early_ms': earlyMs,
      if (goldenMs != null) 'golden_ms': goldenMs,
      if (hourlySec != null) 'hourly_sec': hourlySec,
      if (scrollMarathons != null) 'scroll_marathons': scrollMarathons,
      if (longestScrollMs != null) 'longest_scroll_ms': longestScrollMs,
      if (longestScrollPkg != null) 'longest_scroll_pkg': longestScrollPkg,
    });
  }

  DailyStatsCompanion copyWith({
    Value<int>? dayKey,
    Value<int>? screenOnMs,
    Value<int>? appTimeMs,
    Value<int>? unlocks,
    Value<int>? backgroundMs,
    Value<int>? computedAt,
    Value<int?>? longestSessionMs,
    Value<int?>? nightMs,
    Value<int?>? earlyMs,
    Value<int?>? goldenMs,
    Value<String?>? hourlySec,
    Value<int>? scrollMarathons,
    Value<int>? longestScrollMs,
    Value<String?>? longestScrollPkg,
  }) {
    return DailyStatsCompanion(
      dayKey: dayKey ?? this.dayKey,
      screenOnMs: screenOnMs ?? this.screenOnMs,
      appTimeMs: appTimeMs ?? this.appTimeMs,
      unlocks: unlocks ?? this.unlocks,
      backgroundMs: backgroundMs ?? this.backgroundMs,
      computedAt: computedAt ?? this.computedAt,
      longestSessionMs: longestSessionMs ?? this.longestSessionMs,
      nightMs: nightMs ?? this.nightMs,
      earlyMs: earlyMs ?? this.earlyMs,
      goldenMs: goldenMs ?? this.goldenMs,
      hourlySec: hourlySec ?? this.hourlySec,
      scrollMarathons: scrollMarathons ?? this.scrollMarathons,
      longestScrollMs: longestScrollMs ?? this.longestScrollMs,
      longestScrollPkg: longestScrollPkg ?? this.longestScrollPkg,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (dayKey.present) {
      map['day_key'] = Variable<int>(dayKey.value);
    }
    if (screenOnMs.present) {
      map['screen_on_ms'] = Variable<int>(screenOnMs.value);
    }
    if (appTimeMs.present) {
      map['app_time_ms'] = Variable<int>(appTimeMs.value);
    }
    if (unlocks.present) {
      map['unlocks'] = Variable<int>(unlocks.value);
    }
    if (backgroundMs.present) {
      map['background_ms'] = Variable<int>(backgroundMs.value);
    }
    if (computedAt.present) {
      map['computed_at'] = Variable<int>(computedAt.value);
    }
    if (longestSessionMs.present) {
      map['longest_session_ms'] = Variable<int>(longestSessionMs.value);
    }
    if (nightMs.present) {
      map['night_ms'] = Variable<int>(nightMs.value);
    }
    if (earlyMs.present) {
      map['early_ms'] = Variable<int>(earlyMs.value);
    }
    if (goldenMs.present) {
      map['golden_ms'] = Variable<int>(goldenMs.value);
    }
    if (hourlySec.present) {
      map['hourly_sec'] = Variable<String>(hourlySec.value);
    }
    if (scrollMarathons.present) {
      map['scroll_marathons'] = Variable<int>(scrollMarathons.value);
    }
    if (longestScrollMs.present) {
      map['longest_scroll_ms'] = Variable<int>(longestScrollMs.value);
    }
    if (longestScrollPkg.present) {
      map['longest_scroll_pkg'] = Variable<String>(longestScrollPkg.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DailyStatsCompanion(')
          ..write('dayKey: $dayKey, ')
          ..write('screenOnMs: $screenOnMs, ')
          ..write('appTimeMs: $appTimeMs, ')
          ..write('unlocks: $unlocks, ')
          ..write('backgroundMs: $backgroundMs, ')
          ..write('computedAt: $computedAt, ')
          ..write('longestSessionMs: $longestSessionMs, ')
          ..write('nightMs: $nightMs, ')
          ..write('earlyMs: $earlyMs, ')
          ..write('goldenMs: $goldenMs, ')
          ..write('hourlySec: $hourlySec, ')
          ..write('scrollMarathons: $scrollMarathons, ')
          ..write('longestScrollMs: $longestScrollMs, ')
          ..write('longestScrollPkg: $longestScrollPkg')
          ..write(')'))
        .toString();
  }
}

class $AppLimitsTable extends AppLimits with TableInfo<$AppLimitsTable, AppLimit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppLimitsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _packageNameMeta = const VerificationMeta('packageName');
  @override
  late final GeneratedColumn<String> packageName = GeneratedColumn<String>(
    'package_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minutesPerDayMeta = const VerificationMeta('minutesPerDay');
  @override
  late final GeneratedColumn<int> minutesPerDay = GeneratedColumn<int>(
    'minutes_per_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [packageName, minutesPerDay];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_limits';
  @override
  VerificationContext validateIntegrity(Insertable<AppLimit> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('package_name')) {
      context.handle(
        _packageNameMeta,
        packageName.isAcceptableOrUnknown(data['package_name']!, _packageNameMeta),
      );
    } else if (isInserting) {
      context.missing(_packageNameMeta);
    }
    if (data.containsKey('minutes_per_day')) {
      context.handle(
        _minutesPerDayMeta,
        minutesPerDay.isAcceptableOrUnknown(data['minutes_per_day']!, _minutesPerDayMeta),
      );
    } else if (isInserting) {
      context.missing(_minutesPerDayMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {packageName};
  @override
  AppLimit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppLimit(
      packageName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_name'],
      )!,
      minutesPerDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minutes_per_day'],
      )!,
    );
  }

  @override
  $AppLimitsTable createAlias(String alias) {
    return $AppLimitsTable(attachedDatabase, alias);
  }
}

class AppLimit extends DataClass implements Insertable<AppLimit> {
  final String packageName;
  final int minutesPerDay;
  const AppLimit({required this.packageName, required this.minutesPerDay});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['package_name'] = Variable<String>(packageName);
    map['minutes_per_day'] = Variable<int>(minutesPerDay);
    return map;
  }

  AppLimitsCompanion toCompanion(bool nullToAbsent) {
    return AppLimitsCompanion(packageName: Value(packageName), minutesPerDay: Value(minutesPerDay));
  }

  factory AppLimit.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppLimit(
      packageName: serializer.fromJson<String>(json['packageName']),
      minutesPerDay: serializer.fromJson<int>(json['minutesPerDay']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'packageName': serializer.toJson<String>(packageName),
      'minutesPerDay': serializer.toJson<int>(minutesPerDay),
    };
  }

  AppLimit copyWith({String? packageName, int? minutesPerDay}) => AppLimit(
    packageName: packageName ?? this.packageName,
    minutesPerDay: minutesPerDay ?? this.minutesPerDay,
  );
  AppLimit copyWithCompanion(AppLimitsCompanion data) {
    return AppLimit(
      packageName: data.packageName.present ? data.packageName.value : this.packageName,
      minutesPerDay: data.minutesPerDay.present ? data.minutesPerDay.value : this.minutesPerDay,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppLimit(')
          ..write('packageName: $packageName, ')
          ..write('minutesPerDay: $minutesPerDay')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(packageName, minutesPerDay);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppLimit &&
          other.packageName == this.packageName &&
          other.minutesPerDay == this.minutesPerDay);
}

class AppLimitsCompanion extends UpdateCompanion<AppLimit> {
  final Value<String> packageName;
  final Value<int> minutesPerDay;
  final Value<int> rowid;
  const AppLimitsCompanion({
    this.packageName = const Value.absent(),
    this.minutesPerDay = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppLimitsCompanion.insert({
    required String packageName,
    required int minutesPerDay,
    this.rowid = const Value.absent(),
  }) : packageName = Value(packageName),
       minutesPerDay = Value(minutesPerDay);
  static Insertable<AppLimit> custom({
    Expression<String>? packageName,
    Expression<int>? minutesPerDay,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (packageName != null) 'package_name': packageName,
      if (minutesPerDay != null) 'minutes_per_day': minutesPerDay,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppLimitsCompanion copyWith({
    Value<String>? packageName,
    Value<int>? minutesPerDay,
    Value<int>? rowid,
  }) {
    return AppLimitsCompanion(
      packageName: packageName ?? this.packageName,
      minutesPerDay: minutesPerDay ?? this.minutesPerDay,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (packageName.present) {
      map['package_name'] = Variable<String>(packageName.value);
    }
    if (minutesPerDay.present) {
      map['minutes_per_day'] = Variable<int>(minutesPerDay.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppLimitsCompanion(')
          ..write('packageName: $packageName, ')
          ..write('minutesPerDay: $minutesPerDay, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NetworkUsagesTable extends NetworkUsages with TableInfo<$NetworkUsagesTable, NetworkDay> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NetworkUsagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dayKeyMeta = const VerificationMeta('dayKey');
  @override
  late final GeneratedColumn<int> dayKey = GeneratedColumn<int>(
    'day_key',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _packageNameMeta = const VerificationMeta('packageName');
  @override
  late final GeneratedColumn<String> packageName = GeneratedColumn<String>(
    'package_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _networkMeta = const VerificationMeta('network');
  @override
  late final GeneratedColumn<int> network = GeneratedColumn<int>(
    'network',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fgBytesMeta = const VerificationMeta('fgBytes');
  @override
  late final GeneratedColumn<int> fgBytes = GeneratedColumn<int>(
    'fg_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bgBytesMeta = const VerificationMeta('bgBytes');
  @override
  late final GeneratedColumn<int> bgBytes = GeneratedColumn<int>(
    'bg_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [dayKey, packageName, network, fgBytes, bgBytes];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'network_usages';
  @override
  VerificationContext validateIntegrity(
    Insertable<NetworkDay> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('day_key')) {
      context.handle(_dayKeyMeta, dayKey.isAcceptableOrUnknown(data['day_key']!, _dayKeyMeta));
    } else if (isInserting) {
      context.missing(_dayKeyMeta);
    }
    if (data.containsKey('package_name')) {
      context.handle(
        _packageNameMeta,
        packageName.isAcceptableOrUnknown(data['package_name']!, _packageNameMeta),
      );
    } else if (isInserting) {
      context.missing(_packageNameMeta);
    }
    if (data.containsKey('network')) {
      context.handle(_networkMeta, network.isAcceptableOrUnknown(data['network']!, _networkMeta));
    } else if (isInserting) {
      context.missing(_networkMeta);
    }
    if (data.containsKey('fg_bytes')) {
      context.handle(_fgBytesMeta, fgBytes.isAcceptableOrUnknown(data['fg_bytes']!, _fgBytesMeta));
    } else if (isInserting) {
      context.missing(_fgBytesMeta);
    }
    if (data.containsKey('bg_bytes')) {
      context.handle(_bgBytesMeta, bgBytes.isAcceptableOrUnknown(data['bg_bytes']!, _bgBytesMeta));
    } else if (isInserting) {
      context.missing(_bgBytesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {dayKey, packageName, network};
  @override
  NetworkDay map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NetworkDay(
      dayKey: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day_key'],
      )!,
      packageName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_name'],
      )!,
      network: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}network'],
      )!,
      fgBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fg_bytes'],
      )!,
      bgBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bg_bytes'],
      )!,
    );
  }

  @override
  $NetworkUsagesTable createAlias(String alias) {
    return $NetworkUsagesTable(attachedDatabase, alias);
  }
}

class NetworkDay extends DataClass implements Insertable<NetworkDay> {
  final int dayKey;
  final String packageName;

  /// 0 = WLAN, 1 = Mobil
  final int network;
  final int fgBytes;
  final int bgBytes;
  const NetworkDay({
    required this.dayKey,
    required this.packageName,
    required this.network,
    required this.fgBytes,
    required this.bgBytes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['day_key'] = Variable<int>(dayKey);
    map['package_name'] = Variable<String>(packageName);
    map['network'] = Variable<int>(network);
    map['fg_bytes'] = Variable<int>(fgBytes);
    map['bg_bytes'] = Variable<int>(bgBytes);
    return map;
  }

  NetworkUsagesCompanion toCompanion(bool nullToAbsent) {
    return NetworkUsagesCompanion(
      dayKey: Value(dayKey),
      packageName: Value(packageName),
      network: Value(network),
      fgBytes: Value(fgBytes),
      bgBytes: Value(bgBytes),
    );
  }

  factory NetworkDay.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NetworkDay(
      dayKey: serializer.fromJson<int>(json['dayKey']),
      packageName: serializer.fromJson<String>(json['packageName']),
      network: serializer.fromJson<int>(json['network']),
      fgBytes: serializer.fromJson<int>(json['fgBytes']),
      bgBytes: serializer.fromJson<int>(json['bgBytes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'dayKey': serializer.toJson<int>(dayKey),
      'packageName': serializer.toJson<String>(packageName),
      'network': serializer.toJson<int>(network),
      'fgBytes': serializer.toJson<int>(fgBytes),
      'bgBytes': serializer.toJson<int>(bgBytes),
    };
  }

  NetworkDay copyWith({
    int? dayKey,
    String? packageName,
    int? network,
    int? fgBytes,
    int? bgBytes,
  }) => NetworkDay(
    dayKey: dayKey ?? this.dayKey,
    packageName: packageName ?? this.packageName,
    network: network ?? this.network,
    fgBytes: fgBytes ?? this.fgBytes,
    bgBytes: bgBytes ?? this.bgBytes,
  );
  NetworkDay copyWithCompanion(NetworkUsagesCompanion data) {
    return NetworkDay(
      dayKey: data.dayKey.present ? data.dayKey.value : this.dayKey,
      packageName: data.packageName.present ? data.packageName.value : this.packageName,
      network: data.network.present ? data.network.value : this.network,
      fgBytes: data.fgBytes.present ? data.fgBytes.value : this.fgBytes,
      bgBytes: data.bgBytes.present ? data.bgBytes.value : this.bgBytes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NetworkDay(')
          ..write('dayKey: $dayKey, ')
          ..write('packageName: $packageName, ')
          ..write('network: $network, ')
          ..write('fgBytes: $fgBytes, ')
          ..write('bgBytes: $bgBytes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(dayKey, packageName, network, fgBytes, bgBytes);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NetworkDay &&
          other.dayKey == this.dayKey &&
          other.packageName == this.packageName &&
          other.network == this.network &&
          other.fgBytes == this.fgBytes &&
          other.bgBytes == this.bgBytes);
}

class NetworkUsagesCompanion extends UpdateCompanion<NetworkDay> {
  final Value<int> dayKey;
  final Value<String> packageName;
  final Value<int> network;
  final Value<int> fgBytes;
  final Value<int> bgBytes;
  final Value<int> rowid;
  const NetworkUsagesCompanion({
    this.dayKey = const Value.absent(),
    this.packageName = const Value.absent(),
    this.network = const Value.absent(),
    this.fgBytes = const Value.absent(),
    this.bgBytes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NetworkUsagesCompanion.insert({
    required int dayKey,
    required String packageName,
    required int network,
    required int fgBytes,
    required int bgBytes,
    this.rowid = const Value.absent(),
  }) : dayKey = Value(dayKey),
       packageName = Value(packageName),
       network = Value(network),
       fgBytes = Value(fgBytes),
       bgBytes = Value(bgBytes);
  static Insertable<NetworkDay> custom({
    Expression<int>? dayKey,
    Expression<String>? packageName,
    Expression<int>? network,
    Expression<int>? fgBytes,
    Expression<int>? bgBytes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (dayKey != null) 'day_key': dayKey,
      if (packageName != null) 'package_name': packageName,
      if (network != null) 'network': network,
      if (fgBytes != null) 'fg_bytes': fgBytes,
      if (bgBytes != null) 'bg_bytes': bgBytes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NetworkUsagesCompanion copyWith({
    Value<int>? dayKey,
    Value<String>? packageName,
    Value<int>? network,
    Value<int>? fgBytes,
    Value<int>? bgBytes,
    Value<int>? rowid,
  }) {
    return NetworkUsagesCompanion(
      dayKey: dayKey ?? this.dayKey,
      packageName: packageName ?? this.packageName,
      network: network ?? this.network,
      fgBytes: fgBytes ?? this.fgBytes,
      bgBytes: bgBytes ?? this.bgBytes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (dayKey.present) {
      map['day_key'] = Variable<int>(dayKey.value);
    }
    if (packageName.present) {
      map['package_name'] = Variable<String>(packageName.value);
    }
    if (network.present) {
      map['network'] = Variable<int>(network.value);
    }
    if (fgBytes.present) {
      map['fg_bytes'] = Variable<int>(fgBytes.value);
    }
    if (bgBytes.present) {
      map['bg_bytes'] = Variable<int>(bgBytes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NetworkUsagesCompanion(')
          ..write('dayKey: $dayKey, ')
          ..write('packageName: $packageName, ')
          ..write('network: $network, ')
          ..write('fgBytes: $fgBytes, ')
          ..write('bgBytes: $bgBytes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AchievementsTable extends Achievements
    with TableInfo<$AchievementsTable, UnlockedAchievement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AchievementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tierMeta = const VerificationMeta('tier');
  @override
  late final GeneratedColumn<int> tier = GeneratedColumn<int>(
    'tier',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unlockedAtMeta = const VerificationMeta('unlockedAt');
  @override
  late final GeneratedColumn<int> unlockedAt = GeneratedColumn<int>(
    'unlocked_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _claimedAtMeta = const VerificationMeta('claimedAt');
  @override
  late final GeneratedColumn<int> claimedAt = GeneratedColumn<int>(
    'claimed_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, tier, unlockedAt, claimedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'achievements';
  @override
  VerificationContext validateIntegrity(
    Insertable<UnlockedAchievement> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('tier')) {
      context.handle(_tierMeta, tier.isAcceptableOrUnknown(data['tier']!, _tierMeta));
    } else if (isInserting) {
      context.missing(_tierMeta);
    }
    if (data.containsKey('unlocked_at')) {
      context.handle(
        _unlockedAtMeta,
        unlockedAt.isAcceptableOrUnknown(data['unlocked_at']!, _unlockedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_unlockedAtMeta);
    }
    if (data.containsKey('claimed_at')) {
      context.handle(
        _claimedAtMeta,
        claimedAt.isAcceptableOrUnknown(data['claimed_at']!, _claimedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id, tier};
  @override
  UnlockedAchievement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UnlockedAchievement(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      tier: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}tier'])!,
      unlockedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unlocked_at'],
      )!,
      claimedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}claimed_at'],
      ),
    );
  }

  @override
  $AchievementsTable createAlias(String alias) {
    return $AchievementsTable(attachedDatabase, alias);
  }
}

class UnlockedAchievement extends DataClass implements Insertable<UnlockedAchievement> {
  final String id;
  final int tier;

  /// ms seit 1970
  final int unlockedAt;

  /// Wann abgeholt (ms seit 1970), null = noch nicht (seit Schema 9)
  final int? claimedAt;
  const UnlockedAchievement({
    required this.id,
    required this.tier,
    required this.unlockedAt,
    this.claimedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['tier'] = Variable<int>(tier);
    map['unlocked_at'] = Variable<int>(unlockedAt);
    if (!nullToAbsent || claimedAt != null) {
      map['claimed_at'] = Variable<int>(claimedAt);
    }
    return map;
  }

  AchievementsCompanion toCompanion(bool nullToAbsent) {
    return AchievementsCompanion(
      id: Value(id),
      tier: Value(tier),
      unlockedAt: Value(unlockedAt),
      claimedAt: claimedAt == null && nullToAbsent ? const Value.absent() : Value(claimedAt),
    );
  }

  factory UnlockedAchievement.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UnlockedAchievement(
      id: serializer.fromJson<String>(json['id']),
      tier: serializer.fromJson<int>(json['tier']),
      unlockedAt: serializer.fromJson<int>(json['unlockedAt']),
      claimedAt: serializer.fromJson<int?>(json['claimedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'tier': serializer.toJson<int>(tier),
      'unlockedAt': serializer.toJson<int>(unlockedAt),
      'claimedAt': serializer.toJson<int?>(claimedAt),
    };
  }

  UnlockedAchievement copyWith({
    String? id,
    int? tier,
    int? unlockedAt,
    Value<int?> claimedAt = const Value.absent(),
  }) => UnlockedAchievement(
    id: id ?? this.id,
    tier: tier ?? this.tier,
    unlockedAt: unlockedAt ?? this.unlockedAt,
    claimedAt: claimedAt.present ? claimedAt.value : this.claimedAt,
  );
  UnlockedAchievement copyWithCompanion(AchievementsCompanion data) {
    return UnlockedAchievement(
      id: data.id.present ? data.id.value : this.id,
      tier: data.tier.present ? data.tier.value : this.tier,
      unlockedAt: data.unlockedAt.present ? data.unlockedAt.value : this.unlockedAt,
      claimedAt: data.claimedAt.present ? data.claimedAt.value : this.claimedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UnlockedAchievement(')
          ..write('id: $id, ')
          ..write('tier: $tier, ')
          ..write('unlockedAt: $unlockedAt, ')
          ..write('claimedAt: $claimedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, tier, unlockedAt, claimedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UnlockedAchievement &&
          other.id == this.id &&
          other.tier == this.tier &&
          other.unlockedAt == this.unlockedAt &&
          other.claimedAt == this.claimedAt);
}

class AchievementsCompanion extends UpdateCompanion<UnlockedAchievement> {
  final Value<String> id;
  final Value<int> tier;
  final Value<int> unlockedAt;
  final Value<int?> claimedAt;
  final Value<int> rowid;
  const AchievementsCompanion({
    this.id = const Value.absent(),
    this.tier = const Value.absent(),
    this.unlockedAt = const Value.absent(),
    this.claimedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AchievementsCompanion.insert({
    required String id,
    required int tier,
    required int unlockedAt,
    this.claimedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       tier = Value(tier),
       unlockedAt = Value(unlockedAt);
  static Insertable<UnlockedAchievement> custom({
    Expression<String>? id,
    Expression<int>? tier,
    Expression<int>? unlockedAt,
    Expression<int>? claimedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (tier != null) 'tier': tier,
      if (unlockedAt != null) 'unlocked_at': unlockedAt,
      if (claimedAt != null) 'claimed_at': claimedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AchievementsCompanion copyWith({
    Value<String>? id,
    Value<int>? tier,
    Value<int>? unlockedAt,
    Value<int?>? claimedAt,
    Value<int>? rowid,
  }) {
    return AchievementsCompanion(
      id: id ?? this.id,
      tier: tier ?? this.tier,
      unlockedAt: unlockedAt ?? this.unlockedAt,
      claimedAt: claimedAt ?? this.claimedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (tier.present) {
      map['tier'] = Variable<int>(tier.value);
    }
    if (unlockedAt.present) {
      map['unlocked_at'] = Variable<int>(unlockedAt.value);
    }
    if (claimedAt.present) {
      map['claimed_at'] = Variable<int>(claimedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AchievementsCompanion(')
          ..write('id: $id, ')
          ..write('tier: $tier, ')
          ..write('unlockedAt: $unlockedAt, ')
          ..write('claimedAt: $claimedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoryChoicesTable extends CategoryChoices
    with TableInfo<$CategoryChoicesTable, CategoryChoice> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoryChoicesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _packageNameMeta = const VerificationMeta('packageName');
  @override
  late final GeneratedColumn<String> packageName = GeneratedColumn<String>(
    'package_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta('category');
  @override
  late final GeneratedColumn<int> category = GeneratedColumn<int>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [packageName, category];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'category_choices';
  @override
  VerificationContext validateIntegrity(
    Insertable<CategoryChoice> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('package_name')) {
      context.handle(
        _packageNameMeta,
        packageName.isAcceptableOrUnknown(data['package_name']!, _packageNameMeta),
      );
    } else if (isInserting) {
      context.missing(_packageNameMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {packageName};
  @override
  CategoryChoice map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryChoice(
      packageName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_name'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category'],
      )!,
    );
  }

  @override
  $CategoryChoicesTable createAlias(String alias) {
    return $CategoryChoicesTable(attachedDatabase, alias);
  }
}

class CategoryChoice extends DataClass implements Insertable<CategoryChoice> {
  final String packageName;
  final int category;
  const CategoryChoice({required this.packageName, required this.category});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['package_name'] = Variable<String>(packageName);
    map['category'] = Variable<int>(category);
    return map;
  }

  CategoryChoicesCompanion toCompanion(bool nullToAbsent) {
    return CategoryChoicesCompanion(packageName: Value(packageName), category: Value(category));
  }

  factory CategoryChoice.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryChoice(
      packageName: serializer.fromJson<String>(json['packageName']),
      category: serializer.fromJson<int>(json['category']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'packageName': serializer.toJson<String>(packageName),
      'category': serializer.toJson<int>(category),
    };
  }

  CategoryChoice copyWith({String? packageName, int? category}) => CategoryChoice(
    packageName: packageName ?? this.packageName,
    category: category ?? this.category,
  );
  CategoryChoice copyWithCompanion(CategoryChoicesCompanion data) {
    return CategoryChoice(
      packageName: data.packageName.present ? data.packageName.value : this.packageName,
      category: data.category.present ? data.category.value : this.category,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryChoice(')
          ..write('packageName: $packageName, ')
          ..write('category: $category')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(packageName, category);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryChoice &&
          other.packageName == this.packageName &&
          other.category == this.category);
}

class CategoryChoicesCompanion extends UpdateCompanion<CategoryChoice> {
  final Value<String> packageName;
  final Value<int> category;
  final Value<int> rowid;
  const CategoryChoicesCompanion({
    this.packageName = const Value.absent(),
    this.category = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoryChoicesCompanion.insert({
    required String packageName,
    required int category,
    this.rowid = const Value.absent(),
  }) : packageName = Value(packageName),
       category = Value(category);
  static Insertable<CategoryChoice> custom({
    Expression<String>? packageName,
    Expression<int>? category,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (packageName != null) 'package_name': packageName,
      if (category != null) 'category': category,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoryChoicesCompanion copyWith({
    Value<String>? packageName,
    Value<int>? category,
    Value<int>? rowid,
  }) {
    return CategoryChoicesCompanion(
      packageName: packageName ?? this.packageName,
      category: category ?? this.category,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (packageName.present) {
      map['package_name'] = Variable<String>(packageName.value);
    }
    if (category.present) {
      map['category'] = Variable<int>(category.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoryChoicesCompanion(')
          ..write('packageName: $packageName, ')
          ..write('category: $category, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CookieLedgerTable extends CookieLedger with TableInfo<$CookieLedgerTable, CookieEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CookieLedgerTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<int> at = GeneratedColumn<int>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _refMeta = const VerificationMeta('ref');
  @override
  late final GeneratedColumn<String> ref = GeneratedColumn<String>(
    'ref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, at, amount, reason, ref];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cookie_ledger';
  @override
  VerificationContext validateIntegrity(
    Insertable<CookieEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(_amountMeta, amount.isAcceptableOrUnknown(data['amount']!, _amountMeta));
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(_reasonMeta, reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta));
    } else if (isInserting) {
      context.missing(_reasonMeta);
    }
    if (data.containsKey('ref')) {
      context.handle(_refMeta, ref.isAcceptableOrUnknown(data['ref']!, _refMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CookieEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CookieEntry(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      at: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}at'])!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      )!,
      ref: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}ref']),
    );
  }

  @override
  $CookieLedgerTable createAlias(String alias) {
    return $CookieLedgerTable(attachedDatabase, alias);
  }
}

class CookieEntry extends DataClass implements Insertable<CookieEntry> {
  final int id;

  /// ms seit 1970
  final int at;

  /// Positiv = verdient, negativ = ausgegeben
  final int amount;

  /// Grund, z. B. "Nutzung", "Erfolg", "Level 6", "Kauf: Sunset"
  final String reason;

  /// Eindeutiger Schlüssel einer Gutschrift, z. B. "usage:20261202",
  /// "level:6", "claim:streak#2" (seit Schema 10). Verhindert doppelte
  /// Gutschriften, wenn App und Hintergrund-Job gleichzeitig rechnen.
  /// Käufe haben keinen Schlüssel.
  final String? ref;
  const CookieEntry({
    required this.id,
    required this.at,
    required this.amount,
    required this.reason,
    this.ref,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['at'] = Variable<int>(at);
    map['amount'] = Variable<int>(amount);
    map['reason'] = Variable<String>(reason);
    if (!nullToAbsent || ref != null) {
      map['ref'] = Variable<String>(ref);
    }
    return map;
  }

  CookieLedgerCompanion toCompanion(bool nullToAbsent) {
    return CookieLedgerCompanion(
      id: Value(id),
      at: Value(at),
      amount: Value(amount),
      reason: Value(reason),
      ref: ref == null && nullToAbsent ? const Value.absent() : Value(ref),
    );
  }

  factory CookieEntry.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CookieEntry(
      id: serializer.fromJson<int>(json['id']),
      at: serializer.fromJson<int>(json['at']),
      amount: serializer.fromJson<int>(json['amount']),
      reason: serializer.fromJson<String>(json['reason']),
      ref: serializer.fromJson<String?>(json['ref']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'at': serializer.toJson<int>(at),
      'amount': serializer.toJson<int>(amount),
      'reason': serializer.toJson<String>(reason),
      'ref': serializer.toJson<String?>(ref),
    };
  }

  CookieEntry copyWith({
    int? id,
    int? at,
    int? amount,
    String? reason,
    Value<String?> ref = const Value.absent(),
  }) => CookieEntry(
    id: id ?? this.id,
    at: at ?? this.at,
    amount: amount ?? this.amount,
    reason: reason ?? this.reason,
    ref: ref.present ? ref.value : this.ref,
  );
  CookieEntry copyWithCompanion(CookieLedgerCompanion data) {
    return CookieEntry(
      id: data.id.present ? data.id.value : this.id,
      at: data.at.present ? data.at.value : this.at,
      amount: data.amount.present ? data.amount.value : this.amount,
      reason: data.reason.present ? data.reason.value : this.reason,
      ref: data.ref.present ? data.ref.value : this.ref,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CookieEntry(')
          ..write('id: $id, ')
          ..write('at: $at, ')
          ..write('amount: $amount, ')
          ..write('reason: $reason, ')
          ..write('ref: $ref')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, at, amount, reason, ref);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CookieEntry &&
          other.id == this.id &&
          other.at == this.at &&
          other.amount == this.amount &&
          other.reason == this.reason &&
          other.ref == this.ref);
}

class CookieLedgerCompanion extends UpdateCompanion<CookieEntry> {
  final Value<int> id;
  final Value<int> at;
  final Value<int> amount;
  final Value<String> reason;
  final Value<String?> ref;
  const CookieLedgerCompanion({
    this.id = const Value.absent(),
    this.at = const Value.absent(),
    this.amount = const Value.absent(),
    this.reason = const Value.absent(),
    this.ref = const Value.absent(),
  });
  CookieLedgerCompanion.insert({
    this.id = const Value.absent(),
    required int at,
    required int amount,
    required String reason,
    this.ref = const Value.absent(),
  }) : at = Value(at),
       amount = Value(amount),
       reason = Value(reason);
  static Insertable<CookieEntry> custom({
    Expression<int>? id,
    Expression<int>? at,
    Expression<int>? amount,
    Expression<String>? reason,
    Expression<String>? ref,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (at != null) 'at': at,
      if (amount != null) 'amount': amount,
      if (reason != null) 'reason': reason,
      if (ref != null) 'ref': ref,
    });
  }

  CookieLedgerCompanion copyWith({
    Value<int>? id,
    Value<int>? at,
    Value<int>? amount,
    Value<String>? reason,
    Value<String?>? ref,
  }) {
    return CookieLedgerCompanion(
      id: id ?? this.id,
      at: at ?? this.at,
      amount: amount ?? this.amount,
      reason: reason ?? this.reason,
      ref: ref ?? this.ref,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (at.present) {
      map['at'] = Variable<int>(at.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (ref.present) {
      map['ref'] = Variable<String>(ref.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CookieLedgerCompanion(')
          ..write('id: $id, ')
          ..write('at: $at, ')
          ..write('amount: $amount, ')
          ..write('reason: $reason, ')
          ..write('ref: $ref')
          ..write(')'))
        .toString();
  }
}

class $PurchasesTable extends Purchases with TableInfo<$PurchasesTable, Purchase> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PurchasesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _itemMeta = const VerificationMeta('item');
  @override
  late final GeneratedColumn<String> item = GeneratedColumn<String>(
    'item',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<int> at = GeneratedColumn<int>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayKeyMeta = const VerificationMeta('dayKey');
  @override
  late final GeneratedColumn<int> dayKey = GeneratedColumn<int>(
    'day_key',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, item, at, dayKey];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'purchases';
  @override
  VerificationContext validateIntegrity(Insertable<Purchase> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('item')) {
      context.handle(_itemMeta, item.isAcceptableOrUnknown(data['item']!, _itemMeta));
    } else if (isInserting) {
      context.missing(_itemMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('day_key')) {
      context.handle(_dayKeyMeta, dayKey.isAcceptableOrUnknown(data['day_key']!, _dayKeyMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Purchase map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Purchase(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      item: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}item'])!,
      at: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}at'])!,
      dayKey: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day_key'],
      ),
    );
  }

  @override
  $PurchasesTable createAlias(String alias) {
    return $PurchasesTable(attachedDatabase, alias);
  }
}

class Purchase extends DataClass implements Insertable<Purchase> {
  final int id;
  final String item;

  /// ms seit 1970
  final int at;

  /// Für Artikel, die für einen Tag gelten (Serien-Schutz)
  final int? dayKey;
  const Purchase({required this.id, required this.item, required this.at, this.dayKey});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['item'] = Variable<String>(item);
    map['at'] = Variable<int>(at);
    if (!nullToAbsent || dayKey != null) {
      map['day_key'] = Variable<int>(dayKey);
    }
    return map;
  }

  PurchasesCompanion toCompanion(bool nullToAbsent) {
    return PurchasesCompanion(
      id: Value(id),
      item: Value(item),
      at: Value(at),
      dayKey: dayKey == null && nullToAbsent ? const Value.absent() : Value(dayKey),
    );
  }

  factory Purchase.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Purchase(
      id: serializer.fromJson<int>(json['id']),
      item: serializer.fromJson<String>(json['item']),
      at: serializer.fromJson<int>(json['at']),
      dayKey: serializer.fromJson<int?>(json['dayKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'item': serializer.toJson<String>(item),
      'at': serializer.toJson<int>(at),
      'dayKey': serializer.toJson<int?>(dayKey),
    };
  }

  Purchase copyWith({int? id, String? item, int? at, Value<int?> dayKey = const Value.absent()}) =>
      Purchase(
        id: id ?? this.id,
        item: item ?? this.item,
        at: at ?? this.at,
        dayKey: dayKey.present ? dayKey.value : this.dayKey,
      );
  Purchase copyWithCompanion(PurchasesCompanion data) {
    return Purchase(
      id: data.id.present ? data.id.value : this.id,
      item: data.item.present ? data.item.value : this.item,
      at: data.at.present ? data.at.value : this.at,
      dayKey: data.dayKey.present ? data.dayKey.value : this.dayKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Purchase(')
          ..write('id: $id, ')
          ..write('item: $item, ')
          ..write('at: $at, ')
          ..write('dayKey: $dayKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, item, at, dayKey);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Purchase &&
          other.id == this.id &&
          other.item == this.item &&
          other.at == this.at &&
          other.dayKey == this.dayKey);
}

class PurchasesCompanion extends UpdateCompanion<Purchase> {
  final Value<int> id;
  final Value<String> item;
  final Value<int> at;
  final Value<int?> dayKey;
  const PurchasesCompanion({
    this.id = const Value.absent(),
    this.item = const Value.absent(),
    this.at = const Value.absent(),
    this.dayKey = const Value.absent(),
  });
  PurchasesCompanion.insert({
    this.id = const Value.absent(),
    required String item,
    required int at,
    this.dayKey = const Value.absent(),
  }) : item = Value(item),
       at = Value(at);
  static Insertable<Purchase> custom({
    Expression<int>? id,
    Expression<String>? item,
    Expression<int>? at,
    Expression<int>? dayKey,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (item != null) 'item': item,
      if (at != null) 'at': at,
      if (dayKey != null) 'day_key': dayKey,
    });
  }

  PurchasesCompanion copyWith({
    Value<int>? id,
    Value<String>? item,
    Value<int>? at,
    Value<int?>? dayKey,
  }) {
    return PurchasesCompanion(
      id: id ?? this.id,
      item: item ?? this.item,
      at: at ?? this.at,
      dayKey: dayKey ?? this.dayKey,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (item.present) {
      map['item'] = Variable<String>(item.value);
    }
    if (at.present) {
      map['at'] = Variable<int>(at.value);
    }
    if (dayKey.present) {
      map['day_key'] = Variable<int>(dayKey.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PurchasesCompanion(')
          ..write('id: $id, ')
          ..write('item: $item, ')
          ..write('at: $at, ')
          ..write('dayKey: $dayKey')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $RawEventsTable rawEvents = $RawEventsTable(this);
  late final $AppsTable apps = $AppsTable(this);
  late final $MetaTable meta = $MetaTable(this);
  late final $SessionsTable sessions = $SessionsTable(this);
  late final $DailyAppStatsTable dailyAppStats = $DailyAppStatsTable(this);
  late final $DailyStatsTable dailyStats = $DailyStatsTable(this);
  late final $AppLimitsTable appLimits = $AppLimitsTable(this);
  late final $NetworkUsagesTable networkUsages = $NetworkUsagesTable(this);
  late final $AchievementsTable achievements = $AchievementsTable(this);
  late final $CategoryChoicesTable categoryChoices = $CategoryChoicesTable(this);
  late final $CookieLedgerTable cookieLedger = $CookieLedgerTable(this);
  late final $PurchasesTable purchases = $PurchasesTable(this);
  late final Index rawEventsTimestamp = Index(
    'raw_events_timestamp',
    'CREATE INDEX raw_events_timestamp ON raw_events (timestamp)',
  );
  late final Index sessionsDay = Index(
    'sessions_day',
    'CREATE INDEX sessions_day ON sessions (day_key)',
  );
  late final Index cookieLedgerRef = Index(
    'cookie_ledger_ref',
    'CREATE UNIQUE INDEX cookie_ledger_ref ON cookie_ledger (ref)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    rawEvents,
    apps,
    meta,
    sessions,
    dailyAppStats,
    dailyStats,
    appLimits,
    networkUsages,
    achievements,
    categoryChoices,
    cookieLedger,
    purchases,
    rawEventsTimestamp,
    sessionsDay,
    cookieLedgerRef,
  ];
}

typedef $$RawEventsTableCreateCompanionBuilder = RawEventsCompanion Function({
  Value<int> id,
  required String packageName,
  Value<String> className,
  required int type,
  required int timestamp,
});
typedef $$RawEventsTableUpdateCompanionBuilder = RawEventsCompanion Function({
  Value<int> id,
  Value<String> packageName,
  Value<String> className,
  Value<int> type,
  Value<int> timestamp,
});

class $$RawEventsTableFilterComposer extends Composer<_$AppDatabase, $RawEventsTable> {
  $$RawEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get className =>
      $composableBuilder(column: $table.className, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => ColumnFilters(column));
}

class $$RawEventsTableOrderingComposer extends Composer<_$AppDatabase, $RawEventsTable> {
  $$RawEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get className =>
      $composableBuilder(column: $table.className, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => ColumnOrderings(column));
}

class $$RawEventsTableAnnotationComposer extends Composer<_$AppDatabase, $RawEventsTable> {
  $$RawEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => column);

  GeneratedColumn<String> get className =>
      $composableBuilder(column: $table.className, builder: (column) => column);

  GeneratedColumn<int> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);
}

class $$RawEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RawEventsTable,
          RawEvent,
          $$RawEventsTableFilterComposer,
          $$RawEventsTableOrderingComposer,
          $$RawEventsTableAnnotationComposer,
          $$RawEventsTableCreateCompanionBuilder,
          $$RawEventsTableUpdateCompanionBuilder,
          (RawEvent, BaseReferences<_$AppDatabase, $RawEventsTable, RawEvent>),
          RawEvent,
          PrefetchHooks Function()
        > {
  $$RawEventsTableTableManager(_$AppDatabase db, $RawEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$RawEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$RawEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RawEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> packageName = const Value.absent(),
                Value<String> className = const Value.absent(),
                Value<int> type = const Value.absent(),
                Value<int> timestamp = const Value.absent(),
              }) => RawEventsCompanion(
                id: id,
                packageName: packageName,
                className: className,
                type: type,
                timestamp: timestamp,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String packageName,
                Value<String> className = const Value.absent(),
                required int type,
                required int timestamp,
              }) => RawEventsCompanion.insert(
                id: id,
                packageName: packageName,
                className: className,
                type: type,
                timestamp: timestamp,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RawEventsTable, RawEvent>(table),
                  BaseReferences<_$AppDatabase, $RawEventsTable, RawEvent>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RawEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RawEventsTable,
      RawEvent,
      $$RawEventsTableFilterComposer,
      $$RawEventsTableOrderingComposer,
      $$RawEventsTableAnnotationComposer,
      $$RawEventsTableCreateCompanionBuilder,
      $$RawEventsTableUpdateCompanionBuilder,
      (RawEvent, BaseReferences<_$AppDatabase, $RawEventsTable, RawEvent>),
      RawEvent,
      PrefetchHooks Function()
    >;
typedef $$AppsTableCreateCompanionBuilder = AppsCompanion Function({
  required String packageName,
  required String label,
  Value<int> category,
  Value<bool> isSystem,
  Value<bool> isLauncher,
  Value<String?> hint,
  Value<int> rowid,
});
typedef $$AppsTableUpdateCompanionBuilder = AppsCompanion Function({
  Value<String> packageName,
  Value<String> label,
  Value<int> category,
  Value<bool> isSystem,
  Value<bool> isLauncher,
  Value<String?> hint,
  Value<int> rowid,
});

class $$AppsTableFilterComposer extends Composer<_$AppDatabase, $AppsTable> {
  $$AppsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isSystem =>
      $composableBuilder(column: $table.isSystem, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isLauncher =>
      $composableBuilder(column: $table.isLauncher, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get hint =>
      $composableBuilder(column: $table.hint, builder: (column) => ColumnFilters(column));
}

class $$AppsTableOrderingComposer extends Composer<_$AppDatabase, $AppsTable> {
  $$AppsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isSystem =>
      $composableBuilder(column: $table.isSystem, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isLauncher =>
      $composableBuilder(column: $table.isLauncher, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get hint =>
      $composableBuilder(column: $table.hint, builder: (column) => ColumnOrderings(column));
}

class $$AppsTableAnnotationComposer extends Composer<_$AppDatabase, $AppsTable> {
  $$AppsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<int> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<bool> get isSystem =>
      $composableBuilder(column: $table.isSystem, builder: (column) => column);

  GeneratedColumn<bool> get isLauncher =>
      $composableBuilder(column: $table.isLauncher, builder: (column) => column);

  GeneratedColumn<String> get hint =>
      $composableBuilder(column: $table.hint, builder: (column) => column);
}

class $$AppsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppsTable,
          App,
          $$AppsTableFilterComposer,
          $$AppsTableOrderingComposer,
          $$AppsTableAnnotationComposer,
          $$AppsTableCreateCompanionBuilder,
          $$AppsTableUpdateCompanionBuilder,
          (App, BaseReferences<_$AppDatabase, $AppsTable, App>),
          App,
          PrefetchHooks Function()
        > {
  $$AppsTableTableManager(_$AppDatabase db, $AppsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$AppsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$AppsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$AppsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> packageName = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<int> category = const Value.absent(),
                Value<bool> isSystem = const Value.absent(),
                Value<bool> isLauncher = const Value.absent(),
                Value<String?> hint = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppsCompanion(
                packageName: packageName,
                label: label,
                category: category,
                isSystem: isSystem,
                isLauncher: isLauncher,
                hint: hint,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String packageName,
                required String label,
                Value<int> category = const Value.absent(),
                Value<bool> isSystem = const Value.absent(),
                Value<bool> isLauncher = const Value.absent(),
                Value<String?> hint = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppsCompanion.insert(
                packageName: packageName,
                label: label,
                category: category,
                isSystem: isSystem,
                isLauncher: isLauncher,
                hint: hint,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppsTable, App>(table),
                  BaseReferences<_$AppDatabase, $AppsTable, App>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppsTable,
      App,
      $$AppsTableFilterComposer,
      $$AppsTableOrderingComposer,
      $$AppsTableAnnotationComposer,
      $$AppsTableCreateCompanionBuilder,
      $$AppsTableUpdateCompanionBuilder,
      (App, BaseReferences<_$AppDatabase, $AppsTable, App>),
      App,
      PrefetchHooks Function()
    >;
typedef $$MetaTableCreateCompanionBuilder = MetaCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$MetaTableUpdateCompanionBuilder = MetaCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$MetaTableFilterComposer extends Composer<_$AppDatabase, $MetaTable> {
  $$MetaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$MetaTableOrderingComposer extends Composer<_$AppDatabase, $MetaTable> {
  $$MetaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$MetaTableAnnotationComposer extends Composer<_$AppDatabase, $MetaTable> {
  $$MetaTableAnnotationComposer({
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

class $$MetaTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MetaTable,
          MetaData,
          $$MetaTableFilterComposer,
          $$MetaTableOrderingComposer,
          $$MetaTableAnnotationComposer,
          $$MetaTableCreateCompanionBuilder,
          $$MetaTableUpdateCompanionBuilder,
          (MetaData, BaseReferences<_$AppDatabase, $MetaTable, MetaData>),
          MetaData,
          PrefetchHooks Function()
        > {
  $$MetaTableTableManager(_$AppDatabase db, $MetaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$MetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$MetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$MetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => MetaCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => MetaCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MetaTable, MetaData>(table),
                  BaseReferences<_$AppDatabase, $MetaTable, MetaData>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MetaTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MetaTable,
      MetaData,
      $$MetaTableFilterComposer,
      $$MetaTableOrderingComposer,
      $$MetaTableAnnotationComposer,
      $$MetaTableCreateCompanionBuilder,
      $$MetaTableUpdateCompanionBuilder,
      (MetaData, BaseReferences<_$AppDatabase, $MetaTable, MetaData>),
      MetaData,
      PrefetchHooks Function()
    >;
typedef $$SessionsTableCreateCompanionBuilder = SessionsCompanion Function({
  Value<int> id,
  required int dayKey,
  required String packageName,
  required int start,
  required int end,
  required int type,
});
typedef $$SessionsTableUpdateCompanionBuilder = SessionsCompanion Function({
  Value<int> id,
  Value<int> dayKey,
  Value<String> packageName,
  Value<int> start,
  Value<int> end,
  Value<int> type,
});

class $$SessionsTableFilterComposer extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get start =>
      $composableBuilder(column: $table.start, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get end =>
      $composableBuilder(column: $table.end, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnFilters(column));
}

class $$SessionsTableOrderingComposer extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get start =>
      $composableBuilder(column: $table.start, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get end =>
      $composableBuilder(column: $table.end, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnOrderings(column));
}

class $$SessionsTableAnnotationComposer extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => column);

  GeneratedColumn<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => column);

  GeneratedColumn<int> get start =>
      $composableBuilder(column: $table.start, builder: (column) => column);

  GeneratedColumn<int> get end =>
      $composableBuilder(column: $table.end, builder: (column) => column);

  GeneratedColumn<int> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);
}

class $$SessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionsTable,
          StoredSession,
          $$SessionsTableFilterComposer,
          $$SessionsTableOrderingComposer,
          $$SessionsTableAnnotationComposer,
          $$SessionsTableCreateCompanionBuilder,
          $$SessionsTableUpdateCompanionBuilder,
          (StoredSession, BaseReferences<_$AppDatabase, $SessionsTable, StoredSession>),
          StoredSession,
          PrefetchHooks Function()
        > {
  $$SessionsTableTableManager(_$AppDatabase db, $SessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> dayKey = const Value.absent(),
                Value<String> packageName = const Value.absent(),
                Value<int> start = const Value.absent(),
                Value<int> end = const Value.absent(),
                Value<int> type = const Value.absent(),
              }) => SessionsCompanion(
                id: id,
                dayKey: dayKey,
                packageName: packageName,
                start: start,
                end: end,
                type: type,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int dayKey,
                required String packageName,
                required int start,
                required int end,
                required int type,
              }) => SessionsCompanion.insert(
                id: id,
                dayKey: dayKey,
                packageName: packageName,
                start: start,
                end: end,
                type: type,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionsTable, StoredSession>(table),
                  BaseReferences<_$AppDatabase, $SessionsTable, StoredSession>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionsTable,
      StoredSession,
      $$SessionsTableFilterComposer,
      $$SessionsTableOrderingComposer,
      $$SessionsTableAnnotationComposer,
      $$SessionsTableCreateCompanionBuilder,
      $$SessionsTableUpdateCompanionBuilder,
      (StoredSession, BaseReferences<_$AppDatabase, $SessionsTable, StoredSession>),
      StoredSession,
      PrefetchHooks Function()
    >;
typedef $$DailyAppStatsTableCreateCompanionBuilder = DailyAppStatsCompanion Function({
  required int dayKey,
  required String packageName,
  required int activeMs,
  required int serviceMs,
  required int launches,
  Value<int> mediaMs,
  Value<int> notifications,
  Value<int> mediaPlays,
  Value<int> reactionMs,
  Value<int> reactions,
  Value<int> scrollMarathons,
  Value<int> rowid,
});
typedef $$DailyAppStatsTableUpdateCompanionBuilder = DailyAppStatsCompanion Function({
  Value<int> dayKey,
  Value<String> packageName,
  Value<int> activeMs,
  Value<int> serviceMs,
  Value<int> launches,
  Value<int> mediaMs,
  Value<int> notifications,
  Value<int> mediaPlays,
  Value<int> reactionMs,
  Value<int> reactions,
  Value<int> scrollMarathons,
  Value<int> rowid,
});

class $$DailyAppStatsTableFilterComposer extends Composer<_$AppDatabase, $DailyAppStatsTable> {
  $$DailyAppStatsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get activeMs =>
      $composableBuilder(column: $table.activeMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serviceMs =>
      $composableBuilder(column: $table.serviceMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get launches =>
      $composableBuilder(column: $table.launches, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get mediaMs =>
      $composableBuilder(column: $table.mediaMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get notifications =>
      $composableBuilder(column: $table.notifications, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get mediaPlays =>
      $composableBuilder(column: $table.mediaPlays, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get reactionMs =>
      $composableBuilder(column: $table.reactionMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get reactions =>
      $composableBuilder(column: $table.reactions, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get scrollMarathons => $composableBuilder(
    column: $table.scrollMarathons,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DailyAppStatsTableOrderingComposer extends Composer<_$AppDatabase, $DailyAppStatsTable> {
  $$DailyAppStatsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get activeMs =>
      $composableBuilder(column: $table.activeMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serviceMs =>
      $composableBuilder(column: $table.serviceMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get launches =>
      $composableBuilder(column: $table.launches, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get mediaMs =>
      $composableBuilder(column: $table.mediaMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get notifications => $composableBuilder(
    column: $table.notifications,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get mediaPlays =>
      $composableBuilder(column: $table.mediaPlays, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get reactionMs =>
      $composableBuilder(column: $table.reactionMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get reactions =>
      $composableBuilder(column: $table.reactions, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get scrollMarathons => $composableBuilder(
    column: $table.scrollMarathons,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DailyAppStatsTableAnnotationComposer extends Composer<_$AppDatabase, $DailyAppStatsTable> {
  $$DailyAppStatsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => column);

  GeneratedColumn<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => column);

  GeneratedColumn<int> get activeMs =>
      $composableBuilder(column: $table.activeMs, builder: (column) => column);

  GeneratedColumn<int> get serviceMs =>
      $composableBuilder(column: $table.serviceMs, builder: (column) => column);

  GeneratedColumn<int> get launches =>
      $composableBuilder(column: $table.launches, builder: (column) => column);

  GeneratedColumn<int> get mediaMs =>
      $composableBuilder(column: $table.mediaMs, builder: (column) => column);

  GeneratedColumn<int> get notifications =>
      $composableBuilder(column: $table.notifications, builder: (column) => column);

  GeneratedColumn<int> get mediaPlays =>
      $composableBuilder(column: $table.mediaPlays, builder: (column) => column);

  GeneratedColumn<int> get reactionMs =>
      $composableBuilder(column: $table.reactionMs, builder: (column) => column);

  GeneratedColumn<int> get reactions =>
      $composableBuilder(column: $table.reactions, builder: (column) => column);

  GeneratedColumn<int> get scrollMarathons =>
      $composableBuilder(column: $table.scrollMarathons, builder: (column) => column);
}

class $$DailyAppStatsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DailyAppStatsTable,
          DailyAppStat,
          $$DailyAppStatsTableFilterComposer,
          $$DailyAppStatsTableOrderingComposer,
          $$DailyAppStatsTableAnnotationComposer,
          $$DailyAppStatsTableCreateCompanionBuilder,
          $$DailyAppStatsTableUpdateCompanionBuilder,
          (DailyAppStat, BaseReferences<_$AppDatabase, $DailyAppStatsTable, DailyAppStat>),
          DailyAppStat,
          PrefetchHooks Function()
        > {
  $$DailyAppStatsTableTableManager(_$AppDatabase db, $DailyAppStatsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$DailyAppStatsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DailyAppStatsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DailyAppStatsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> dayKey = const Value.absent(),
                Value<String> packageName = const Value.absent(),
                Value<int> activeMs = const Value.absent(),
                Value<int> serviceMs = const Value.absent(),
                Value<int> launches = const Value.absent(),
                Value<int> mediaMs = const Value.absent(),
                Value<int> notifications = const Value.absent(),
                Value<int> mediaPlays = const Value.absent(),
                Value<int> reactionMs = const Value.absent(),
                Value<int> reactions = const Value.absent(),
                Value<int> scrollMarathons = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailyAppStatsCompanion(
                dayKey: dayKey,
                packageName: packageName,
                activeMs: activeMs,
                serviceMs: serviceMs,
                launches: launches,
                mediaMs: mediaMs,
                notifications: notifications,
                mediaPlays: mediaPlays,
                reactionMs: reactionMs,
                reactions: reactions,
                scrollMarathons: scrollMarathons,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int dayKey,
                required String packageName,
                required int activeMs,
                required int serviceMs,
                required int launches,
                Value<int> mediaMs = const Value.absent(),
                Value<int> notifications = const Value.absent(),
                Value<int> mediaPlays = const Value.absent(),
                Value<int> reactionMs = const Value.absent(),
                Value<int> reactions = const Value.absent(),
                Value<int> scrollMarathons = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailyAppStatsCompanion.insert(
                dayKey: dayKey,
                packageName: packageName,
                activeMs: activeMs,
                serviceMs: serviceMs,
                launches: launches,
                mediaMs: mediaMs,
                notifications: notifications,
                mediaPlays: mediaPlays,
                reactionMs: reactionMs,
                reactions: reactions,
                scrollMarathons: scrollMarathons,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DailyAppStatsTable, DailyAppStat>(table),
                  BaseReferences<_$AppDatabase, $DailyAppStatsTable, DailyAppStat>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DailyAppStatsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DailyAppStatsTable,
      DailyAppStat,
      $$DailyAppStatsTableFilterComposer,
      $$DailyAppStatsTableOrderingComposer,
      $$DailyAppStatsTableAnnotationComposer,
      $$DailyAppStatsTableCreateCompanionBuilder,
      $$DailyAppStatsTableUpdateCompanionBuilder,
      (DailyAppStat, BaseReferences<_$AppDatabase, $DailyAppStatsTable, DailyAppStat>),
      DailyAppStat,
      PrefetchHooks Function()
    >;
typedef $$DailyStatsTableCreateCompanionBuilder = DailyStatsCompanion Function({
  Value<int> dayKey,
  required int screenOnMs,
  required int appTimeMs,
  required int unlocks,
  Value<int> backgroundMs,
  required int computedAt,
  Value<int?> longestSessionMs,
  Value<int?> nightMs,
  Value<int?> earlyMs,
  Value<int?> goldenMs,
  Value<String?> hourlySec,
  Value<int> scrollMarathons,
  Value<int> longestScrollMs,
  Value<String?> longestScrollPkg,
});
typedef $$DailyStatsTableUpdateCompanionBuilder = DailyStatsCompanion Function({
  Value<int> dayKey,
  Value<int> screenOnMs,
  Value<int> appTimeMs,
  Value<int> unlocks,
  Value<int> backgroundMs,
  Value<int> computedAt,
  Value<int?> longestSessionMs,
  Value<int?> nightMs,
  Value<int?> earlyMs,
  Value<int?> goldenMs,
  Value<String?> hourlySec,
  Value<int> scrollMarathons,
  Value<int> longestScrollMs,
  Value<String?> longestScrollPkg,
});

class $$DailyStatsTableFilterComposer extends Composer<_$AppDatabase, $DailyStatsTable> {
  $$DailyStatsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get screenOnMs =>
      $composableBuilder(column: $table.screenOnMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get appTimeMs =>
      $composableBuilder(column: $table.appTimeMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get unlocks =>
      $composableBuilder(column: $table.unlocks, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get backgroundMs =>
      $composableBuilder(column: $table.backgroundMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get computedAt =>
      $composableBuilder(column: $table.computedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get longestSessionMs => $composableBuilder(
    column: $table.longestSessionMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nightMs =>
      $composableBuilder(column: $table.nightMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get earlyMs =>
      $composableBuilder(column: $table.earlyMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get goldenMs =>
      $composableBuilder(column: $table.goldenMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get hourlySec =>
      $composableBuilder(column: $table.hourlySec, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get scrollMarathons => $composableBuilder(
    column: $table.scrollMarathons,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get longestScrollMs => $composableBuilder(
    column: $table.longestScrollMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get longestScrollPkg => $composableBuilder(
    column: $table.longestScrollPkg,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DailyStatsTableOrderingComposer extends Composer<_$AppDatabase, $DailyStatsTable> {
  $$DailyStatsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get screenOnMs =>
      $composableBuilder(column: $table.screenOnMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get appTimeMs =>
      $composableBuilder(column: $table.appTimeMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get unlocks =>
      $composableBuilder(column: $table.unlocks, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get backgroundMs =>
      $composableBuilder(column: $table.backgroundMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get computedAt =>
      $composableBuilder(column: $table.computedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get longestSessionMs => $composableBuilder(
    column: $table.longestSessionMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nightMs =>
      $composableBuilder(column: $table.nightMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get earlyMs =>
      $composableBuilder(column: $table.earlyMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get goldenMs =>
      $composableBuilder(column: $table.goldenMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get hourlySec =>
      $composableBuilder(column: $table.hourlySec, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get scrollMarathons => $composableBuilder(
    column: $table.scrollMarathons,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get longestScrollMs => $composableBuilder(
    column: $table.longestScrollMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get longestScrollPkg => $composableBuilder(
    column: $table.longestScrollPkg,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DailyStatsTableAnnotationComposer extends Composer<_$AppDatabase, $DailyStatsTable> {
  $$DailyStatsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => column);

  GeneratedColumn<int> get screenOnMs =>
      $composableBuilder(column: $table.screenOnMs, builder: (column) => column);

  GeneratedColumn<int> get appTimeMs =>
      $composableBuilder(column: $table.appTimeMs, builder: (column) => column);

  GeneratedColumn<int> get unlocks =>
      $composableBuilder(column: $table.unlocks, builder: (column) => column);

  GeneratedColumn<int> get backgroundMs =>
      $composableBuilder(column: $table.backgroundMs, builder: (column) => column);

  GeneratedColumn<int> get computedAt =>
      $composableBuilder(column: $table.computedAt, builder: (column) => column);

  GeneratedColumn<int> get longestSessionMs =>
      $composableBuilder(column: $table.longestSessionMs, builder: (column) => column);

  GeneratedColumn<int> get nightMs =>
      $composableBuilder(column: $table.nightMs, builder: (column) => column);

  GeneratedColumn<int> get earlyMs =>
      $composableBuilder(column: $table.earlyMs, builder: (column) => column);

  GeneratedColumn<int> get goldenMs =>
      $composableBuilder(column: $table.goldenMs, builder: (column) => column);

  GeneratedColumn<String> get hourlySec =>
      $composableBuilder(column: $table.hourlySec, builder: (column) => column);

  GeneratedColumn<int> get scrollMarathons =>
      $composableBuilder(column: $table.scrollMarathons, builder: (column) => column);

  GeneratedColumn<int> get longestScrollMs =>
      $composableBuilder(column: $table.longestScrollMs, builder: (column) => column);

  GeneratedColumn<String> get longestScrollPkg =>
      $composableBuilder(column: $table.longestScrollPkg, builder: (column) => column);
}

class $$DailyStatsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DailyStatsTable,
          DailyStat,
          $$DailyStatsTableFilterComposer,
          $$DailyStatsTableOrderingComposer,
          $$DailyStatsTableAnnotationComposer,
          $$DailyStatsTableCreateCompanionBuilder,
          $$DailyStatsTableUpdateCompanionBuilder,
          (DailyStat, BaseReferences<_$AppDatabase, $DailyStatsTable, DailyStat>),
          DailyStat,
          PrefetchHooks Function()
        > {
  $$DailyStatsTableTableManager(_$AppDatabase db, $DailyStatsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$DailyStatsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$DailyStatsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DailyStatsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> dayKey = const Value.absent(),
                Value<int> screenOnMs = const Value.absent(),
                Value<int> appTimeMs = const Value.absent(),
                Value<int> unlocks = const Value.absent(),
                Value<int> backgroundMs = const Value.absent(),
                Value<int> computedAt = const Value.absent(),
                Value<int?> longestSessionMs = const Value.absent(),
                Value<int?> nightMs = const Value.absent(),
                Value<int?> earlyMs = const Value.absent(),
                Value<int?> goldenMs = const Value.absent(),
                Value<String?> hourlySec = const Value.absent(),
                Value<int> scrollMarathons = const Value.absent(),
                Value<int> longestScrollMs = const Value.absent(),
                Value<String?> longestScrollPkg = const Value.absent(),
              }) => DailyStatsCompanion(
                dayKey: dayKey,
                screenOnMs: screenOnMs,
                appTimeMs: appTimeMs,
                unlocks: unlocks,
                backgroundMs: backgroundMs,
                computedAt: computedAt,
                longestSessionMs: longestSessionMs,
                nightMs: nightMs,
                earlyMs: earlyMs,
                goldenMs: goldenMs,
                hourlySec: hourlySec,
                scrollMarathons: scrollMarathons,
                longestScrollMs: longestScrollMs,
                longestScrollPkg: longestScrollPkg,
              ),
          createCompanionCallback:
              ({
                Value<int> dayKey = const Value.absent(),
                required int screenOnMs,
                required int appTimeMs,
                required int unlocks,
                Value<int> backgroundMs = const Value.absent(),
                required int computedAt,
                Value<int?> longestSessionMs = const Value.absent(),
                Value<int?> nightMs = const Value.absent(),
                Value<int?> earlyMs = const Value.absent(),
                Value<int?> goldenMs = const Value.absent(),
                Value<String?> hourlySec = const Value.absent(),
                Value<int> scrollMarathons = const Value.absent(),
                Value<int> longestScrollMs = const Value.absent(),
                Value<String?> longestScrollPkg = const Value.absent(),
              }) => DailyStatsCompanion.insert(
                dayKey: dayKey,
                screenOnMs: screenOnMs,
                appTimeMs: appTimeMs,
                unlocks: unlocks,
                backgroundMs: backgroundMs,
                computedAt: computedAt,
                longestSessionMs: longestSessionMs,
                nightMs: nightMs,
                earlyMs: earlyMs,
                goldenMs: goldenMs,
                hourlySec: hourlySec,
                scrollMarathons: scrollMarathons,
                longestScrollMs: longestScrollMs,
                longestScrollPkg: longestScrollPkg,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DailyStatsTable, DailyStat>(table),
                  BaseReferences<_$AppDatabase, $DailyStatsTable, DailyStat>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DailyStatsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DailyStatsTable,
      DailyStat,
      $$DailyStatsTableFilterComposer,
      $$DailyStatsTableOrderingComposer,
      $$DailyStatsTableAnnotationComposer,
      $$DailyStatsTableCreateCompanionBuilder,
      $$DailyStatsTableUpdateCompanionBuilder,
      (DailyStat, BaseReferences<_$AppDatabase, $DailyStatsTable, DailyStat>),
      DailyStat,
      PrefetchHooks Function()
    >;
typedef $$AppLimitsTableCreateCompanionBuilder = AppLimitsCompanion Function({
  required String packageName,
  required int minutesPerDay,
  Value<int> rowid,
});
typedef $$AppLimitsTableUpdateCompanionBuilder = AppLimitsCompanion Function({
  Value<String> packageName,
  Value<int> minutesPerDay,
  Value<int> rowid,
});

class $$AppLimitsTableFilterComposer extends Composer<_$AppDatabase, $AppLimitsTable> {
  $$AppLimitsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get minutesPerDay =>
      $composableBuilder(column: $table.minutesPerDay, builder: (column) => ColumnFilters(column));
}

class $$AppLimitsTableOrderingComposer extends Composer<_$AppDatabase, $AppLimitsTable> {
  $$AppLimitsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get minutesPerDay => $composableBuilder(
    column: $table.minutesPerDay,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppLimitsTableAnnotationComposer extends Composer<_$AppDatabase, $AppLimitsTable> {
  $$AppLimitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => column);

  GeneratedColumn<int> get minutesPerDay =>
      $composableBuilder(column: $table.minutesPerDay, builder: (column) => column);
}

class $$AppLimitsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppLimitsTable,
          AppLimit,
          $$AppLimitsTableFilterComposer,
          $$AppLimitsTableOrderingComposer,
          $$AppLimitsTableAnnotationComposer,
          $$AppLimitsTableCreateCompanionBuilder,
          $$AppLimitsTableUpdateCompanionBuilder,
          (AppLimit, BaseReferences<_$AppDatabase, $AppLimitsTable, AppLimit>),
          AppLimit,
          PrefetchHooks Function()
        > {
  $$AppLimitsTableTableManager(_$AppDatabase db, $AppLimitsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$AppLimitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$AppLimitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppLimitsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> packageName = const Value.absent(),
                Value<int> minutesPerDay = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppLimitsCompanion(
                packageName: packageName,
                minutesPerDay: minutesPerDay,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String packageName,
                required int minutesPerDay,
                Value<int> rowid = const Value.absent(),
              }) => AppLimitsCompanion.insert(
                packageName: packageName,
                minutesPerDay: minutesPerDay,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppLimitsTable, AppLimit>(table),
                  BaseReferences<_$AppDatabase, $AppLimitsTable, AppLimit>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppLimitsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppLimitsTable,
      AppLimit,
      $$AppLimitsTableFilterComposer,
      $$AppLimitsTableOrderingComposer,
      $$AppLimitsTableAnnotationComposer,
      $$AppLimitsTableCreateCompanionBuilder,
      $$AppLimitsTableUpdateCompanionBuilder,
      (AppLimit, BaseReferences<_$AppDatabase, $AppLimitsTable, AppLimit>),
      AppLimit,
      PrefetchHooks Function()
    >;
typedef $$NetworkUsagesTableCreateCompanionBuilder = NetworkUsagesCompanion Function({
  required int dayKey,
  required String packageName,
  required int network,
  required int fgBytes,
  required int bgBytes,
  Value<int> rowid,
});
typedef $$NetworkUsagesTableUpdateCompanionBuilder = NetworkUsagesCompanion Function({
  Value<int> dayKey,
  Value<String> packageName,
  Value<int> network,
  Value<int> fgBytes,
  Value<int> bgBytes,
  Value<int> rowid,
});

class $$NetworkUsagesTableFilterComposer extends Composer<_$AppDatabase, $NetworkUsagesTable> {
  $$NetworkUsagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get network =>
      $composableBuilder(column: $table.network, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get fgBytes =>
      $composableBuilder(column: $table.fgBytes, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get bgBytes =>
      $composableBuilder(column: $table.bgBytes, builder: (column) => ColumnFilters(column));
}

class $$NetworkUsagesTableOrderingComposer extends Composer<_$AppDatabase, $NetworkUsagesTable> {
  $$NetworkUsagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get network =>
      $composableBuilder(column: $table.network, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get fgBytes =>
      $composableBuilder(column: $table.fgBytes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get bgBytes =>
      $composableBuilder(column: $table.bgBytes, builder: (column) => ColumnOrderings(column));
}

class $$NetworkUsagesTableAnnotationComposer extends Composer<_$AppDatabase, $NetworkUsagesTable> {
  $$NetworkUsagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => column);

  GeneratedColumn<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => column);

  GeneratedColumn<int> get network =>
      $composableBuilder(column: $table.network, builder: (column) => column);

  GeneratedColumn<int> get fgBytes =>
      $composableBuilder(column: $table.fgBytes, builder: (column) => column);

  GeneratedColumn<int> get bgBytes =>
      $composableBuilder(column: $table.bgBytes, builder: (column) => column);
}

class $$NetworkUsagesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NetworkUsagesTable,
          NetworkDay,
          $$NetworkUsagesTableFilterComposer,
          $$NetworkUsagesTableOrderingComposer,
          $$NetworkUsagesTableAnnotationComposer,
          $$NetworkUsagesTableCreateCompanionBuilder,
          $$NetworkUsagesTableUpdateCompanionBuilder,
          (NetworkDay, BaseReferences<_$AppDatabase, $NetworkUsagesTable, NetworkDay>),
          NetworkDay,
          PrefetchHooks Function()
        > {
  $$NetworkUsagesTableTableManager(_$AppDatabase db, $NetworkUsagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$NetworkUsagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NetworkUsagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NetworkUsagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> dayKey = const Value.absent(),
                Value<String> packageName = const Value.absent(),
                Value<int> network = const Value.absent(),
                Value<int> fgBytes = const Value.absent(),
                Value<int> bgBytes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NetworkUsagesCompanion(
                dayKey: dayKey,
                packageName: packageName,
                network: network,
                fgBytes: fgBytes,
                bgBytes: bgBytes,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int dayKey,
                required String packageName,
                required int network,
                required int fgBytes,
                required int bgBytes,
                Value<int> rowid = const Value.absent(),
              }) => NetworkUsagesCompanion.insert(
                dayKey: dayKey,
                packageName: packageName,
                network: network,
                fgBytes: fgBytes,
                bgBytes: bgBytes,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NetworkUsagesTable, NetworkDay>(table),
                  BaseReferences<_$AppDatabase, $NetworkUsagesTable, NetworkDay>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NetworkUsagesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NetworkUsagesTable,
      NetworkDay,
      $$NetworkUsagesTableFilterComposer,
      $$NetworkUsagesTableOrderingComposer,
      $$NetworkUsagesTableAnnotationComposer,
      $$NetworkUsagesTableCreateCompanionBuilder,
      $$NetworkUsagesTableUpdateCompanionBuilder,
      (NetworkDay, BaseReferences<_$AppDatabase, $NetworkUsagesTable, NetworkDay>),
      NetworkDay,
      PrefetchHooks Function()
    >;
typedef $$AchievementsTableCreateCompanionBuilder = AchievementsCompanion Function({
  required String id,
  required int tier,
  required int unlockedAt,
  Value<int?> claimedAt,
  Value<int> rowid,
});
typedef $$AchievementsTableUpdateCompanionBuilder = AchievementsCompanion Function({
  Value<String> id,
  Value<int> tier,
  Value<int> unlockedAt,
  Value<int?> claimedAt,
  Value<int> rowid,
});

class $$AchievementsTableFilterComposer extends Composer<_$AppDatabase, $AchievementsTable> {
  $$AchievementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get tier =>
      $composableBuilder(column: $table.tier, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get unlockedAt =>
      $composableBuilder(column: $table.unlockedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get claimedAt =>
      $composableBuilder(column: $table.claimedAt, builder: (column) => ColumnFilters(column));
}

class $$AchievementsTableOrderingComposer extends Composer<_$AppDatabase, $AchievementsTable> {
  $$AchievementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get tier =>
      $composableBuilder(column: $table.tier, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get unlockedAt =>
      $composableBuilder(column: $table.unlockedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get claimedAt =>
      $composableBuilder(column: $table.claimedAt, builder: (column) => ColumnOrderings(column));
}

class $$AchievementsTableAnnotationComposer extends Composer<_$AppDatabase, $AchievementsTable> {
  $$AchievementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get tier =>
      $composableBuilder(column: $table.tier, builder: (column) => column);

  GeneratedColumn<int> get unlockedAt =>
      $composableBuilder(column: $table.unlockedAt, builder: (column) => column);

  GeneratedColumn<int> get claimedAt =>
      $composableBuilder(column: $table.claimedAt, builder: (column) => column);
}

class $$AchievementsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AchievementsTable,
          UnlockedAchievement,
          $$AchievementsTableFilterComposer,
          $$AchievementsTableOrderingComposer,
          $$AchievementsTableAnnotationComposer,
          $$AchievementsTableCreateCompanionBuilder,
          $$AchievementsTableUpdateCompanionBuilder,
          (
            UnlockedAchievement,
            BaseReferences<_$AppDatabase, $AchievementsTable, UnlockedAchievement>,
          ),
          UnlockedAchievement,
          PrefetchHooks Function()
        > {
  $$AchievementsTableTableManager(_$AppDatabase db, $AchievementsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$AchievementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$AchievementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AchievementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> tier = const Value.absent(),
                Value<int> unlockedAt = const Value.absent(),
                Value<int?> claimedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AchievementsCompanion(
                id: id,
                tier: tier,
                unlockedAt: unlockedAt,
                claimedAt: claimedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int tier,
                required int unlockedAt,
                Value<int?> claimedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AchievementsCompanion.insert(
                id: id,
                tier: tier,
                unlockedAt: unlockedAt,
                claimedAt: claimedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AchievementsTable, UnlockedAchievement>(table),
                  BaseReferences<_$AppDatabase, $AchievementsTable, UnlockedAchievement>(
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

typedef $$AchievementsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AchievementsTable,
      UnlockedAchievement,
      $$AchievementsTableFilterComposer,
      $$AchievementsTableOrderingComposer,
      $$AchievementsTableAnnotationComposer,
      $$AchievementsTableCreateCompanionBuilder,
      $$AchievementsTableUpdateCompanionBuilder,
      (UnlockedAchievement, BaseReferences<_$AppDatabase, $AchievementsTable, UnlockedAchievement>),
      UnlockedAchievement,
      PrefetchHooks Function()
    >;
typedef $$CategoryChoicesTableCreateCompanionBuilder = CategoryChoicesCompanion Function({
  required String packageName,
  required int category,
  Value<int> rowid,
});
typedef $$CategoryChoicesTableUpdateCompanionBuilder = CategoryChoicesCompanion Function({
  Value<String> packageName,
  Value<int> category,
  Value<int> rowid,
});

class $$CategoryChoicesTableFilterComposer extends Composer<_$AppDatabase, $CategoryChoicesTable> {
  $$CategoryChoicesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnFilters(column));
}

class $$CategoryChoicesTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoryChoicesTable> {
  $$CategoryChoicesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnOrderings(column));
}

class $$CategoryChoicesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoryChoicesTable> {
  $$CategoryChoicesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get packageName =>
      $composableBuilder(column: $table.packageName, builder: (column) => column);

  GeneratedColumn<int> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);
}

class $$CategoryChoicesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoryChoicesTable,
          CategoryChoice,
          $$CategoryChoicesTableFilterComposer,
          $$CategoryChoicesTableOrderingComposer,
          $$CategoryChoicesTableAnnotationComposer,
          $$CategoryChoicesTableCreateCompanionBuilder,
          $$CategoryChoicesTableUpdateCompanionBuilder,
          (CategoryChoice, BaseReferences<_$AppDatabase, $CategoryChoicesTable, CategoryChoice>),
          CategoryChoice,
          PrefetchHooks Function()
        > {
  $$CategoryChoicesTableTableManager(_$AppDatabase db, $CategoryChoicesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoryChoicesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoryChoicesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoryChoicesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> packageName = const Value.absent(),
                Value<int> category = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoryChoicesCompanion(
                packageName: packageName,
                category: category,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String packageName,
                required int category,
                Value<int> rowid = const Value.absent(),
              }) => CategoryChoicesCompanion.insert(
                packageName: packageName,
                category: category,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoryChoicesTable, CategoryChoice>(table),
                  BaseReferences<_$AppDatabase, $CategoryChoicesTable, CategoryChoice>(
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

typedef $$CategoryChoicesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoryChoicesTable,
      CategoryChoice,
      $$CategoryChoicesTableFilterComposer,
      $$CategoryChoicesTableOrderingComposer,
      $$CategoryChoicesTableAnnotationComposer,
      $$CategoryChoicesTableCreateCompanionBuilder,
      $$CategoryChoicesTableUpdateCompanionBuilder,
      (CategoryChoice, BaseReferences<_$AppDatabase, $CategoryChoicesTable, CategoryChoice>),
      CategoryChoice,
      PrefetchHooks Function()
    >;
typedef $$CookieLedgerTableCreateCompanionBuilder = CookieLedgerCompanion Function({
  Value<int> id,
  required int at,
  required int amount,
  required String reason,
  Value<String?> ref,
});
typedef $$CookieLedgerTableUpdateCompanionBuilder = CookieLedgerCompanion Function({
  Value<int> id,
  Value<int> at,
  Value<int> amount,
  Value<String> reason,
  Value<String?> ref,
});

class $$CookieLedgerTableFilterComposer extends Composer<_$AppDatabase, $CookieLedgerTable> {
  $$CookieLedgerTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get at =>
      $composableBuilder(column: $table.at, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ref =>
      $composableBuilder(column: $table.ref, builder: (column) => ColumnFilters(column));
}

class $$CookieLedgerTableOrderingComposer extends Composer<_$AppDatabase, $CookieLedgerTable> {
  $$CookieLedgerTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get at =>
      $composableBuilder(column: $table.at, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ref =>
      $composableBuilder(column: $table.ref, builder: (column) => ColumnOrderings(column));
}

class $$CookieLedgerTableAnnotationComposer extends Composer<_$AppDatabase, $CookieLedgerTable> {
  $$CookieLedgerTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get at => $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get ref =>
      $composableBuilder(column: $table.ref, builder: (column) => column);
}

class $$CookieLedgerTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CookieLedgerTable,
          CookieEntry,
          $$CookieLedgerTableFilterComposer,
          $$CookieLedgerTableOrderingComposer,
          $$CookieLedgerTableAnnotationComposer,
          $$CookieLedgerTableCreateCompanionBuilder,
          $$CookieLedgerTableUpdateCompanionBuilder,
          (CookieEntry, BaseReferences<_$AppDatabase, $CookieLedgerTable, CookieEntry>),
          CookieEntry,
          PrefetchHooks Function()
        > {
  $$CookieLedgerTableTableManager(_$AppDatabase db, $CookieLedgerTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$CookieLedgerTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$CookieLedgerTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CookieLedgerTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> at = const Value.absent(),
            Value<int> amount = const Value.absent(),
            Value<String> reason = const Value.absent(),
            Value<String?> ref = const Value.absent(),
          }) => CookieLedgerCompanion(id: id, at: at, amount: amount, reason: reason, ref: ref),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int at,
                required int amount,
                required String reason,
                Value<String?> ref = const Value.absent(),
              }) => CookieLedgerCompanion.insert(
                id: id,
                at: at,
                amount: amount,
                reason: reason,
                ref: ref,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CookieLedgerTable, CookieEntry>(table),
                  BaseReferences<_$AppDatabase, $CookieLedgerTable, CookieEntry>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CookieLedgerTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CookieLedgerTable,
      CookieEntry,
      $$CookieLedgerTableFilterComposer,
      $$CookieLedgerTableOrderingComposer,
      $$CookieLedgerTableAnnotationComposer,
      $$CookieLedgerTableCreateCompanionBuilder,
      $$CookieLedgerTableUpdateCompanionBuilder,
      (CookieEntry, BaseReferences<_$AppDatabase, $CookieLedgerTable, CookieEntry>),
      CookieEntry,
      PrefetchHooks Function()
    >;
typedef $$PurchasesTableCreateCompanionBuilder = PurchasesCompanion Function({
  Value<int> id,
  required String item,
  required int at,
  Value<int?> dayKey,
});
typedef $$PurchasesTableUpdateCompanionBuilder = PurchasesCompanion Function({
  Value<int> id,
  Value<String> item,
  Value<int> at,
  Value<int?> dayKey,
});

class $$PurchasesTableFilterComposer extends Composer<_$AppDatabase, $PurchasesTable> {
  $$PurchasesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get item =>
      $composableBuilder(column: $table.item, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get at =>
      $composableBuilder(column: $table.at, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => ColumnFilters(column));
}

class $$PurchasesTableOrderingComposer extends Composer<_$AppDatabase, $PurchasesTable> {
  $$PurchasesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get item =>
      $composableBuilder(column: $table.item, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get at =>
      $composableBuilder(column: $table.at, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => ColumnOrderings(column));
}

class $$PurchasesTableAnnotationComposer extends Composer<_$AppDatabase, $PurchasesTable> {
  $$PurchasesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get item =>
      $composableBuilder(column: $table.item, builder: (column) => column);

  GeneratedColumn<int> get at => $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<int> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => column);
}

class $$PurchasesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PurchasesTable,
          Purchase,
          $$PurchasesTableFilterComposer,
          $$PurchasesTableOrderingComposer,
          $$PurchasesTableAnnotationComposer,
          $$PurchasesTableCreateCompanionBuilder,
          $$PurchasesTableUpdateCompanionBuilder,
          (Purchase, BaseReferences<_$AppDatabase, $PurchasesTable, Purchase>),
          Purchase,
          PrefetchHooks Function()
        > {
  $$PurchasesTableTableManager(_$AppDatabase db, $PurchasesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PurchasesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PurchasesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PurchasesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> item = const Value.absent(),
            Value<int> at = const Value.absent(),
            Value<int?> dayKey = const Value.absent(),
          }) => PurchasesCompanion(id: id, item: item, at: at, dayKey: dayKey),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String item,
            required int at,
            Value<int?> dayKey = const Value.absent(),
          }) => PurchasesCompanion.insert(id: id, item: item, at: at, dayKey: dayKey),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PurchasesTable, Purchase>(table),
                  BaseReferences<_$AppDatabase, $PurchasesTable, Purchase>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PurchasesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PurchasesTable,
      Purchase,
      $$PurchasesTableFilterComposer,
      $$PurchasesTableOrderingComposer,
      $$PurchasesTableAnnotationComposer,
      $$PurchasesTableCreateCompanionBuilder,
      $$PurchasesTableUpdateCompanionBuilder,
      (Purchase, BaseReferences<_$AppDatabase, $PurchasesTable, Purchase>),
      Purchase,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$RawEventsTableTableManager get rawEvents => $$RawEventsTableTableManager(_db, _db.rawEvents);
  $$AppsTableTableManager get apps => $$AppsTableTableManager(_db, _db.apps);
  $$MetaTableTableManager get meta => $$MetaTableTableManager(_db, _db.meta);
  $$SessionsTableTableManager get sessions => $$SessionsTableTableManager(_db, _db.sessions);
  $$DailyAppStatsTableTableManager get dailyAppStats =>
      $$DailyAppStatsTableTableManager(_db, _db.dailyAppStats);
  $$DailyStatsTableTableManager get dailyStats =>
      $$DailyStatsTableTableManager(_db, _db.dailyStats);
  $$AppLimitsTableTableManager get appLimits => $$AppLimitsTableTableManager(_db, _db.appLimits);
  $$NetworkUsagesTableTableManager get networkUsages =>
      $$NetworkUsagesTableTableManager(_db, _db.networkUsages);
  $$AchievementsTableTableManager get achievements =>
      $$AchievementsTableTableManager(_db, _db.achievements);
  $$CategoryChoicesTableTableManager get categoryChoices =>
      $$CategoryChoicesTableTableManager(_db, _db.categoryChoices);
  $$CookieLedgerTableTableManager get cookieLedger =>
      $$CookieLedgerTableTableManager(_db, _db.cookieLedger);
  $$PurchasesTableTableManager get purchases => $$PurchasesTableTableManager(_db, _db.purchases);
}
