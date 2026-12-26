// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $DriveAccountsTable extends DriveAccounts
    with TableInfo<$DriveAccountsTable, DriveAccount> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DriveAccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _photoUrlMeta = const VerificationMeta(
    'photoUrl',
  );
  @override
  late final GeneratedColumn<String> photoUrl = GeneratedColumn<String>(
    'photo_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _needsReauthMeta = const VerificationMeta(
    'needsReauth',
  );
  @override
  late final GeneratedColumn<bool> needsReauth = GeneratedColumn<bool>(
    'needs_reauth',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("needs_reauth" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    email,
    displayName,
    photoUrl,
    needsReauth,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'drive_accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<DriveAccount> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    } else if (isInserting) {
      context.missing(_emailMeta);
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
    if (data.containsKey('photo_url')) {
      context.handle(
        _photoUrlMeta,
        photoUrl.isAcceptableOrUnknown(data['photo_url']!, _photoUrlMeta),
      );
    }
    if (data.containsKey('needs_reauth')) {
      context.handle(
        _needsReauthMeta,
        needsReauth.isAcceptableOrUnknown(
          data['needs_reauth']!,
          _needsReauthMeta,
        ),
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DriveAccount map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DriveAccount(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      ),
      photoUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_url'],
      ),
      needsReauth: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}needs_reauth'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $DriveAccountsTable createAlias(String alias) {
    return $DriveAccountsTable(attachedDatabase, alias);
  }
}

class DriveAccount extends DataClass implements Insertable<DriveAccount> {
  final String id;
  final String email;
  final String? displayName;
  final String? photoUrl;
  final bool needsReauth;
  final DateTime createdAt;
  const DriveAccount({
    required this.id,
    required this.email,
    this.displayName,
    this.photoUrl,
    required this.needsReauth,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['email'] = Variable<String>(email);
    if (!nullToAbsent || displayName != null) {
      map['display_name'] = Variable<String>(displayName);
    }
    if (!nullToAbsent || photoUrl != null) {
      map['photo_url'] = Variable<String>(photoUrl);
    }
    map['needs_reauth'] = Variable<bool>(needsReauth);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  DriveAccountsCompanion toCompanion(bool nullToAbsent) {
    return DriveAccountsCompanion(
      id: Value(id),
      email: Value(email),
      displayName: displayName == null && nullToAbsent
          ? const Value.absent()
          : Value(displayName),
      photoUrl: photoUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(photoUrl),
      needsReauth: Value(needsReauth),
      createdAt: Value(createdAt),
    );
  }

  factory DriveAccount.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DriveAccount(
      id: serializer.fromJson<String>(json['id']),
      email: serializer.fromJson<String>(json['email']),
      displayName: serializer.fromJson<String?>(json['displayName']),
      photoUrl: serializer.fromJson<String?>(json['photoUrl']),
      needsReauth: serializer.fromJson<bool>(json['needsReauth']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'email': serializer.toJson<String>(email),
      'displayName': serializer.toJson<String?>(displayName),
      'photoUrl': serializer.toJson<String?>(photoUrl),
      'needsReauth': serializer.toJson<bool>(needsReauth),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  DriveAccount copyWith({
    String? id,
    String? email,
    Value<String?> displayName = const Value.absent(),
    Value<String?> photoUrl = const Value.absent(),
    bool? needsReauth,
    DateTime? createdAt,
  }) => DriveAccount(
    id: id ?? this.id,
    email: email ?? this.email,
    displayName: displayName.present ? displayName.value : this.displayName,
    photoUrl: photoUrl.present ? photoUrl.value : this.photoUrl,
    needsReauth: needsReauth ?? this.needsReauth,
    createdAt: createdAt ?? this.createdAt,
  );
  DriveAccount copyWithCompanion(DriveAccountsCompanion data) {
    return DriveAccount(
      id: data.id.present ? data.id.value : this.id,
      email: data.email.present ? data.email.value : this.email,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      photoUrl: data.photoUrl.present ? data.photoUrl.value : this.photoUrl,
      needsReauth: data.needsReauth.present
          ? data.needsReauth.value
          : this.needsReauth,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DriveAccount(')
          ..write('id: $id, ')
          ..write('email: $email, ')
          ..write('displayName: $displayName, ')
          ..write('photoUrl: $photoUrl, ')
          ..write('needsReauth: $needsReauth, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, email, displayName, photoUrl, needsReauth, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DriveAccount &&
          other.id == this.id &&
          other.email == this.email &&
          other.displayName == this.displayName &&
          other.photoUrl == this.photoUrl &&
          other.needsReauth == this.needsReauth &&
          other.createdAt == this.createdAt);
}

class DriveAccountsCompanion extends UpdateCompanion<DriveAccount> {
  final Value<String> id;
  final Value<String> email;
  final Value<String?> displayName;
  final Value<String?> photoUrl;
  final Value<bool> needsReauth;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const DriveAccountsCompanion({
    this.id = const Value.absent(),
    this.email = const Value.absent(),
    this.displayName = const Value.absent(),
    this.photoUrl = const Value.absent(),
    this.needsReauth = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DriveAccountsCompanion.insert({
    required String id,
    required String email,
    this.displayName = const Value.absent(),
    this.photoUrl = const Value.absent(),
    this.needsReauth = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       email = Value(email),
       createdAt = Value(createdAt);
  static Insertable<DriveAccount> custom({
    Expression<String>? id,
    Expression<String>? email,
    Expression<String>? displayName,
    Expression<String>? photoUrl,
    Expression<bool>? needsReauth,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (email != null) 'email': email,
      if (displayName != null) 'display_name': displayName,
      if (photoUrl != null) 'photo_url': photoUrl,
      if (needsReauth != null) 'needs_reauth': needsReauth,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DriveAccountsCompanion copyWith({
    Value<String>? id,
    Value<String>? email,
    Value<String?>? displayName,
    Value<String?>? photoUrl,
    Value<bool>? needsReauth,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return DriveAccountsCompanion(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      needsReauth: needsReauth ?? this.needsReauth,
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
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (photoUrl.present) {
      map['photo_url'] = Variable<String>(photoUrl.value);
    }
    if (needsReauth.present) {
      map['needs_reauth'] = Variable<bool>(needsReauth.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DriveAccountsCompanion(')
          ..write('id: $id, ')
          ..write('email: $email, ')
          ..write('displayName: $displayName, ')
          ..write('photoUrl: $photoUrl, ')
          ..write('needsReauth: $needsReauth, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncPairsTable extends SyncPairs
    with TableInfo<$SyncPairsTable, SyncPair> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncPairsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES drive_accounts (id) ON DELETE CASCADE',
    ),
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
  static const VerificationMeta _localPathMeta = const VerificationMeta(
    'localPath',
  );
  @override
  late final GeneratedColumn<String> localPath = GeneratedColumn<String>(
    'local_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _driveFolderIdMeta = const VerificationMeta(
    'driveFolderId',
  );
  @override
  late final GeneratedColumn<String> driveFolderId = GeneratedColumn<String>(
    'drive_folder_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _driveFolderNameMeta = const VerificationMeta(
    'driveFolderName',
  );
  @override
  late final GeneratedColumn<String> driveFolderName = GeneratedColumn<String>(
    'drive_folder_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  @override
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _conflictStrategyMeta = const VerificationMeta(
    'conflictStrategy',
  );
  @override
  late final GeneratedColumn<String> conflictStrategy = GeneratedColumn<String>(
    'conflict_strategy',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _filterJsonMeta = const VerificationMeta(
    'filterJson',
  );
  @override
  late final GeneratedColumn<String> filterJson = GeneratedColumn<String>(
    'filter_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _constraintsJsonMeta = const VerificationMeta(
    'constraintsJson',
  );
  @override
  late final GeneratedColumn<String> constraintsJson = GeneratedColumn<String>(
    'constraints_json',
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
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _startPageTokenMeta = const VerificationMeta(
    'startPageToken',
  );
  @override
  late final GeneratedColumn<String> startPageToken = GeneratedColumn<String>(
    'start_page_token',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastSyncAtMeta = const VerificationMeta(
    'lastSyncAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSyncAt = GeneratedColumn<DateTime>(
    'last_sync_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastStatusMeta = const VerificationMeta(
    'lastStatus',
  );
  @override
  late final GeneratedColumn<String> lastStatus = GeneratedColumn<String>(
    'last_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    name,
    localPath,
    driveFolderId,
    driveFolderName,
    mode,
    conflictStrategy,
    filterJson,
    constraintsJson,
    enabled,
    startPageToken,
    lastSyncAt,
    lastStatus,
    lastError,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_pairs';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncPair> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('local_path')) {
      context.handle(
        _localPathMeta,
        localPath.isAcceptableOrUnknown(data['local_path']!, _localPathMeta),
      );
    } else if (isInserting) {
      context.missing(_localPathMeta);
    }
    if (data.containsKey('drive_folder_id')) {
      context.handle(
        _driveFolderIdMeta,
        driveFolderId.isAcceptableOrUnknown(
          data['drive_folder_id']!,
          _driveFolderIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_driveFolderIdMeta);
    }
    if (data.containsKey('drive_folder_name')) {
      context.handle(
        _driveFolderNameMeta,
        driveFolderName.isAcceptableOrUnknown(
          data['drive_folder_name']!,
          _driveFolderNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_driveFolderNameMeta);
    }
    if (data.containsKey('mode')) {
      context.handle(
        _modeMeta,
        mode.isAcceptableOrUnknown(data['mode']!, _modeMeta),
      );
    } else if (isInserting) {
      context.missing(_modeMeta);
    }
    if (data.containsKey('conflict_strategy')) {
      context.handle(
        _conflictStrategyMeta,
        conflictStrategy.isAcceptableOrUnknown(
          data['conflict_strategy']!,
          _conflictStrategyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_conflictStrategyMeta);
    }
    if (data.containsKey('filter_json')) {
      context.handle(
        _filterJsonMeta,
        filterJson.isAcceptableOrUnknown(data['filter_json']!, _filterJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_filterJsonMeta);
    }
    if (data.containsKey('constraints_json')) {
      context.handle(
        _constraintsJsonMeta,
        constraintsJson.isAcceptableOrUnknown(
          data['constraints_json']!,
          _constraintsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_constraintsJsonMeta);
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    if (data.containsKey('start_page_token')) {
      context.handle(
        _startPageTokenMeta,
        startPageToken.isAcceptableOrUnknown(
          data['start_page_token']!,
          _startPageTokenMeta,
        ),
      );
    }
    if (data.containsKey('last_sync_at')) {
      context.handle(
        _lastSyncAtMeta,
        lastSyncAt.isAcceptableOrUnknown(
          data['last_sync_at']!,
          _lastSyncAtMeta,
        ),
      );
    }
    if (data.containsKey('last_status')) {
      context.handle(
        _lastStatusMeta,
        lastStatus.isAcceptableOrUnknown(data['last_status']!, _lastStatusMeta),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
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
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncPair map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncPair(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      localPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_path'],
      )!,
      driveFolderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}drive_folder_id'],
      )!,
      driveFolderName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}drive_folder_name'],
      )!,
      mode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mode'],
      )!,
      conflictStrategy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conflict_strategy'],
      )!,
      filterJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}filter_json'],
      )!,
      constraintsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}constraints_json'],
      )!,
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      startPageToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_page_token'],
      ),
      lastSyncAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_sync_at'],
      ),
      lastStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_status'],
      ),
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SyncPairsTable createAlias(String alias) {
    return $SyncPairsTable(attachedDatabase, alias);
  }
}

class SyncPair extends DataClass implements Insertable<SyncPair> {
  final String id;
  final String accountId;
  final String name;
  final String localPath;
  final String driveFolderId;
  final String driveFolderName;
  final String mode;
  final String conflictStrategy;
  final String filterJson;
  final String constraintsJson;
  final bool enabled;
  final String? startPageToken;
  final DateTime? lastSyncAt;
  final String? lastStatus;
  final String? lastError;
  final DateTime createdAt;
  final DateTime updatedAt;
  const SyncPair({
    required this.id,
    required this.accountId,
    required this.name,
    required this.localPath,
    required this.driveFolderId,
    required this.driveFolderName,
    required this.mode,
    required this.conflictStrategy,
    required this.filterJson,
    required this.constraintsJson,
    required this.enabled,
    this.startPageToken,
    this.lastSyncAt,
    this.lastStatus,
    this.lastError,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    map['name'] = Variable<String>(name);
    map['local_path'] = Variable<String>(localPath);
    map['drive_folder_id'] = Variable<String>(driveFolderId);
    map['drive_folder_name'] = Variable<String>(driveFolderName);
    map['mode'] = Variable<String>(mode);
    map['conflict_strategy'] = Variable<String>(conflictStrategy);
    map['filter_json'] = Variable<String>(filterJson);
    map['constraints_json'] = Variable<String>(constraintsJson);
    map['enabled'] = Variable<bool>(enabled);
    if (!nullToAbsent || startPageToken != null) {
      map['start_page_token'] = Variable<String>(startPageToken);
    }
    if (!nullToAbsent || lastSyncAt != null) {
      map['last_sync_at'] = Variable<DateTime>(lastSyncAt);
    }
    if (!nullToAbsent || lastStatus != null) {
      map['last_status'] = Variable<String>(lastStatus);
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  SyncPairsCompanion toCompanion(bool nullToAbsent) {
    return SyncPairsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      name: Value(name),
      localPath: Value(localPath),
      driveFolderId: Value(driveFolderId),
      driveFolderName: Value(driveFolderName),
      mode: Value(mode),
      conflictStrategy: Value(conflictStrategy),
      filterJson: Value(filterJson),
      constraintsJson: Value(constraintsJson),
      enabled: Value(enabled),
      startPageToken: startPageToken == null && nullToAbsent
          ? const Value.absent()
          : Value(startPageToken),
      lastSyncAt: lastSyncAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncAt),
      lastStatus: lastStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(lastStatus),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory SyncPair.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncPair(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      name: serializer.fromJson<String>(json['name']),
      localPath: serializer.fromJson<String>(json['localPath']),
      driveFolderId: serializer.fromJson<String>(json['driveFolderId']),
      driveFolderName: serializer.fromJson<String>(json['driveFolderName']),
      mode: serializer.fromJson<String>(json['mode']),
      conflictStrategy: serializer.fromJson<String>(json['conflictStrategy']),
      filterJson: serializer.fromJson<String>(json['filterJson']),
      constraintsJson: serializer.fromJson<String>(json['constraintsJson']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      startPageToken: serializer.fromJson<String?>(json['startPageToken']),
      lastSyncAt: serializer.fromJson<DateTime?>(json['lastSyncAt']),
      lastStatus: serializer.fromJson<String?>(json['lastStatus']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String>(accountId),
      'name': serializer.toJson<String>(name),
      'localPath': serializer.toJson<String>(localPath),
      'driveFolderId': serializer.toJson<String>(driveFolderId),
      'driveFolderName': serializer.toJson<String>(driveFolderName),
      'mode': serializer.toJson<String>(mode),
      'conflictStrategy': serializer.toJson<String>(conflictStrategy),
      'filterJson': serializer.toJson<String>(filterJson),
      'constraintsJson': serializer.toJson<String>(constraintsJson),
      'enabled': serializer.toJson<bool>(enabled),
      'startPageToken': serializer.toJson<String?>(startPageToken),
      'lastSyncAt': serializer.toJson<DateTime?>(lastSyncAt),
      'lastStatus': serializer.toJson<String?>(lastStatus),
      'lastError': serializer.toJson<String?>(lastError),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  SyncPair copyWith({
    String? id,
    String? accountId,
    String? name,
    String? localPath,
    String? driveFolderId,
    String? driveFolderName,
    String? mode,
    String? conflictStrategy,
    String? filterJson,
    String? constraintsJson,
    bool? enabled,
    Value<String?> startPageToken = const Value.absent(),
    Value<DateTime?> lastSyncAt = const Value.absent(),
    Value<String?> lastStatus = const Value.absent(),
    Value<String?> lastError = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => SyncPair(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    name: name ?? this.name,
    localPath: localPath ?? this.localPath,
    driveFolderId: driveFolderId ?? this.driveFolderId,
    driveFolderName: driveFolderName ?? this.driveFolderName,
    mode: mode ?? this.mode,
    conflictStrategy: conflictStrategy ?? this.conflictStrategy,
    filterJson: filterJson ?? this.filterJson,
    constraintsJson: constraintsJson ?? this.constraintsJson,
    enabled: enabled ?? this.enabled,
    startPageToken: startPageToken.present
        ? startPageToken.value
        : this.startPageToken,
    lastSyncAt: lastSyncAt.present ? lastSyncAt.value : this.lastSyncAt,
    lastStatus: lastStatus.present ? lastStatus.value : this.lastStatus,
    lastError: lastError.present ? lastError.value : this.lastError,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SyncPair copyWithCompanion(SyncPairsCompanion data) {
    return SyncPair(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      name: data.name.present ? data.name.value : this.name,
      localPath: data.localPath.present ? data.localPath.value : this.localPath,
      driveFolderId: data.driveFolderId.present
          ? data.driveFolderId.value
          : this.driveFolderId,
      driveFolderName: data.driveFolderName.present
          ? data.driveFolderName.value
          : this.driveFolderName,
      mode: data.mode.present ? data.mode.value : this.mode,
      conflictStrategy: data.conflictStrategy.present
          ? data.conflictStrategy.value
          : this.conflictStrategy,
      filterJson: data.filterJson.present
          ? data.filterJson.value
          : this.filterJson,
      constraintsJson: data.constraintsJson.present
          ? data.constraintsJson.value
          : this.constraintsJson,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      startPageToken: data.startPageToken.present
          ? data.startPageToken.value
          : this.startPageToken,
      lastSyncAt: data.lastSyncAt.present
          ? data.lastSyncAt.value
          : this.lastSyncAt,
      lastStatus: data.lastStatus.present
          ? data.lastStatus.value
          : this.lastStatus,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncPair(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('name: $name, ')
          ..write('localPath: $localPath, ')
          ..write('driveFolderId: $driveFolderId, ')
          ..write('driveFolderName: $driveFolderName, ')
          ..write('mode: $mode, ')
          ..write('conflictStrategy: $conflictStrategy, ')
          ..write('filterJson: $filterJson, ')
          ..write('constraintsJson: $constraintsJson, ')
          ..write('enabled: $enabled, ')
          ..write('startPageToken: $startPageToken, ')
          ..write('lastSyncAt: $lastSyncAt, ')
          ..write('lastStatus: $lastStatus, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    name,
    localPath,
    driveFolderId,
    driveFolderName,
    mode,
    conflictStrategy,
    filterJson,
    constraintsJson,
    enabled,
    startPageToken,
    lastSyncAt,
    lastStatus,
    lastError,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncPair &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.name == this.name &&
          other.localPath == this.localPath &&
          other.driveFolderId == this.driveFolderId &&
          other.driveFolderName == this.driveFolderName &&
          other.mode == this.mode &&
          other.conflictStrategy == this.conflictStrategy &&
          other.filterJson == this.filterJson &&
          other.constraintsJson == this.constraintsJson &&
          other.enabled == this.enabled &&
          other.startPageToken == this.startPageToken &&
          other.lastSyncAt == this.lastSyncAt &&
          other.lastStatus == this.lastStatus &&
          other.lastError == this.lastError &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class SyncPairsCompanion extends UpdateCompanion<SyncPair> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<String> name;
  final Value<String> localPath;
  final Value<String> driveFolderId;
  final Value<String> driveFolderName;
  final Value<String> mode;
  final Value<String> conflictStrategy;
  final Value<String> filterJson;
  final Value<String> constraintsJson;
  final Value<bool> enabled;
  final Value<String?> startPageToken;
  final Value<DateTime?> lastSyncAt;
  final Value<String?> lastStatus;
  final Value<String?> lastError;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const SyncPairsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.name = const Value.absent(),
    this.localPath = const Value.absent(),
    this.driveFolderId = const Value.absent(),
    this.driveFolderName = const Value.absent(),
    this.mode = const Value.absent(),
    this.conflictStrategy = const Value.absent(),
    this.filterJson = const Value.absent(),
    this.constraintsJson = const Value.absent(),
    this.enabled = const Value.absent(),
    this.startPageToken = const Value.absent(),
    this.lastSyncAt = const Value.absent(),
    this.lastStatus = const Value.absent(),
    this.lastError = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncPairsCompanion.insert({
    required String id,
    required String accountId,
    required String name,
    required String localPath,
    required String driveFolderId,
    required String driveFolderName,
    required String mode,
    required String conflictStrategy,
    required String filterJson,
    required String constraintsJson,
    this.enabled = const Value.absent(),
    this.startPageToken = const Value.absent(),
    this.lastSyncAt = const Value.absent(),
    this.lastStatus = const Value.absent(),
    this.lastError = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       accountId = Value(accountId),
       name = Value(name),
       localPath = Value(localPath),
       driveFolderId = Value(driveFolderId),
       driveFolderName = Value(driveFolderName),
       mode = Value(mode),
       conflictStrategy = Value(conflictStrategy),
       filterJson = Value(filterJson),
       constraintsJson = Value(constraintsJson),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<SyncPair> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<String>? name,
    Expression<String>? localPath,
    Expression<String>? driveFolderId,
    Expression<String>? driveFolderName,
    Expression<String>? mode,
    Expression<String>? conflictStrategy,
    Expression<String>? filterJson,
    Expression<String>? constraintsJson,
    Expression<bool>? enabled,
    Expression<String>? startPageToken,
    Expression<DateTime>? lastSyncAt,
    Expression<String>? lastStatus,
    Expression<String>? lastError,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (name != null) 'name': name,
      if (localPath != null) 'local_path': localPath,
      if (driveFolderId != null) 'drive_folder_id': driveFolderId,
      if (driveFolderName != null) 'drive_folder_name': driveFolderName,
      if (mode != null) 'mode': mode,
      if (conflictStrategy != null) 'conflict_strategy': conflictStrategy,
      if (filterJson != null) 'filter_json': filterJson,
      if (constraintsJson != null) 'constraints_json': constraintsJson,
      if (enabled != null) 'enabled': enabled,
      if (startPageToken != null) 'start_page_token': startPageToken,
      if (lastSyncAt != null) 'last_sync_at': lastSyncAt,
      if (lastStatus != null) 'last_status': lastStatus,
      if (lastError != null) 'last_error': lastError,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncPairsCompanion copyWith({
    Value<String>? id,
    Value<String>? accountId,
    Value<String>? name,
    Value<String>? localPath,
    Value<String>? driveFolderId,
    Value<String>? driveFolderName,
    Value<String>? mode,
    Value<String>? conflictStrategy,
    Value<String>? filterJson,
    Value<String>? constraintsJson,
    Value<bool>? enabled,
    Value<String?>? startPageToken,
    Value<DateTime?>? lastSyncAt,
    Value<String?>? lastStatus,
    Value<String?>? lastError,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return SyncPairsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      name: name ?? this.name,
      localPath: localPath ?? this.localPath,
      driveFolderId: driveFolderId ?? this.driveFolderId,
      driveFolderName: driveFolderName ?? this.driveFolderName,
      mode: mode ?? this.mode,
      conflictStrategy: conflictStrategy ?? this.conflictStrategy,
      filterJson: filterJson ?? this.filterJson,
      constraintsJson: constraintsJson ?? this.constraintsJson,
      enabled: enabled ?? this.enabled,
      startPageToken: startPageToken ?? this.startPageToken,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      lastStatus: lastStatus ?? this.lastStatus,
      lastError: lastError ?? this.lastError,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (localPath.present) {
      map['local_path'] = Variable<String>(localPath.value);
    }
    if (driveFolderId.present) {
      map['drive_folder_id'] = Variable<String>(driveFolderId.value);
    }
    if (driveFolderName.present) {
      map['drive_folder_name'] = Variable<String>(driveFolderName.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (conflictStrategy.present) {
      map['conflict_strategy'] = Variable<String>(conflictStrategy.value);
    }
    if (filterJson.present) {
      map['filter_json'] = Variable<String>(filterJson.value);
    }
    if (constraintsJson.present) {
      map['constraints_json'] = Variable<String>(constraintsJson.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (startPageToken.present) {
      map['start_page_token'] = Variable<String>(startPageToken.value);
    }
    if (lastSyncAt.present) {
      map['last_sync_at'] = Variable<DateTime>(lastSyncAt.value);
    }
    if (lastStatus.present) {
      map['last_status'] = Variable<String>(lastStatus.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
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
    return (StringBuffer('SyncPairsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('name: $name, ')
          ..write('localPath: $localPath, ')
          ..write('driveFolderId: $driveFolderId, ')
          ..write('driveFolderName: $driveFolderName, ')
          ..write('mode: $mode, ')
          ..write('conflictStrategy: $conflictStrategy, ')
          ..write('filterJson: $filterJson, ')
          ..write('constraintsJson: $constraintsJson, ')
          ..write('enabled: $enabled, ')
          ..write('startPageToken: $startPageToken, ')
          ..write('lastSyncAt: $lastSyncAt, ')
          ..write('lastStatus: $lastStatus, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncEntriesTable extends SyncEntries
    with TableInfo<$SyncEntriesTable, SyncEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _pairIdMeta = const VerificationMeta('pairId');
  @override
  late final GeneratedColumn<String> pairId = GeneratedColumn<String>(
    'pair_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sync_pairs (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _relativePathMeta = const VerificationMeta(
    'relativePath',
  );
  @override
  late final GeneratedColumn<String> relativePath = GeneratedColumn<String>(
    'relative_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _driveFileIdMeta = const VerificationMeta(
    'driveFileId',
  );
  @override
  late final GeneratedColumn<String> driveFileId = GeneratedColumn<String>(
    'drive_file_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isDirMeta = const VerificationMeta('isDir');
  @override
  late final GeneratedColumn<bool> isDir = GeneratedColumn<bool>(
    'is_dir',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_dir" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _baseLocalSizeMeta = const VerificationMeta(
    'baseLocalSize',
  );
  @override
  late final GeneratedColumn<int> baseLocalSize = GeneratedColumn<int>(
    'base_local_size',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _baseLocalModifiedMsMeta =
      const VerificationMeta('baseLocalModifiedMs');
  @override
  late final GeneratedColumn<int> baseLocalModifiedMs = GeneratedColumn<int>(
    'base_local_modified_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _baseLocalMd5Meta = const VerificationMeta(
    'baseLocalMd5',
  );
  @override
  late final GeneratedColumn<String> baseLocalMd5 = GeneratedColumn<String>(
    'base_local_md5',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _baseRemoteIdMeta = const VerificationMeta(
    'baseRemoteId',
  );
  @override
  late final GeneratedColumn<String> baseRemoteId = GeneratedColumn<String>(
    'base_remote_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _baseRemoteMd5Meta = const VerificationMeta(
    'baseRemoteMd5',
  );
  @override
  late final GeneratedColumn<String> baseRemoteMd5 = GeneratedColumn<String>(
    'base_remote_md5',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _baseRemoteVersionMeta = const VerificationMeta(
    'baseRemoteVersion',
  );
  @override
  late final GeneratedColumn<String> baseRemoteVersion =
      GeneratedColumn<String>(
        'base_remote_version',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _baseRemoteModifiedMsMeta =
      const VerificationMeta('baseRemoteModifiedMs');
  @override
  late final GeneratedColumn<int> baseRemoteModifiedMs = GeneratedColumn<int>(
    'base_remote_modified_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localDeletedMeta = const VerificationMeta(
    'localDeleted',
  );
  @override
  late final GeneratedColumn<bool> localDeleted = GeneratedColumn<bool>(
    'local_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("local_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _remoteDeletedMeta = const VerificationMeta(
    'remoteDeleted',
  );
  @override
  late final GeneratedColumn<bool> remoteDeleted = GeneratedColumn<bool>(
    'remote_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("remote_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lastSyncedAtMeta = const VerificationMeta(
    'lastSyncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSyncedAt = GeneratedColumn<DateTime>(
    'last_synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    pairId,
    relativePath,
    driveFileId,
    isDir,
    baseLocalSize,
    baseLocalModifiedMs,
    baseLocalMd5,
    baseRemoteId,
    baseRemoteMd5,
    baseRemoteVersion,
    baseRemoteModifiedMs,
    localDeleted,
    remoteDeleted,
    lastSyncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('pair_id')) {
      context.handle(
        _pairIdMeta,
        pairId.isAcceptableOrUnknown(data['pair_id']!, _pairIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pairIdMeta);
    }
    if (data.containsKey('relative_path')) {
      context.handle(
        _relativePathMeta,
        relativePath.isAcceptableOrUnknown(
          data['relative_path']!,
          _relativePathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_relativePathMeta);
    }
    if (data.containsKey('drive_file_id')) {
      context.handle(
        _driveFileIdMeta,
        driveFileId.isAcceptableOrUnknown(
          data['drive_file_id']!,
          _driveFileIdMeta,
        ),
      );
    }
    if (data.containsKey('is_dir')) {
      context.handle(
        _isDirMeta,
        isDir.isAcceptableOrUnknown(data['is_dir']!, _isDirMeta),
      );
    }
    if (data.containsKey('base_local_size')) {
      context.handle(
        _baseLocalSizeMeta,
        baseLocalSize.isAcceptableOrUnknown(
          data['base_local_size']!,
          _baseLocalSizeMeta,
        ),
      );
    }
    if (data.containsKey('base_local_modified_ms')) {
      context.handle(
        _baseLocalModifiedMsMeta,
        baseLocalModifiedMs.isAcceptableOrUnknown(
          data['base_local_modified_ms']!,
          _baseLocalModifiedMsMeta,
        ),
      );
    }
    if (data.containsKey('base_local_md5')) {
      context.handle(
        _baseLocalMd5Meta,
        baseLocalMd5.isAcceptableOrUnknown(
          data['base_local_md5']!,
          _baseLocalMd5Meta,
        ),
      );
    }
    if (data.containsKey('base_remote_id')) {
      context.handle(
        _baseRemoteIdMeta,
        baseRemoteId.isAcceptableOrUnknown(
          data['base_remote_id']!,
          _baseRemoteIdMeta,
        ),
      );
    }
    if (data.containsKey('base_remote_md5')) {
      context.handle(
        _baseRemoteMd5Meta,
        baseRemoteMd5.isAcceptableOrUnknown(
          data['base_remote_md5']!,
          _baseRemoteMd5Meta,
        ),
      );
    }
    if (data.containsKey('base_remote_version')) {
      context.handle(
        _baseRemoteVersionMeta,
        baseRemoteVersion.isAcceptableOrUnknown(
          data['base_remote_version']!,
          _baseRemoteVersionMeta,
        ),
      );
    }
    if (data.containsKey('base_remote_modified_ms')) {
      context.handle(
        _baseRemoteModifiedMsMeta,
        baseRemoteModifiedMs.isAcceptableOrUnknown(
          data['base_remote_modified_ms']!,
          _baseRemoteModifiedMsMeta,
        ),
      );
    }
    if (data.containsKey('local_deleted')) {
      context.handle(
        _localDeletedMeta,
        localDeleted.isAcceptableOrUnknown(
          data['local_deleted']!,
          _localDeletedMeta,
        ),
      );
    }
    if (data.containsKey('remote_deleted')) {
      context.handle(
        _remoteDeletedMeta,
        remoteDeleted.isAcceptableOrUnknown(
          data['remote_deleted']!,
          _remoteDeletedMeta,
        ),
      );
    }
    if (data.containsKey('last_synced_at')) {
      context.handle(
        _lastSyncedAtMeta,
        lastSyncedAt.isAcceptableOrUnknown(
          data['last_synced_at']!,
          _lastSyncedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {pairId, relativePath},
  ];
  @override
  SyncEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      pairId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pair_id'],
      )!,
      relativePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}relative_path'],
      )!,
      driveFileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}drive_file_id'],
      ),
      isDir: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_dir'],
      )!,
      baseLocalSize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}base_local_size'],
      ),
      baseLocalModifiedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}base_local_modified_ms'],
      ),
      baseLocalMd5: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_local_md5'],
      ),
      baseRemoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_remote_id'],
      ),
      baseRemoteMd5: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_remote_md5'],
      ),
      baseRemoteVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_remote_version'],
      ),
      baseRemoteModifiedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}base_remote_modified_ms'],
      ),
      localDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}local_deleted'],
      )!,
      remoteDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}remote_deleted'],
      )!,
      lastSyncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_synced_at'],
      ),
    );
  }

  @override
  $SyncEntriesTable createAlias(String alias) {
    return $SyncEntriesTable(attachedDatabase, alias);
  }
}

class SyncEntry extends DataClass implements Insertable<SyncEntry> {
  final int id;
  final String pairId;
  final String relativePath;
  final String? driveFileId;
  final bool isDir;
  final int? baseLocalSize;
  final int? baseLocalModifiedMs;
  final String? baseLocalMd5;
  final String? baseRemoteId;
  final String? baseRemoteMd5;
  final String? baseRemoteVersion;
  final int? baseRemoteModifiedMs;
  final bool localDeleted;
  final bool remoteDeleted;
  final DateTime? lastSyncedAt;
  const SyncEntry({
    required this.id,
    required this.pairId,
    required this.relativePath,
    this.driveFileId,
    required this.isDir,
    this.baseLocalSize,
    this.baseLocalModifiedMs,
    this.baseLocalMd5,
    this.baseRemoteId,
    this.baseRemoteMd5,
    this.baseRemoteVersion,
    this.baseRemoteModifiedMs,
    required this.localDeleted,
    required this.remoteDeleted,
    this.lastSyncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['pair_id'] = Variable<String>(pairId);
    map['relative_path'] = Variable<String>(relativePath);
    if (!nullToAbsent || driveFileId != null) {
      map['drive_file_id'] = Variable<String>(driveFileId);
    }
    map['is_dir'] = Variable<bool>(isDir);
    if (!nullToAbsent || baseLocalSize != null) {
      map['base_local_size'] = Variable<int>(baseLocalSize);
    }
    if (!nullToAbsent || baseLocalModifiedMs != null) {
      map['base_local_modified_ms'] = Variable<int>(baseLocalModifiedMs);
    }
    if (!nullToAbsent || baseLocalMd5 != null) {
      map['base_local_md5'] = Variable<String>(baseLocalMd5);
    }
    if (!nullToAbsent || baseRemoteId != null) {
      map['base_remote_id'] = Variable<String>(baseRemoteId);
    }
    if (!nullToAbsent || baseRemoteMd5 != null) {
      map['base_remote_md5'] = Variable<String>(baseRemoteMd5);
    }
    if (!nullToAbsent || baseRemoteVersion != null) {
      map['base_remote_version'] = Variable<String>(baseRemoteVersion);
    }
    if (!nullToAbsent || baseRemoteModifiedMs != null) {
      map['base_remote_modified_ms'] = Variable<int>(baseRemoteModifiedMs);
    }
    map['local_deleted'] = Variable<bool>(localDeleted);
    map['remote_deleted'] = Variable<bool>(remoteDeleted);
    if (!nullToAbsent || lastSyncedAt != null) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt);
    }
    return map;
  }

  SyncEntriesCompanion toCompanion(bool nullToAbsent) {
    return SyncEntriesCompanion(
      id: Value(id),
      pairId: Value(pairId),
      relativePath: Value(relativePath),
      driveFileId: driveFileId == null && nullToAbsent
          ? const Value.absent()
          : Value(driveFileId),
      isDir: Value(isDir),
      baseLocalSize: baseLocalSize == null && nullToAbsent
          ? const Value.absent()
          : Value(baseLocalSize),
      baseLocalModifiedMs: baseLocalModifiedMs == null && nullToAbsent
          ? const Value.absent()
          : Value(baseLocalModifiedMs),
      baseLocalMd5: baseLocalMd5 == null && nullToAbsent
          ? const Value.absent()
          : Value(baseLocalMd5),
      baseRemoteId: baseRemoteId == null && nullToAbsent
          ? const Value.absent()
          : Value(baseRemoteId),
      baseRemoteMd5: baseRemoteMd5 == null && nullToAbsent
          ? const Value.absent()
          : Value(baseRemoteMd5),
      baseRemoteVersion: baseRemoteVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(baseRemoteVersion),
      baseRemoteModifiedMs: baseRemoteModifiedMs == null && nullToAbsent
          ? const Value.absent()
          : Value(baseRemoteModifiedMs),
      localDeleted: Value(localDeleted),
      remoteDeleted: Value(remoteDeleted),
      lastSyncedAt: lastSyncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncedAt),
    );
  }

  factory SyncEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncEntry(
      id: serializer.fromJson<int>(json['id']),
      pairId: serializer.fromJson<String>(json['pairId']),
      relativePath: serializer.fromJson<String>(json['relativePath']),
      driveFileId: serializer.fromJson<String?>(json['driveFileId']),
      isDir: serializer.fromJson<bool>(json['isDir']),
      baseLocalSize: serializer.fromJson<int?>(json['baseLocalSize']),
      baseLocalModifiedMs: serializer.fromJson<int?>(
        json['baseLocalModifiedMs'],
      ),
      baseLocalMd5: serializer.fromJson<String?>(json['baseLocalMd5']),
      baseRemoteId: serializer.fromJson<String?>(json['baseRemoteId']),
      baseRemoteMd5: serializer.fromJson<String?>(json['baseRemoteMd5']),
      baseRemoteVersion: serializer.fromJson<String?>(
        json['baseRemoteVersion'],
      ),
      baseRemoteModifiedMs: serializer.fromJson<int?>(
        json['baseRemoteModifiedMs'],
      ),
      localDeleted: serializer.fromJson<bool>(json['localDeleted']),
      remoteDeleted: serializer.fromJson<bool>(json['remoteDeleted']),
      lastSyncedAt: serializer.fromJson<DateTime?>(json['lastSyncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'pairId': serializer.toJson<String>(pairId),
      'relativePath': serializer.toJson<String>(relativePath),
      'driveFileId': serializer.toJson<String?>(driveFileId),
      'isDir': serializer.toJson<bool>(isDir),
      'baseLocalSize': serializer.toJson<int?>(baseLocalSize),
      'baseLocalModifiedMs': serializer.toJson<int?>(baseLocalModifiedMs),
      'baseLocalMd5': serializer.toJson<String?>(baseLocalMd5),
      'baseRemoteId': serializer.toJson<String?>(baseRemoteId),
      'baseRemoteMd5': serializer.toJson<String?>(baseRemoteMd5),
      'baseRemoteVersion': serializer.toJson<String?>(baseRemoteVersion),
      'baseRemoteModifiedMs': serializer.toJson<int?>(baseRemoteModifiedMs),
      'localDeleted': serializer.toJson<bool>(localDeleted),
      'remoteDeleted': serializer.toJson<bool>(remoteDeleted),
      'lastSyncedAt': serializer.toJson<DateTime?>(lastSyncedAt),
    };
  }

  SyncEntry copyWith({
    int? id,
    String? pairId,
    String? relativePath,
    Value<String?> driveFileId = const Value.absent(),
    bool? isDir,
    Value<int?> baseLocalSize = const Value.absent(),
    Value<int?> baseLocalModifiedMs = const Value.absent(),
    Value<String?> baseLocalMd5 = const Value.absent(),
    Value<String?> baseRemoteId = const Value.absent(),
    Value<String?> baseRemoteMd5 = const Value.absent(),
    Value<String?> baseRemoteVersion = const Value.absent(),
    Value<int?> baseRemoteModifiedMs = const Value.absent(),
    bool? localDeleted,
    bool? remoteDeleted,
    Value<DateTime?> lastSyncedAt = const Value.absent(),
  }) => SyncEntry(
    id: id ?? this.id,
    pairId: pairId ?? this.pairId,
    relativePath: relativePath ?? this.relativePath,
    driveFileId: driveFileId.present ? driveFileId.value : this.driveFileId,
    isDir: isDir ?? this.isDir,
    baseLocalSize: baseLocalSize.present
        ? baseLocalSize.value
        : this.baseLocalSize,
    baseLocalModifiedMs: baseLocalModifiedMs.present
        ? baseLocalModifiedMs.value
        : this.baseLocalModifiedMs,
    baseLocalMd5: baseLocalMd5.present ? baseLocalMd5.value : this.baseLocalMd5,
    baseRemoteId: baseRemoteId.present ? baseRemoteId.value : this.baseRemoteId,
    baseRemoteMd5: baseRemoteMd5.present
        ? baseRemoteMd5.value
        : this.baseRemoteMd5,
    baseRemoteVersion: baseRemoteVersion.present
        ? baseRemoteVersion.value
        : this.baseRemoteVersion,
    baseRemoteModifiedMs: baseRemoteModifiedMs.present
        ? baseRemoteModifiedMs.value
        : this.baseRemoteModifiedMs,
    localDeleted: localDeleted ?? this.localDeleted,
    remoteDeleted: remoteDeleted ?? this.remoteDeleted,
    lastSyncedAt: lastSyncedAt.present ? lastSyncedAt.value : this.lastSyncedAt,
  );
  SyncEntry copyWithCompanion(SyncEntriesCompanion data) {
    return SyncEntry(
      id: data.id.present ? data.id.value : this.id,
      pairId: data.pairId.present ? data.pairId.value : this.pairId,
      relativePath: data.relativePath.present
          ? data.relativePath.value
          : this.relativePath,
      driveFileId: data.driveFileId.present
          ? data.driveFileId.value
          : this.driveFileId,
      isDir: data.isDir.present ? data.isDir.value : this.isDir,
      baseLocalSize: data.baseLocalSize.present
          ? data.baseLocalSize.value
          : this.baseLocalSize,
      baseLocalModifiedMs: data.baseLocalModifiedMs.present
          ? data.baseLocalModifiedMs.value
          : this.baseLocalModifiedMs,
      baseLocalMd5: data.baseLocalMd5.present
          ? data.baseLocalMd5.value
          : this.baseLocalMd5,
      baseRemoteId: data.baseRemoteId.present
          ? data.baseRemoteId.value
          : this.baseRemoteId,
      baseRemoteMd5: data.baseRemoteMd5.present
          ? data.baseRemoteMd5.value
          : this.baseRemoteMd5,
      baseRemoteVersion: data.baseRemoteVersion.present
          ? data.baseRemoteVersion.value
          : this.baseRemoteVersion,
      baseRemoteModifiedMs: data.baseRemoteModifiedMs.present
          ? data.baseRemoteModifiedMs.value
          : this.baseRemoteModifiedMs,
      localDeleted: data.localDeleted.present
          ? data.localDeleted.value
          : this.localDeleted,
      remoteDeleted: data.remoteDeleted.present
          ? data.remoteDeleted.value
          : this.remoteDeleted,
      lastSyncedAt: data.lastSyncedAt.present
          ? data.lastSyncedAt.value
          : this.lastSyncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncEntry(')
          ..write('id: $id, ')
          ..write('pairId: $pairId, ')
          ..write('relativePath: $relativePath, ')
          ..write('driveFileId: $driveFileId, ')
          ..write('isDir: $isDir, ')
          ..write('baseLocalSize: $baseLocalSize, ')
          ..write('baseLocalModifiedMs: $baseLocalModifiedMs, ')
          ..write('baseLocalMd5: $baseLocalMd5, ')
          ..write('baseRemoteId: $baseRemoteId, ')
          ..write('baseRemoteMd5: $baseRemoteMd5, ')
          ..write('baseRemoteVersion: $baseRemoteVersion, ')
          ..write('baseRemoteModifiedMs: $baseRemoteModifiedMs, ')
          ..write('localDeleted: $localDeleted, ')
          ..write('remoteDeleted: $remoteDeleted, ')
          ..write('lastSyncedAt: $lastSyncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    pairId,
    relativePath,
    driveFileId,
    isDir,
    baseLocalSize,
    baseLocalModifiedMs,
    baseLocalMd5,
    baseRemoteId,
    baseRemoteMd5,
    baseRemoteVersion,
    baseRemoteModifiedMs,
    localDeleted,
    remoteDeleted,
    lastSyncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncEntry &&
          other.id == this.id &&
          other.pairId == this.pairId &&
          other.relativePath == this.relativePath &&
          other.driveFileId == this.driveFileId &&
          other.isDir == this.isDir &&
          other.baseLocalSize == this.baseLocalSize &&
          other.baseLocalModifiedMs == this.baseLocalModifiedMs &&
          other.baseLocalMd5 == this.baseLocalMd5 &&
          other.baseRemoteId == this.baseRemoteId &&
          other.baseRemoteMd5 == this.baseRemoteMd5 &&
          other.baseRemoteVersion == this.baseRemoteVersion &&
          other.baseRemoteModifiedMs == this.baseRemoteModifiedMs &&
          other.localDeleted == this.localDeleted &&
          other.remoteDeleted == this.remoteDeleted &&
          other.lastSyncedAt == this.lastSyncedAt);
}

class SyncEntriesCompanion extends UpdateCompanion<SyncEntry> {
  final Value<int> id;
  final Value<String> pairId;
  final Value<String> relativePath;
  final Value<String?> driveFileId;
  final Value<bool> isDir;
  final Value<int?> baseLocalSize;
  final Value<int?> baseLocalModifiedMs;
  final Value<String?> baseLocalMd5;
  final Value<String?> baseRemoteId;
  final Value<String?> baseRemoteMd5;
  final Value<String?> baseRemoteVersion;
  final Value<int?> baseRemoteModifiedMs;
  final Value<bool> localDeleted;
  final Value<bool> remoteDeleted;
  final Value<DateTime?> lastSyncedAt;
  const SyncEntriesCompanion({
    this.id = const Value.absent(),
    this.pairId = const Value.absent(),
    this.relativePath = const Value.absent(),
    this.driveFileId = const Value.absent(),
    this.isDir = const Value.absent(),
    this.baseLocalSize = const Value.absent(),
    this.baseLocalModifiedMs = const Value.absent(),
    this.baseLocalMd5 = const Value.absent(),
    this.baseRemoteId = const Value.absent(),
    this.baseRemoteMd5 = const Value.absent(),
    this.baseRemoteVersion = const Value.absent(),
    this.baseRemoteModifiedMs = const Value.absent(),
    this.localDeleted = const Value.absent(),
    this.remoteDeleted = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
  });
  SyncEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String pairId,
    required String relativePath,
    this.driveFileId = const Value.absent(),
    this.isDir = const Value.absent(),
    this.baseLocalSize = const Value.absent(),
    this.baseLocalModifiedMs = const Value.absent(),
    this.baseLocalMd5 = const Value.absent(),
    this.baseRemoteId = const Value.absent(),
    this.baseRemoteMd5 = const Value.absent(),
    this.baseRemoteVersion = const Value.absent(),
    this.baseRemoteModifiedMs = const Value.absent(),
    this.localDeleted = const Value.absent(),
    this.remoteDeleted = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
  }) : pairId = Value(pairId),
       relativePath = Value(relativePath);
  static Insertable<SyncEntry> custom({
    Expression<int>? id,
    Expression<String>? pairId,
    Expression<String>? relativePath,
    Expression<String>? driveFileId,
    Expression<bool>? isDir,
    Expression<int>? baseLocalSize,
    Expression<int>? baseLocalModifiedMs,
    Expression<String>? baseLocalMd5,
    Expression<String>? baseRemoteId,
    Expression<String>? baseRemoteMd5,
    Expression<String>? baseRemoteVersion,
    Expression<int>? baseRemoteModifiedMs,
    Expression<bool>? localDeleted,
    Expression<bool>? remoteDeleted,
    Expression<DateTime>? lastSyncedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pairId != null) 'pair_id': pairId,
      if (relativePath != null) 'relative_path': relativePath,
      if (driveFileId != null) 'drive_file_id': driveFileId,
      if (isDir != null) 'is_dir': isDir,
      if (baseLocalSize != null) 'base_local_size': baseLocalSize,
      if (baseLocalModifiedMs != null)
        'base_local_modified_ms': baseLocalModifiedMs,
      if (baseLocalMd5 != null) 'base_local_md5': baseLocalMd5,
      if (baseRemoteId != null) 'base_remote_id': baseRemoteId,
      if (baseRemoteMd5 != null) 'base_remote_md5': baseRemoteMd5,
      if (baseRemoteVersion != null) 'base_remote_version': baseRemoteVersion,
      if (baseRemoteModifiedMs != null)
        'base_remote_modified_ms': baseRemoteModifiedMs,
      if (localDeleted != null) 'local_deleted': localDeleted,
      if (remoteDeleted != null) 'remote_deleted': remoteDeleted,
      if (lastSyncedAt != null) 'last_synced_at': lastSyncedAt,
    });
  }

  SyncEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? pairId,
    Value<String>? relativePath,
    Value<String?>? driveFileId,
    Value<bool>? isDir,
    Value<int?>? baseLocalSize,
    Value<int?>? baseLocalModifiedMs,
    Value<String?>? baseLocalMd5,
    Value<String?>? baseRemoteId,
    Value<String?>? baseRemoteMd5,
    Value<String?>? baseRemoteVersion,
    Value<int?>? baseRemoteModifiedMs,
    Value<bool>? localDeleted,
    Value<bool>? remoteDeleted,
    Value<DateTime?>? lastSyncedAt,
  }) {
    return SyncEntriesCompanion(
      id: id ?? this.id,
      pairId: pairId ?? this.pairId,
      relativePath: relativePath ?? this.relativePath,
      driveFileId: driveFileId ?? this.driveFileId,
      isDir: isDir ?? this.isDir,
      baseLocalSize: baseLocalSize ?? this.baseLocalSize,
      baseLocalModifiedMs: baseLocalModifiedMs ?? this.baseLocalModifiedMs,
      baseLocalMd5: baseLocalMd5 ?? this.baseLocalMd5,
      baseRemoteId: baseRemoteId ?? this.baseRemoteId,
      baseRemoteMd5: baseRemoteMd5 ?? this.baseRemoteMd5,
      baseRemoteVersion: baseRemoteVersion ?? this.baseRemoteVersion,
      baseRemoteModifiedMs: baseRemoteModifiedMs ?? this.baseRemoteModifiedMs,
      localDeleted: localDeleted ?? this.localDeleted,
      remoteDeleted: remoteDeleted ?? this.remoteDeleted,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (pairId.present) {
      map['pair_id'] = Variable<String>(pairId.value);
    }
    if (relativePath.present) {
      map['relative_path'] = Variable<String>(relativePath.value);
    }
    if (driveFileId.present) {
      map['drive_file_id'] = Variable<String>(driveFileId.value);
    }
    if (isDir.present) {
      map['is_dir'] = Variable<bool>(isDir.value);
    }
    if (baseLocalSize.present) {
      map['base_local_size'] = Variable<int>(baseLocalSize.value);
    }
    if (baseLocalModifiedMs.present) {
      map['base_local_modified_ms'] = Variable<int>(baseLocalModifiedMs.value);
    }
    if (baseLocalMd5.present) {
      map['base_local_md5'] = Variable<String>(baseLocalMd5.value);
    }
    if (baseRemoteId.present) {
      map['base_remote_id'] = Variable<String>(baseRemoteId.value);
    }
    if (baseRemoteMd5.present) {
      map['base_remote_md5'] = Variable<String>(baseRemoteMd5.value);
    }
    if (baseRemoteVersion.present) {
      map['base_remote_version'] = Variable<String>(baseRemoteVersion.value);
    }
    if (baseRemoteModifiedMs.present) {
      map['base_remote_modified_ms'] = Variable<int>(
        baseRemoteModifiedMs.value,
      );
    }
    if (localDeleted.present) {
      map['local_deleted'] = Variable<bool>(localDeleted.value);
    }
    if (remoteDeleted.present) {
      map['remote_deleted'] = Variable<bool>(remoteDeleted.value);
    }
    if (lastSyncedAt.present) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncEntriesCompanion(')
          ..write('id: $id, ')
          ..write('pairId: $pairId, ')
          ..write('relativePath: $relativePath, ')
          ..write('driveFileId: $driveFileId, ')
          ..write('isDir: $isDir, ')
          ..write('baseLocalSize: $baseLocalSize, ')
          ..write('baseLocalModifiedMs: $baseLocalModifiedMs, ')
          ..write('baseLocalMd5: $baseLocalMd5, ')
          ..write('baseRemoteId: $baseRemoteId, ')
          ..write('baseRemoteMd5: $baseRemoteMd5, ')
          ..write('baseRemoteVersion: $baseRemoteVersion, ')
          ..write('baseRemoteModifiedMs: $baseRemoteModifiedMs, ')
          ..write('localDeleted: $localDeleted, ')
          ..write('remoteDeleted: $remoteDeleted, ')
          ..write('lastSyncedAt: $lastSyncedAt')
          ..write(')'))
        .toString();
  }
}

class $SyncConflictsTable extends SyncConflicts
    with TableInfo<$SyncConflictsTable, SyncConflict> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncConflictsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _pairIdMeta = const VerificationMeta('pairId');
  @override
  late final GeneratedColumn<String> pairId = GeneratedColumn<String>(
    'pair_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sync_pairs (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _relativePathMeta = const VerificationMeta(
    'relativePath',
  );
  @override
  late final GeneratedColumn<String> relativePath = GeneratedColumn<String>(
    'relative_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localSizeMeta = const VerificationMeta(
    'localSize',
  );
  @override
  late final GeneratedColumn<int> localSize = GeneratedColumn<int>(
    'local_size',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localModifiedMsMeta = const VerificationMeta(
    'localModifiedMs',
  );
  @override
  late final GeneratedColumn<int> localModifiedMs = GeneratedColumn<int>(
    'local_modified_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localMd5Meta = const VerificationMeta(
    'localMd5',
  );
  @override
  late final GeneratedColumn<String> localMd5 = GeneratedColumn<String>(
    'local_md5',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _remoteFileIdMeta = const VerificationMeta(
    'remoteFileId',
  );
  @override
  late final GeneratedColumn<String> remoteFileId = GeneratedColumn<String>(
    'remote_file_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _remoteSizeMeta = const VerificationMeta(
    'remoteSize',
  );
  @override
  late final GeneratedColumn<int> remoteSize = GeneratedColumn<int>(
    'remote_size',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _remoteModifiedMsMeta = const VerificationMeta(
    'remoteModifiedMs',
  );
  @override
  late final GeneratedColumn<int> remoteModifiedMs = GeneratedColumn<int>(
    'remote_modified_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _remoteMd5Meta = const VerificationMeta(
    'remoteMd5',
  );
  @override
  late final GeneratedColumn<String> remoteMd5 = GeneratedColumn<String>(
    'remote_md5',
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
    requiredDuringInsert: false,
    defaultValue: const Constant('open'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    pairId,
    relativePath,
    localSize,
    localModifiedMs,
    localMd5,
    remoteFileId,
    remoteSize,
    remoteModifiedMs,
    remoteMd5,
    status,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_conflicts';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncConflict> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('pair_id')) {
      context.handle(
        _pairIdMeta,
        pairId.isAcceptableOrUnknown(data['pair_id']!, _pairIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pairIdMeta);
    }
    if (data.containsKey('relative_path')) {
      context.handle(
        _relativePathMeta,
        relativePath.isAcceptableOrUnknown(
          data['relative_path']!,
          _relativePathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_relativePathMeta);
    }
    if (data.containsKey('local_size')) {
      context.handle(
        _localSizeMeta,
        localSize.isAcceptableOrUnknown(data['local_size']!, _localSizeMeta),
      );
    }
    if (data.containsKey('local_modified_ms')) {
      context.handle(
        _localModifiedMsMeta,
        localModifiedMs.isAcceptableOrUnknown(
          data['local_modified_ms']!,
          _localModifiedMsMeta,
        ),
      );
    }
    if (data.containsKey('local_md5')) {
      context.handle(
        _localMd5Meta,
        localMd5.isAcceptableOrUnknown(data['local_md5']!, _localMd5Meta),
      );
    }
    if (data.containsKey('remote_file_id')) {
      context.handle(
        _remoteFileIdMeta,
        remoteFileId.isAcceptableOrUnknown(
          data['remote_file_id']!,
          _remoteFileIdMeta,
        ),
      );
    }
    if (data.containsKey('remote_size')) {
      context.handle(
        _remoteSizeMeta,
        remoteSize.isAcceptableOrUnknown(data['remote_size']!, _remoteSizeMeta),
      );
    }
    if (data.containsKey('remote_modified_ms')) {
      context.handle(
        _remoteModifiedMsMeta,
        remoteModifiedMs.isAcceptableOrUnknown(
          data['remote_modified_ms']!,
          _remoteModifiedMsMeta,
        ),
      );
    }
    if (data.containsKey('remote_md5')) {
      context.handle(
        _remoteMd5Meta,
        remoteMd5.isAcceptableOrUnknown(data['remote_md5']!, _remoteMd5Meta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncConflict map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncConflict(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      pairId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pair_id'],
      )!,
      relativePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}relative_path'],
      )!,
      localSize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_size'],
      ),
      localModifiedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_modified_ms'],
      ),
      localMd5: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_md5'],
      ),
      remoteFileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_file_id'],
      ),
      remoteSize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remote_size'],
      ),
      remoteModifiedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remote_modified_ms'],
      ),
      remoteMd5: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_md5'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SyncConflictsTable createAlias(String alias) {
    return $SyncConflictsTable(attachedDatabase, alias);
  }
}

class SyncConflict extends DataClass implements Insertable<SyncConflict> {
  final int id;
  final String pairId;
  final String relativePath;
  final int? localSize;
  final int? localModifiedMs;
  final String? localMd5;
  final String? remoteFileId;
  final int? remoteSize;
  final int? remoteModifiedMs;
  final String? remoteMd5;
  final String status;
  final DateTime createdAt;
  const SyncConflict({
    required this.id,
    required this.pairId,
    required this.relativePath,
    this.localSize,
    this.localModifiedMs,
    this.localMd5,
    this.remoteFileId,
    this.remoteSize,
    this.remoteModifiedMs,
    this.remoteMd5,
    required this.status,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['pair_id'] = Variable<String>(pairId);
    map['relative_path'] = Variable<String>(relativePath);
    if (!nullToAbsent || localSize != null) {
      map['local_size'] = Variable<int>(localSize);
    }
    if (!nullToAbsent || localModifiedMs != null) {
      map['local_modified_ms'] = Variable<int>(localModifiedMs);
    }
    if (!nullToAbsent || localMd5 != null) {
      map['local_md5'] = Variable<String>(localMd5);
    }
    if (!nullToAbsent || remoteFileId != null) {
      map['remote_file_id'] = Variable<String>(remoteFileId);
    }
    if (!nullToAbsent || remoteSize != null) {
      map['remote_size'] = Variable<int>(remoteSize);
    }
    if (!nullToAbsent || remoteModifiedMs != null) {
      map['remote_modified_ms'] = Variable<int>(remoteModifiedMs);
    }
    if (!nullToAbsent || remoteMd5 != null) {
      map['remote_md5'] = Variable<String>(remoteMd5);
    }
    map['status'] = Variable<String>(status);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SyncConflictsCompanion toCompanion(bool nullToAbsent) {
    return SyncConflictsCompanion(
      id: Value(id),
      pairId: Value(pairId),
      relativePath: Value(relativePath),
      localSize: localSize == null && nullToAbsent
          ? const Value.absent()
          : Value(localSize),
      localModifiedMs: localModifiedMs == null && nullToAbsent
          ? const Value.absent()
          : Value(localModifiedMs),
      localMd5: localMd5 == null && nullToAbsent
          ? const Value.absent()
          : Value(localMd5),
      remoteFileId: remoteFileId == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteFileId),
      remoteSize: remoteSize == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteSize),
      remoteModifiedMs: remoteModifiedMs == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteModifiedMs),
      remoteMd5: remoteMd5 == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteMd5),
      status: Value(status),
      createdAt: Value(createdAt),
    );
  }

  factory SyncConflict.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncConflict(
      id: serializer.fromJson<int>(json['id']),
      pairId: serializer.fromJson<String>(json['pairId']),
      relativePath: serializer.fromJson<String>(json['relativePath']),
      localSize: serializer.fromJson<int?>(json['localSize']),
      localModifiedMs: serializer.fromJson<int?>(json['localModifiedMs']),
      localMd5: serializer.fromJson<String?>(json['localMd5']),
      remoteFileId: serializer.fromJson<String?>(json['remoteFileId']),
      remoteSize: serializer.fromJson<int?>(json['remoteSize']),
      remoteModifiedMs: serializer.fromJson<int?>(json['remoteModifiedMs']),
      remoteMd5: serializer.fromJson<String?>(json['remoteMd5']),
      status: serializer.fromJson<String>(json['status']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'pairId': serializer.toJson<String>(pairId),
      'relativePath': serializer.toJson<String>(relativePath),
      'localSize': serializer.toJson<int?>(localSize),
      'localModifiedMs': serializer.toJson<int?>(localModifiedMs),
      'localMd5': serializer.toJson<String?>(localMd5),
      'remoteFileId': serializer.toJson<String?>(remoteFileId),
      'remoteSize': serializer.toJson<int?>(remoteSize),
      'remoteModifiedMs': serializer.toJson<int?>(remoteModifiedMs),
      'remoteMd5': serializer.toJson<String?>(remoteMd5),
      'status': serializer.toJson<String>(status),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SyncConflict copyWith({
    int? id,
    String? pairId,
    String? relativePath,
    Value<int?> localSize = const Value.absent(),
    Value<int?> localModifiedMs = const Value.absent(),
    Value<String?> localMd5 = const Value.absent(),
    Value<String?> remoteFileId = const Value.absent(),
    Value<int?> remoteSize = const Value.absent(),
    Value<int?> remoteModifiedMs = const Value.absent(),
    Value<String?> remoteMd5 = const Value.absent(),
    String? status,
    DateTime? createdAt,
  }) => SyncConflict(
    id: id ?? this.id,
    pairId: pairId ?? this.pairId,
    relativePath: relativePath ?? this.relativePath,
    localSize: localSize.present ? localSize.value : this.localSize,
    localModifiedMs: localModifiedMs.present
        ? localModifiedMs.value
        : this.localModifiedMs,
    localMd5: localMd5.present ? localMd5.value : this.localMd5,
    remoteFileId: remoteFileId.present ? remoteFileId.value : this.remoteFileId,
    remoteSize: remoteSize.present ? remoteSize.value : this.remoteSize,
    remoteModifiedMs: remoteModifiedMs.present
        ? remoteModifiedMs.value
        : this.remoteModifiedMs,
    remoteMd5: remoteMd5.present ? remoteMd5.value : this.remoteMd5,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
  );
  SyncConflict copyWithCompanion(SyncConflictsCompanion data) {
    return SyncConflict(
      id: data.id.present ? data.id.value : this.id,
      pairId: data.pairId.present ? data.pairId.value : this.pairId,
      relativePath: data.relativePath.present
          ? data.relativePath.value
          : this.relativePath,
      localSize: data.localSize.present ? data.localSize.value : this.localSize,
      localModifiedMs: data.localModifiedMs.present
          ? data.localModifiedMs.value
          : this.localModifiedMs,
      localMd5: data.localMd5.present ? data.localMd5.value : this.localMd5,
      remoteFileId: data.remoteFileId.present
          ? data.remoteFileId.value
          : this.remoteFileId,
      remoteSize: data.remoteSize.present
          ? data.remoteSize.value
          : this.remoteSize,
      remoteModifiedMs: data.remoteModifiedMs.present
          ? data.remoteModifiedMs.value
          : this.remoteModifiedMs,
      remoteMd5: data.remoteMd5.present ? data.remoteMd5.value : this.remoteMd5,
      status: data.status.present ? data.status.value : this.status,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncConflict(')
          ..write('id: $id, ')
          ..write('pairId: $pairId, ')
          ..write('relativePath: $relativePath, ')
          ..write('localSize: $localSize, ')
          ..write('localModifiedMs: $localModifiedMs, ')
          ..write('localMd5: $localMd5, ')
          ..write('remoteFileId: $remoteFileId, ')
          ..write('remoteSize: $remoteSize, ')
          ..write('remoteModifiedMs: $remoteModifiedMs, ')
          ..write('remoteMd5: $remoteMd5, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    pairId,
    relativePath,
    localSize,
    localModifiedMs,
    localMd5,
    remoteFileId,
    remoteSize,
    remoteModifiedMs,
    remoteMd5,
    status,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncConflict &&
          other.id == this.id &&
          other.pairId == this.pairId &&
          other.relativePath == this.relativePath &&
          other.localSize == this.localSize &&
          other.localModifiedMs == this.localModifiedMs &&
          other.localMd5 == this.localMd5 &&
          other.remoteFileId == this.remoteFileId &&
          other.remoteSize == this.remoteSize &&
          other.remoteModifiedMs == this.remoteModifiedMs &&
          other.remoteMd5 == this.remoteMd5 &&
          other.status == this.status &&
          other.createdAt == this.createdAt);
}

class SyncConflictsCompanion extends UpdateCompanion<SyncConflict> {
  final Value<int> id;
  final Value<String> pairId;
  final Value<String> relativePath;
  final Value<int?> localSize;
  final Value<int?> localModifiedMs;
  final Value<String?> localMd5;
  final Value<String?> remoteFileId;
  final Value<int?> remoteSize;
  final Value<int?> remoteModifiedMs;
  final Value<String?> remoteMd5;
  final Value<String> status;
  final Value<DateTime> createdAt;
  const SyncConflictsCompanion({
    this.id = const Value.absent(),
    this.pairId = const Value.absent(),
    this.relativePath = const Value.absent(),
    this.localSize = const Value.absent(),
    this.localModifiedMs = const Value.absent(),
    this.localMd5 = const Value.absent(),
    this.remoteFileId = const Value.absent(),
    this.remoteSize = const Value.absent(),
    this.remoteModifiedMs = const Value.absent(),
    this.remoteMd5 = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  SyncConflictsCompanion.insert({
    this.id = const Value.absent(),
    required String pairId,
    required String relativePath,
    this.localSize = const Value.absent(),
    this.localModifiedMs = const Value.absent(),
    this.localMd5 = const Value.absent(),
    this.remoteFileId = const Value.absent(),
    this.remoteSize = const Value.absent(),
    this.remoteModifiedMs = const Value.absent(),
    this.remoteMd5 = const Value.absent(),
    this.status = const Value.absent(),
    required DateTime createdAt,
  }) : pairId = Value(pairId),
       relativePath = Value(relativePath),
       createdAt = Value(createdAt);
  static Insertable<SyncConflict> custom({
    Expression<int>? id,
    Expression<String>? pairId,
    Expression<String>? relativePath,
    Expression<int>? localSize,
    Expression<int>? localModifiedMs,
    Expression<String>? localMd5,
    Expression<String>? remoteFileId,
    Expression<int>? remoteSize,
    Expression<int>? remoteModifiedMs,
    Expression<String>? remoteMd5,
    Expression<String>? status,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pairId != null) 'pair_id': pairId,
      if (relativePath != null) 'relative_path': relativePath,
      if (localSize != null) 'local_size': localSize,
      if (localModifiedMs != null) 'local_modified_ms': localModifiedMs,
      if (localMd5 != null) 'local_md5': localMd5,
      if (remoteFileId != null) 'remote_file_id': remoteFileId,
      if (remoteSize != null) 'remote_size': remoteSize,
      if (remoteModifiedMs != null) 'remote_modified_ms': remoteModifiedMs,
      if (remoteMd5 != null) 'remote_md5': remoteMd5,
      if (status != null) 'status': status,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  SyncConflictsCompanion copyWith({
    Value<int>? id,
    Value<String>? pairId,
    Value<String>? relativePath,
    Value<int?>? localSize,
    Value<int?>? localModifiedMs,
    Value<String?>? localMd5,
    Value<String?>? remoteFileId,
    Value<int?>? remoteSize,
    Value<int?>? remoteModifiedMs,
    Value<String?>? remoteMd5,
    Value<String>? status,
    Value<DateTime>? createdAt,
  }) {
    return SyncConflictsCompanion(
      id: id ?? this.id,
      pairId: pairId ?? this.pairId,
      relativePath: relativePath ?? this.relativePath,
      localSize: localSize ?? this.localSize,
      localModifiedMs: localModifiedMs ?? this.localModifiedMs,
      localMd5: localMd5 ?? this.localMd5,
      remoteFileId: remoteFileId ?? this.remoteFileId,
      remoteSize: remoteSize ?? this.remoteSize,
      remoteModifiedMs: remoteModifiedMs ?? this.remoteModifiedMs,
      remoteMd5: remoteMd5 ?? this.remoteMd5,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (pairId.present) {
      map['pair_id'] = Variable<String>(pairId.value);
    }
    if (relativePath.present) {
      map['relative_path'] = Variable<String>(relativePath.value);
    }
    if (localSize.present) {
      map['local_size'] = Variable<int>(localSize.value);
    }
    if (localModifiedMs.present) {
      map['local_modified_ms'] = Variable<int>(localModifiedMs.value);
    }
    if (localMd5.present) {
      map['local_md5'] = Variable<String>(localMd5.value);
    }
    if (remoteFileId.present) {
      map['remote_file_id'] = Variable<String>(remoteFileId.value);
    }
    if (remoteSize.present) {
      map['remote_size'] = Variable<int>(remoteSize.value);
    }
    if (remoteModifiedMs.present) {
      map['remote_modified_ms'] = Variable<int>(remoteModifiedMs.value);
    }
    if (remoteMd5.present) {
      map['remote_md5'] = Variable<String>(remoteMd5.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncConflictsCompanion(')
          ..write('id: $id, ')
          ..write('pairId: $pairId, ')
          ..write('relativePath: $relativePath, ')
          ..write('localSize: $localSize, ')
          ..write('localModifiedMs: $localModifiedMs, ')
          ..write('localMd5: $localMd5, ')
          ..write('remoteFileId: $remoteFileId, ')
          ..write('remoteSize: $remoteSize, ')
          ..write('remoteModifiedMs: $remoteModifiedMs, ')
          ..write('remoteMd5: $remoteMd5, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $SyncRunsTable extends SyncRuns with TableInfo<$SyncRunsTable, SyncRun> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncRunsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _pairIdMeta = const VerificationMeta('pairId');
  @override
  late final GeneratedColumn<String> pairId = GeneratedColumn<String>(
    'pair_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sync_pairs (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _finishedAtMeta = const VerificationMeta(
    'finishedAt',
  );
  @override
  late final GeneratedColumn<DateTime> finishedAt = GeneratedColumn<DateTime>(
    'finished_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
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
  static const VerificationMeta _isDryRunMeta = const VerificationMeta(
    'isDryRun',
  );
  @override
  late final GeneratedColumn<bool> isDryRun = GeneratedColumn<bool>(
    'is_dry_run',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_dry_run" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _uploadedMeta = const VerificationMeta(
    'uploaded',
  );
  @override
  late final GeneratedColumn<int> uploaded = GeneratedColumn<int>(
    'uploaded',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _downloadedMeta = const VerificationMeta(
    'downloaded',
  );
  @override
  late final GeneratedColumn<int> downloaded = GeneratedColumn<int>(
    'downloaded',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<int> deleted = GeneratedColumn<int>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _skippedMeta = const VerificationMeta(
    'skipped',
  );
  @override
  late final GeneratedColumn<int> skipped = GeneratedColumn<int>(
    'skipped',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _conflictsMeta = const VerificationMeta(
    'conflicts',
  );
  @override
  late final GeneratedColumn<int> conflicts = GeneratedColumn<int>(
    'conflicts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _errorsMeta = const VerificationMeta('errors');
  @override
  late final GeneratedColumn<int> errors = GeneratedColumn<int>(
    'errors',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _bytesUpMeta = const VerificationMeta(
    'bytesUp',
  );
  @override
  late final GeneratedColumn<int> bytesUp = GeneratedColumn<int>(
    'bytes_up',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _bytesDownMeta = const VerificationMeta(
    'bytesDown',
  );
  @override
  late final GeneratedColumn<int> bytesDown = GeneratedColumn<int>(
    'bytes_down',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _errorSummaryMeta = const VerificationMeta(
    'errorSummary',
  );
  @override
  late final GeneratedColumn<String> errorSummary = GeneratedColumn<String>(
    'error_summary',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    pairId,
    startedAt,
    finishedAt,
    status,
    isDryRun,
    uploaded,
    downloaded,
    deleted,
    skipped,
    conflicts,
    errors,
    bytesUp,
    bytesDown,
    errorSummary,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_runs';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncRun> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('pair_id')) {
      context.handle(
        _pairIdMeta,
        pairId.isAcceptableOrUnknown(data['pair_id']!, _pairIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pairIdMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('finished_at')) {
      context.handle(
        _finishedAtMeta,
        finishedAt.isAcceptableOrUnknown(data['finished_at']!, _finishedAtMeta),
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
    if (data.containsKey('is_dry_run')) {
      context.handle(
        _isDryRunMeta,
        isDryRun.isAcceptableOrUnknown(data['is_dry_run']!, _isDryRunMeta),
      );
    }
    if (data.containsKey('uploaded')) {
      context.handle(
        _uploadedMeta,
        uploaded.isAcceptableOrUnknown(data['uploaded']!, _uploadedMeta),
      );
    }
    if (data.containsKey('downloaded')) {
      context.handle(
        _downloadedMeta,
        downloaded.isAcceptableOrUnknown(data['downloaded']!, _downloadedMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('skipped')) {
      context.handle(
        _skippedMeta,
        skipped.isAcceptableOrUnknown(data['skipped']!, _skippedMeta),
      );
    }
    if (data.containsKey('conflicts')) {
      context.handle(
        _conflictsMeta,
        conflicts.isAcceptableOrUnknown(data['conflicts']!, _conflictsMeta),
      );
    }
    if (data.containsKey('errors')) {
      context.handle(
        _errorsMeta,
        errors.isAcceptableOrUnknown(data['errors']!, _errorsMeta),
      );
    }
    if (data.containsKey('bytes_up')) {
      context.handle(
        _bytesUpMeta,
        bytesUp.isAcceptableOrUnknown(data['bytes_up']!, _bytesUpMeta),
      );
    }
    if (data.containsKey('bytes_down')) {
      context.handle(
        _bytesDownMeta,
        bytesDown.isAcceptableOrUnknown(data['bytes_down']!, _bytesDownMeta),
      );
    }
    if (data.containsKey('error_summary')) {
      context.handle(
        _errorSummaryMeta,
        errorSummary.isAcceptableOrUnknown(
          data['error_summary']!,
          _errorSummaryMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncRun map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncRun(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      pairId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pair_id'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      finishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}finished_at'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      isDryRun: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_dry_run'],
      )!,
      uploaded: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}uploaded'],
      )!,
      downloaded: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}downloaded'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted'],
      )!,
      skipped: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}skipped'],
      )!,
      conflicts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}conflicts'],
      )!,
      errors: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}errors'],
      )!,
      bytesUp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bytes_up'],
      )!,
      bytesDown: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bytes_down'],
      )!,
      errorSummary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_summary'],
      ),
    );
  }

  @override
  $SyncRunsTable createAlias(String alias) {
    return $SyncRunsTable(attachedDatabase, alias);
  }
}

class SyncRun extends DataClass implements Insertable<SyncRun> {
  final int id;
  final String pairId;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final String status;
  final bool isDryRun;
  final int uploaded;
  final int downloaded;
  final int deleted;
  final int skipped;
  final int conflicts;
  final int errors;
  final int bytesUp;
  final int bytesDown;
  final String? errorSummary;
  const SyncRun({
    required this.id,
    required this.pairId,
    required this.startedAt,
    this.finishedAt,
    required this.status,
    required this.isDryRun,
    required this.uploaded,
    required this.downloaded,
    required this.deleted,
    required this.skipped,
    required this.conflicts,
    required this.errors,
    required this.bytesUp,
    required this.bytesDown,
    this.errorSummary,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['pair_id'] = Variable<String>(pairId);
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<DateTime>(finishedAt);
    }
    map['status'] = Variable<String>(status);
    map['is_dry_run'] = Variable<bool>(isDryRun);
    map['uploaded'] = Variable<int>(uploaded);
    map['downloaded'] = Variable<int>(downloaded);
    map['deleted'] = Variable<int>(deleted);
    map['skipped'] = Variable<int>(skipped);
    map['conflicts'] = Variable<int>(conflicts);
    map['errors'] = Variable<int>(errors);
    map['bytes_up'] = Variable<int>(bytesUp);
    map['bytes_down'] = Variable<int>(bytesDown);
    if (!nullToAbsent || errorSummary != null) {
      map['error_summary'] = Variable<String>(errorSummary);
    }
    return map;
  }

  SyncRunsCompanion toCompanion(bool nullToAbsent) {
    return SyncRunsCompanion(
      id: Value(id),
      pairId: Value(pairId),
      startedAt: Value(startedAt),
      finishedAt: finishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedAt),
      status: Value(status),
      isDryRun: Value(isDryRun),
      uploaded: Value(uploaded),
      downloaded: Value(downloaded),
      deleted: Value(deleted),
      skipped: Value(skipped),
      conflicts: Value(conflicts),
      errors: Value(errors),
      bytesUp: Value(bytesUp),
      bytesDown: Value(bytesDown),
      errorSummary: errorSummary == null && nullToAbsent
          ? const Value.absent()
          : Value(errorSummary),
    );
  }

  factory SyncRun.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncRun(
      id: serializer.fromJson<int>(json['id']),
      pairId: serializer.fromJson<String>(json['pairId']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      finishedAt: serializer.fromJson<DateTime?>(json['finishedAt']),
      status: serializer.fromJson<String>(json['status']),
      isDryRun: serializer.fromJson<bool>(json['isDryRun']),
      uploaded: serializer.fromJson<int>(json['uploaded']),
      downloaded: serializer.fromJson<int>(json['downloaded']),
      deleted: serializer.fromJson<int>(json['deleted']),
      skipped: serializer.fromJson<int>(json['skipped']),
      conflicts: serializer.fromJson<int>(json['conflicts']),
      errors: serializer.fromJson<int>(json['errors']),
      bytesUp: serializer.fromJson<int>(json['bytesUp']),
      bytesDown: serializer.fromJson<int>(json['bytesDown']),
      errorSummary: serializer.fromJson<String?>(json['errorSummary']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'pairId': serializer.toJson<String>(pairId),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'finishedAt': serializer.toJson<DateTime?>(finishedAt),
      'status': serializer.toJson<String>(status),
      'isDryRun': serializer.toJson<bool>(isDryRun),
      'uploaded': serializer.toJson<int>(uploaded),
      'downloaded': serializer.toJson<int>(downloaded),
      'deleted': serializer.toJson<int>(deleted),
      'skipped': serializer.toJson<int>(skipped),
      'conflicts': serializer.toJson<int>(conflicts),
      'errors': serializer.toJson<int>(errors),
      'bytesUp': serializer.toJson<int>(bytesUp),
      'bytesDown': serializer.toJson<int>(bytesDown),
      'errorSummary': serializer.toJson<String?>(errorSummary),
    };
  }

  SyncRun copyWith({
    int? id,
    String? pairId,
    DateTime? startedAt,
    Value<DateTime?> finishedAt = const Value.absent(),
    String? status,
    bool? isDryRun,
    int? uploaded,
    int? downloaded,
    int? deleted,
    int? skipped,
    int? conflicts,
    int? errors,
    int? bytesUp,
    int? bytesDown,
    Value<String?> errorSummary = const Value.absent(),
  }) => SyncRun(
    id: id ?? this.id,
    pairId: pairId ?? this.pairId,
    startedAt: startedAt ?? this.startedAt,
    finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
    status: status ?? this.status,
    isDryRun: isDryRun ?? this.isDryRun,
    uploaded: uploaded ?? this.uploaded,
    downloaded: downloaded ?? this.downloaded,
    deleted: deleted ?? this.deleted,
    skipped: skipped ?? this.skipped,
    conflicts: conflicts ?? this.conflicts,
    errors: errors ?? this.errors,
    bytesUp: bytesUp ?? this.bytesUp,
    bytesDown: bytesDown ?? this.bytesDown,
    errorSummary: errorSummary.present ? errorSummary.value : this.errorSummary,
  );
  SyncRun copyWithCompanion(SyncRunsCompanion data) {
    return SyncRun(
      id: data.id.present ? data.id.value : this.id,
      pairId: data.pairId.present ? data.pairId.value : this.pairId,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      finishedAt: data.finishedAt.present
          ? data.finishedAt.value
          : this.finishedAt,
      status: data.status.present ? data.status.value : this.status,
      isDryRun: data.isDryRun.present ? data.isDryRun.value : this.isDryRun,
      uploaded: data.uploaded.present ? data.uploaded.value : this.uploaded,
      downloaded: data.downloaded.present
          ? data.downloaded.value
          : this.downloaded,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      skipped: data.skipped.present ? data.skipped.value : this.skipped,
      conflicts: data.conflicts.present ? data.conflicts.value : this.conflicts,
      errors: data.errors.present ? data.errors.value : this.errors,
      bytesUp: data.bytesUp.present ? data.bytesUp.value : this.bytesUp,
      bytesDown: data.bytesDown.present ? data.bytesDown.value : this.bytesDown,
      errorSummary: data.errorSummary.present
          ? data.errorSummary.value
          : this.errorSummary,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncRun(')
          ..write('id: $id, ')
          ..write('pairId: $pairId, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('status: $status, ')
          ..write('isDryRun: $isDryRun, ')
          ..write('uploaded: $uploaded, ')
          ..write('downloaded: $downloaded, ')
          ..write('deleted: $deleted, ')
          ..write('skipped: $skipped, ')
          ..write('conflicts: $conflicts, ')
          ..write('errors: $errors, ')
          ..write('bytesUp: $bytesUp, ')
          ..write('bytesDown: $bytesDown, ')
          ..write('errorSummary: $errorSummary')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    pairId,
    startedAt,
    finishedAt,
    status,
    isDryRun,
    uploaded,
    downloaded,
    deleted,
    skipped,
    conflicts,
    errors,
    bytesUp,
    bytesDown,
    errorSummary,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncRun &&
          other.id == this.id &&
          other.pairId == this.pairId &&
          other.startedAt == this.startedAt &&
          other.finishedAt == this.finishedAt &&
          other.status == this.status &&
          other.isDryRun == this.isDryRun &&
          other.uploaded == this.uploaded &&
          other.downloaded == this.downloaded &&
          other.deleted == this.deleted &&
          other.skipped == this.skipped &&
          other.conflicts == this.conflicts &&
          other.errors == this.errors &&
          other.bytesUp == this.bytesUp &&
          other.bytesDown == this.bytesDown &&
          other.errorSummary == this.errorSummary);
}

class SyncRunsCompanion extends UpdateCompanion<SyncRun> {
  final Value<int> id;
  final Value<String> pairId;
  final Value<DateTime> startedAt;
  final Value<DateTime?> finishedAt;
  final Value<String> status;
  final Value<bool> isDryRun;
  final Value<int> uploaded;
  final Value<int> downloaded;
  final Value<int> deleted;
  final Value<int> skipped;
  final Value<int> conflicts;
  final Value<int> errors;
  final Value<int> bytesUp;
  final Value<int> bytesDown;
  final Value<String?> errorSummary;
  const SyncRunsCompanion({
    this.id = const Value.absent(),
    this.pairId = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.status = const Value.absent(),
    this.isDryRun = const Value.absent(),
    this.uploaded = const Value.absent(),
    this.downloaded = const Value.absent(),
    this.deleted = const Value.absent(),
    this.skipped = const Value.absent(),
    this.conflicts = const Value.absent(),
    this.errors = const Value.absent(),
    this.bytesUp = const Value.absent(),
    this.bytesDown = const Value.absent(),
    this.errorSummary = const Value.absent(),
  });
  SyncRunsCompanion.insert({
    this.id = const Value.absent(),
    required String pairId,
    required DateTime startedAt,
    this.finishedAt = const Value.absent(),
    required String status,
    this.isDryRun = const Value.absent(),
    this.uploaded = const Value.absent(),
    this.downloaded = const Value.absent(),
    this.deleted = const Value.absent(),
    this.skipped = const Value.absent(),
    this.conflicts = const Value.absent(),
    this.errors = const Value.absent(),
    this.bytesUp = const Value.absent(),
    this.bytesDown = const Value.absent(),
    this.errorSummary = const Value.absent(),
  }) : pairId = Value(pairId),
       startedAt = Value(startedAt),
       status = Value(status);
  static Insertable<SyncRun> custom({
    Expression<int>? id,
    Expression<String>? pairId,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? finishedAt,
    Expression<String>? status,
    Expression<bool>? isDryRun,
    Expression<int>? uploaded,
    Expression<int>? downloaded,
    Expression<int>? deleted,
    Expression<int>? skipped,
    Expression<int>? conflicts,
    Expression<int>? errors,
    Expression<int>? bytesUp,
    Expression<int>? bytesDown,
    Expression<String>? errorSummary,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pairId != null) 'pair_id': pairId,
      if (startedAt != null) 'started_at': startedAt,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (status != null) 'status': status,
      if (isDryRun != null) 'is_dry_run': isDryRun,
      if (uploaded != null) 'uploaded': uploaded,
      if (downloaded != null) 'downloaded': downloaded,
      if (deleted != null) 'deleted': deleted,
      if (skipped != null) 'skipped': skipped,
      if (conflicts != null) 'conflicts': conflicts,
      if (errors != null) 'errors': errors,
      if (bytesUp != null) 'bytes_up': bytesUp,
      if (bytesDown != null) 'bytes_down': bytesDown,
      if (errorSummary != null) 'error_summary': errorSummary,
    });
  }

  SyncRunsCompanion copyWith({
    Value<int>? id,
    Value<String>? pairId,
    Value<DateTime>? startedAt,
    Value<DateTime?>? finishedAt,
    Value<String>? status,
    Value<bool>? isDryRun,
    Value<int>? uploaded,
    Value<int>? downloaded,
    Value<int>? deleted,
    Value<int>? skipped,
    Value<int>? conflicts,
    Value<int>? errors,
    Value<int>? bytesUp,
    Value<int>? bytesDown,
    Value<String?>? errorSummary,
  }) {
    return SyncRunsCompanion(
      id: id ?? this.id,
      pairId: pairId ?? this.pairId,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      status: status ?? this.status,
      isDryRun: isDryRun ?? this.isDryRun,
      uploaded: uploaded ?? this.uploaded,
      downloaded: downloaded ?? this.downloaded,
      deleted: deleted ?? this.deleted,
      skipped: skipped ?? this.skipped,
      conflicts: conflicts ?? this.conflicts,
      errors: errors ?? this.errors,
      bytesUp: bytesUp ?? this.bytesUp,
      bytesDown: bytesDown ?? this.bytesDown,
      errorSummary: errorSummary ?? this.errorSummary,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (pairId.present) {
      map['pair_id'] = Variable<String>(pairId.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<DateTime>(finishedAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (isDryRun.present) {
      map['is_dry_run'] = Variable<bool>(isDryRun.value);
    }
    if (uploaded.present) {
      map['uploaded'] = Variable<int>(uploaded.value);
    }
    if (downloaded.present) {
      map['downloaded'] = Variable<int>(downloaded.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<int>(deleted.value);
    }
    if (skipped.present) {
      map['skipped'] = Variable<int>(skipped.value);
    }
    if (conflicts.present) {
      map['conflicts'] = Variable<int>(conflicts.value);
    }
    if (errors.present) {
      map['errors'] = Variable<int>(errors.value);
    }
    if (bytesUp.present) {
      map['bytes_up'] = Variable<int>(bytesUp.value);
    }
    if (bytesDown.present) {
      map['bytes_down'] = Variable<int>(bytesDown.value);
    }
    if (errorSummary.present) {
      map['error_summary'] = Variable<String>(errorSummary.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncRunsCompanion(')
          ..write('id: $id, ')
          ..write('pairId: $pairId, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('status: $status, ')
          ..write('isDryRun: $isDryRun, ')
          ..write('uploaded: $uploaded, ')
          ..write('downloaded: $downloaded, ')
          ..write('deleted: $deleted, ')
          ..write('skipped: $skipped, ')
          ..write('conflicts: $conflicts, ')
          ..write('errors: $errors, ')
          ..write('bytesUp: $bytesUp, ')
          ..write('bytesDown: $bytesDown, ')
          ..write('errorSummary: $errorSummary')
          ..write(')'))
        .toString();
  }
}

class $SyncLogsTable extends SyncLogs with TableInfo<$SyncLogsTable, SyncLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _runIdMeta = const VerificationMeta('runId');
  @override
  late final GeneratedColumn<int> runId = GeneratedColumn<int>(
    'run_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sync_runs (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<String> level = GeneratedColumn<String>(
    'level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _actionMeta = const VerificationMeta('action');
  @override
  late final GeneratedColumn<String> action = GeneratedColumn<String>(
    'action',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _messageMeta = const VerificationMeta(
    'message',
  );
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
    'message',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    runId,
    level,
    path,
    action,
    message,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('run_id')) {
      context.handle(
        _runIdMeta,
        runId.isAcceptableOrUnknown(data['run_id']!, _runIdMeta),
      );
    } else if (isInserting) {
      context.missing(_runIdMeta);
    }
    if (data.containsKey('level')) {
      context.handle(
        _levelMeta,
        level.isAcceptableOrUnknown(data['level']!, _levelMeta),
      );
    } else if (isInserting) {
      context.missing(_levelMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    }
    if (data.containsKey('action')) {
      context.handle(
        _actionMeta,
        action.isAcceptableOrUnknown(data['action']!, _actionMeta),
      );
    }
    if (data.containsKey('message')) {
      context.handle(
        _messageMeta,
        message.isAcceptableOrUnknown(data['message']!, _messageMeta),
      );
    } else if (isInserting) {
      context.missing(_messageMeta);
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
  SyncLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      runId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}run_id'],
      )!,
      level: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}level'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      ),
      action: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action'],
      ),
      message: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SyncLogsTable createAlias(String alias) {
    return $SyncLogsTable(attachedDatabase, alias);
  }
}

class SyncLog extends DataClass implements Insertable<SyncLog> {
  final int id;
  final int runId;
  final String level;
  final String? path;
  final String? action;
  final String message;
  final DateTime createdAt;
  const SyncLog({
    required this.id,
    required this.runId,
    required this.level,
    this.path,
    this.action,
    required this.message,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['run_id'] = Variable<int>(runId);
    map['level'] = Variable<String>(level);
    if (!nullToAbsent || path != null) {
      map['path'] = Variable<String>(path);
    }
    if (!nullToAbsent || action != null) {
      map['action'] = Variable<String>(action);
    }
    map['message'] = Variable<String>(message);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SyncLogsCompanion toCompanion(bool nullToAbsent) {
    return SyncLogsCompanion(
      id: Value(id),
      runId: Value(runId),
      level: Value(level),
      path: path == null && nullToAbsent ? const Value.absent() : Value(path),
      action: action == null && nullToAbsent
          ? const Value.absent()
          : Value(action),
      message: Value(message),
      createdAt: Value(createdAt),
    );
  }

  factory SyncLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncLog(
      id: serializer.fromJson<int>(json['id']),
      runId: serializer.fromJson<int>(json['runId']),
      level: serializer.fromJson<String>(json['level']),
      path: serializer.fromJson<String?>(json['path']),
      action: serializer.fromJson<String?>(json['action']),
      message: serializer.fromJson<String>(json['message']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'runId': serializer.toJson<int>(runId),
      'level': serializer.toJson<String>(level),
      'path': serializer.toJson<String?>(path),
      'action': serializer.toJson<String?>(action),
      'message': serializer.toJson<String>(message),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SyncLog copyWith({
    int? id,
    int? runId,
    String? level,
    Value<String?> path = const Value.absent(),
    Value<String?> action = const Value.absent(),
    String? message,
    DateTime? createdAt,
  }) => SyncLog(
    id: id ?? this.id,
    runId: runId ?? this.runId,
    level: level ?? this.level,
    path: path.present ? path.value : this.path,
    action: action.present ? action.value : this.action,
    message: message ?? this.message,
    createdAt: createdAt ?? this.createdAt,
  );
  SyncLog copyWithCompanion(SyncLogsCompanion data) {
    return SyncLog(
      id: data.id.present ? data.id.value : this.id,
      runId: data.runId.present ? data.runId.value : this.runId,
      level: data.level.present ? data.level.value : this.level,
      path: data.path.present ? data.path.value : this.path,
      action: data.action.present ? data.action.value : this.action,
      message: data.message.present ? data.message.value : this.message,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncLog(')
          ..write('id: $id, ')
          ..write('runId: $runId, ')
          ..write('level: $level, ')
          ..write('path: $path, ')
          ..write('action: $action, ')
          ..write('message: $message, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, runId, level, path, action, message, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncLog &&
          other.id == this.id &&
          other.runId == this.runId &&
          other.level == this.level &&
          other.path == this.path &&
          other.action == this.action &&
          other.message == this.message &&
          other.createdAt == this.createdAt);
}

class SyncLogsCompanion extends UpdateCompanion<SyncLog> {
  final Value<int> id;
  final Value<int> runId;
  final Value<String> level;
  final Value<String?> path;
  final Value<String?> action;
  final Value<String> message;
  final Value<DateTime> createdAt;
  const SyncLogsCompanion({
    this.id = const Value.absent(),
    this.runId = const Value.absent(),
    this.level = const Value.absent(),
    this.path = const Value.absent(),
    this.action = const Value.absent(),
    this.message = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  SyncLogsCompanion.insert({
    this.id = const Value.absent(),
    required int runId,
    required String level,
    this.path = const Value.absent(),
    this.action = const Value.absent(),
    required String message,
    required DateTime createdAt,
  }) : runId = Value(runId),
       level = Value(level),
       message = Value(message),
       createdAt = Value(createdAt);
  static Insertable<SyncLog> custom({
    Expression<int>? id,
    Expression<int>? runId,
    Expression<String>? level,
    Expression<String>? path,
    Expression<String>? action,
    Expression<String>? message,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (runId != null) 'run_id': runId,
      if (level != null) 'level': level,
      if (path != null) 'path': path,
      if (action != null) 'action': action,
      if (message != null) 'message': message,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  SyncLogsCompanion copyWith({
    Value<int>? id,
    Value<int>? runId,
    Value<String>? level,
    Value<String?>? path,
    Value<String?>? action,
    Value<String>? message,
    Value<DateTime>? createdAt,
  }) {
    return SyncLogsCompanion(
      id: id ?? this.id,
      runId: runId ?? this.runId,
      level: level ?? this.level,
      path: path ?? this.path,
      action: action ?? this.action,
      message: message ?? this.message,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (runId.present) {
      map['run_id'] = Variable<int>(runId.value);
    }
    if (level.present) {
      map['level'] = Variable<String>(level.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (action.present) {
      map['action'] = Variable<String>(action.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncLogsCompanion(')
          ..write('id: $id, ')
          ..write('runId: $runId, ')
          ..write('level: $level, ')
          ..write('path: $path, ')
          ..write('action: $action, ')
          ..write('message: $message, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AmphionDatabase extends GeneratedDatabase {
  _$AmphionDatabase(QueryExecutor e) : super(e);
  $AmphionDatabaseManager get managers => $AmphionDatabaseManager(this);
  late final $DriveAccountsTable driveAccounts = $DriveAccountsTable(this);
  late final $SyncPairsTable syncPairs = $SyncPairsTable(this);
  late final $SyncEntriesTable syncEntries = $SyncEntriesTable(this);
  late final $SyncConflictsTable syncConflicts = $SyncConflictsTable(this);
  late final $SyncRunsTable syncRuns = $SyncRunsTable(this);
  late final $SyncLogsTable syncLogs = $SyncLogsTable(this);
  late final Index idxSyncEntriesPairDriveFile = Index(
    'idx_sync_entries_pair_drive_file',
    'CREATE INDEX idx_sync_entries_pair_drive_file ON sync_entries (pair_id, drive_file_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    driveAccounts,
    syncPairs,
    syncEntries,
    syncConflicts,
    syncRuns,
    syncLogs,
    idxSyncEntriesPairDriveFile,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'drive_accounts',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sync_pairs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sync_pairs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sync_entries', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sync_pairs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sync_conflicts', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sync_pairs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sync_runs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sync_runs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sync_logs', kind: UpdateKind.delete)],
    ),
  ]);
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$DriveAccountsTableCreateCompanionBuilder =
    DriveAccountsCompanion Function({
      required String id,
      required String email,
      Value<String?> displayName,
      Value<String?> photoUrl,
      Value<bool> needsReauth,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$DriveAccountsTableUpdateCompanionBuilder =
    DriveAccountsCompanion Function({
      Value<String> id,
      Value<String> email,
      Value<String?> displayName,
      Value<String?> photoUrl,
      Value<bool> needsReauth,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$DriveAccountsTableReferences
    extends BaseReferences<_$AmphionDatabase, $DriveAccountsTable, DriveAccount> {
  $$DriveAccountsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$SyncPairsTable, List<SyncPair>>
  _syncPairsRefsTable(_$AmphionDatabase db) => MultiTypedResultKey.fromTable(
    db.syncPairs,
    aliasName: 'drive_accounts__id__sync_pairs__account_id',
  );

  $$SyncPairsTableProcessedTableManager get syncPairsRefs {
    final manager = $$SyncPairsTableTableManager(
      $_db,
      $_db.syncPairs,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_syncPairsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DriveAccountsTableFilterComposer
    extends Composer<_$AmphionDatabase, $DriveAccountsTable> {
  $$DriveAccountsTableFilterComposer({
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

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get photoUrl => $composableBuilder(
    column: $table.photoUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get needsReauth => $composableBuilder(
    column: $table.needsReauth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> syncPairsRefs(
    Expression<bool> Function($$SyncPairsTableFilterComposer f) f,
  ) {
    final $$SyncPairsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.syncPairs,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncPairsTableFilterComposer(
            $db: $db,
            $table: $db.syncPairs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DriveAccountsTableOrderingComposer
    extends Composer<_$AmphionDatabase, $DriveAccountsTable> {
  $$DriveAccountsTableOrderingComposer({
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

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get photoUrl => $composableBuilder(
    column: $table.photoUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get needsReauth => $composableBuilder(
    column: $table.needsReauth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DriveAccountsTableAnnotationComposer
    extends Composer<_$AmphionDatabase, $DriveAccountsTable> {
  $$DriveAccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get photoUrl =>
      $composableBuilder(column: $table.photoUrl, builder: (column) => column);

  GeneratedColumn<bool> get needsReauth => $composableBuilder(
    column: $table.needsReauth,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> syncPairsRefs<T extends Object>(
    Expression<T> Function($$SyncPairsTableAnnotationComposer a) f,
  ) {
    final $$SyncPairsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.syncPairs,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncPairsTableAnnotationComposer(
            $db: $db,
            $table: $db.syncPairs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DriveAccountsTableTableManager
    extends
        RootTableManager<
          _$AmphionDatabase,
          $DriveAccountsTable,
          DriveAccount,
          $$DriveAccountsTableFilterComposer,
          $$DriveAccountsTableOrderingComposer,
          $$DriveAccountsTableAnnotationComposer,
          $$DriveAccountsTableCreateCompanionBuilder,
          $$DriveAccountsTableUpdateCompanionBuilder,
          (DriveAccount, $$DriveAccountsTableReferences),
          DriveAccount,
          PrefetchHooks Function({bool syncPairsRefs})
        > {
  $$DriveAccountsTableTableManager(
    _$AmphionDatabase db,
    $DriveAccountsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DriveAccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DriveAccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DriveAccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> email = const Value.absent(),
                Value<String?> displayName = const Value.absent(),
                Value<String?> photoUrl = const Value.absent(),
                Value<bool> needsReauth = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DriveAccountsCompanion(
                id: id,
                email: email,
                displayName: displayName,
                photoUrl: photoUrl,
                needsReauth: needsReauth,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String email,
                Value<String?> displayName = const Value.absent(),
                Value<String?> photoUrl = const Value.absent(),
                Value<bool> needsReauth = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => DriveAccountsCompanion.insert(
                id: id,
                email: email,
                displayName: displayName,
                photoUrl: photoUrl,
                needsReauth: needsReauth,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DriveAccountsTable, DriveAccount>(table),
                  $$DriveAccountsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({syncPairsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (syncPairsRefs) db.syncPairs],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (syncPairsRefs)
                    await $_getPrefetchedDataByColumns<
                      DriveAccount,
                      $DriveAccountsTable,
                      SyncPair,
                      $SyncPairsTable
                    >(
                      currentTable: table,
                      referencedTable: $$DriveAccountsTableReferences
                          ._syncPairsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$DriveAccountsTableReferences(
                            db,
                            table,
                            p0,
                          ).syncPairsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'account_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$DriveAccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$AmphionDatabase,
      $DriveAccountsTable,
      DriveAccount,
      $$DriveAccountsTableFilterComposer,
      $$DriveAccountsTableOrderingComposer,
      $$DriveAccountsTableAnnotationComposer,
      $$DriveAccountsTableCreateCompanionBuilder,
      $$DriveAccountsTableUpdateCompanionBuilder,
      (DriveAccount, $$DriveAccountsTableReferences),
      DriveAccount,
      PrefetchHooks Function({bool syncPairsRefs})
    >;
typedef $$SyncPairsTableCreateCompanionBuilder = SyncPairsCompanion Function({
  required String id,
  required String accountId,
  required String name,
  required String localPath,
  required String driveFolderId,
  required String driveFolderName,
  required String mode,
  required String conflictStrategy,
  required String filterJson,
  required String constraintsJson,
  Value<bool> enabled,
  Value<String?> startPageToken,
  Value<DateTime?> lastSyncAt,
  Value<String?> lastStatus,
  Value<String?> lastError,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$SyncPairsTableUpdateCompanionBuilder = SyncPairsCompanion Function({
  Value<String> id,
  Value<String> accountId,
  Value<String> name,
  Value<String> localPath,
  Value<String> driveFolderId,
  Value<String> driveFolderName,
  Value<String> mode,
  Value<String> conflictStrategy,
  Value<String> filterJson,
  Value<String> constraintsJson,
  Value<bool> enabled,
  Value<String?> startPageToken,
  Value<DateTime?> lastSyncAt,
  Value<String?> lastStatus,
  Value<String?> lastError,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$SyncPairsTableReferences
    extends BaseReferences<_$AmphionDatabase, $SyncPairsTable, SyncPair> {
  $$SyncPairsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DriveAccountsTable _accountIdTable(_$AmphionDatabase db) => db
      .driveAccounts
      .createAlias('sync_pairs__account_id__drive_accounts__id');

  $$DriveAccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$DriveAccountsTableTableManager(
      $_db,
      $_db.driveAccounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SyncEntriesTable, List<SyncEntry>>
  _syncEntriesRefsTable(_$AmphionDatabase db) => MultiTypedResultKey.fromTable(
    db.syncEntries,
    aliasName: 'sync_pairs__id__sync_entries__pair_id',
  );

  $$SyncEntriesTableProcessedTableManager get syncEntriesRefs {
    final manager = $$SyncEntriesTableTableManager(
      $_db,
      $_db.syncEntries,
    ).filter((f) => f.pairId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_syncEntriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SyncConflictsTable, List<SyncConflict>>
  _syncConflictsRefsTable(_$AmphionDatabase db) => MultiTypedResultKey.fromTable(
    db.syncConflicts,
    aliasName: 'sync_pairs__id__sync_conflicts__pair_id',
  );

  $$SyncConflictsTableProcessedTableManager get syncConflictsRefs {
    final manager = $$SyncConflictsTableTableManager(
      $_db,
      $_db.syncConflicts,
    ).filter((f) => f.pairId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_syncConflictsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SyncRunsTable, List<SyncRun>> _syncRunsRefsTable(
    _$AmphionDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.syncRuns,
    aliasName: 'sync_pairs__id__sync_runs__pair_id',
  );

  $$SyncRunsTableProcessedTableManager get syncRunsRefs {
    final manager = $$SyncRunsTableTableManager(
      $_db,
      $_db.syncRuns,
    ).filter((f) => f.pairId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_syncRunsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SyncPairsTableFilterComposer
    extends Composer<_$AmphionDatabase, $SyncPairsTable> {
  $$SyncPairsTableFilterComposer({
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

  ColumnFilters<String> get localPath => $composableBuilder(
    column: $table.localPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get driveFolderId => $composableBuilder(
    column: $table.driveFolderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get driveFolderName => $composableBuilder(
    column: $table.driveFolderName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get conflictStrategy => $composableBuilder(
    column: $table.conflictStrategy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filterJson => $composableBuilder(
    column: $table.filterJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get constraintsJson => $composableBuilder(
    column: $table.constraintsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get startPageToken => $composableBuilder(
    column: $table.startPageToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSyncAt => $composableBuilder(
    column: $table.lastSyncAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastStatus => $composableBuilder(
    column: $table.lastStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$DriveAccountsTableFilterComposer get accountId {
    final $$DriveAccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.driveAccounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DriveAccountsTableFilterComposer(
            $db: $db,
            $table: $db.driveAccounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> syncEntriesRefs(
    Expression<bool> Function($$SyncEntriesTableFilterComposer f) f,
  ) {
    final $$SyncEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.syncEntries,
      getReferencedColumn: (t) => t.pairId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncEntriesTableFilterComposer(
            $db: $db,
            $table: $db.syncEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> syncConflictsRefs(
    Expression<bool> Function($$SyncConflictsTableFilterComposer f) f,
  ) {
    final $$SyncConflictsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.syncConflicts,
      getReferencedColumn: (t) => t.pairId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncConflictsTableFilterComposer(
            $db: $db,
            $table: $db.syncConflicts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> syncRunsRefs(
    Expression<bool> Function($$SyncRunsTableFilterComposer f) f,
  ) {
    final $$SyncRunsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.syncRuns,
      getReferencedColumn: (t) => t.pairId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncRunsTableFilterComposer(
            $db: $db,
            $table: $db.syncRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SyncPairsTableOrderingComposer
    extends Composer<_$AmphionDatabase, $SyncPairsTable> {
  $$SyncPairsTableOrderingComposer({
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

  ColumnOrderings<String> get localPath => $composableBuilder(
    column: $table.localPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get driveFolderId => $composableBuilder(
    column: $table.driveFolderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get driveFolderName => $composableBuilder(
    column: $table.driveFolderName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get conflictStrategy => $composableBuilder(
    column: $table.conflictStrategy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filterJson => $composableBuilder(
    column: $table.filterJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get constraintsJson => $composableBuilder(
    column: $table.constraintsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get startPageToken => $composableBuilder(
    column: $table.startPageToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSyncAt => $composableBuilder(
    column: $table.lastSyncAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastStatus => $composableBuilder(
    column: $table.lastStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$DriveAccountsTableOrderingComposer get accountId {
    final $$DriveAccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.driveAccounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DriveAccountsTableOrderingComposer(
            $db: $db,
            $table: $db.driveAccounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SyncPairsTableAnnotationComposer
    extends Composer<_$AmphionDatabase, $SyncPairsTable> {
  $$SyncPairsTableAnnotationComposer({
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

  GeneratedColumn<String> get localPath =>
      $composableBuilder(column: $table.localPath, builder: (column) => column);

  GeneratedColumn<String> get driveFolderId => $composableBuilder(
    column: $table.driveFolderId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get driveFolderName => $composableBuilder(
    column: $table.driveFolderName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<String> get conflictStrategy => $composableBuilder(
    column: $table.conflictStrategy,
    builder: (column) => column,
  );

  GeneratedColumn<String> get filterJson => $composableBuilder(
    column: $table.filterJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get constraintsJson => $composableBuilder(
    column: $table.constraintsJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<String> get startPageToken => $composableBuilder(
    column: $table.startPageToken,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastSyncAt => $composableBuilder(
    column: $table.lastSyncAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastStatus => $composableBuilder(
    column: $table.lastStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$DriveAccountsTableAnnotationComposer get accountId {
    final $$DriveAccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.driveAccounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DriveAccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.driveAccounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> syncEntriesRefs<T extends Object>(
    Expression<T> Function($$SyncEntriesTableAnnotationComposer a) f,
  ) {
    final $$SyncEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.syncEntries,
      getReferencedColumn: (t) => t.pairId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.syncEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> syncConflictsRefs<T extends Object>(
    Expression<T> Function($$SyncConflictsTableAnnotationComposer a) f,
  ) {
    final $$SyncConflictsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.syncConflicts,
      getReferencedColumn: (t) => t.pairId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncConflictsTableAnnotationComposer(
            $db: $db,
            $table: $db.syncConflicts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> syncRunsRefs<T extends Object>(
    Expression<T> Function($$SyncRunsTableAnnotationComposer a) f,
  ) {
    final $$SyncRunsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.syncRuns,
      getReferencedColumn: (t) => t.pairId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncRunsTableAnnotationComposer(
            $db: $db,
            $table: $db.syncRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SyncPairsTableTableManager
    extends
        RootTableManager<
          _$AmphionDatabase,
          $SyncPairsTable,
          SyncPair,
          $$SyncPairsTableFilterComposer,
          $$SyncPairsTableOrderingComposer,
          $$SyncPairsTableAnnotationComposer,
          $$SyncPairsTableCreateCompanionBuilder,
          $$SyncPairsTableUpdateCompanionBuilder,
          (SyncPair, $$SyncPairsTableReferences),
          SyncPair,
          PrefetchHooks Function({
            bool accountId,
            bool syncEntriesRefs,
            bool syncConflictsRefs,
            bool syncRunsRefs,
          })
        > {
  $$SyncPairsTableTableManager(_$AmphionDatabase db, $SyncPairsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncPairsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncPairsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncPairsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> localPath = const Value.absent(),
                Value<String> driveFolderId = const Value.absent(),
                Value<String> driveFolderName = const Value.absent(),
                Value<String> mode = const Value.absent(),
                Value<String> conflictStrategy = const Value.absent(),
                Value<String> filterJson = const Value.absent(),
                Value<String> constraintsJson = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<String?> startPageToken = const Value.absent(),
                Value<DateTime?> lastSyncAt = const Value.absent(),
                Value<String?> lastStatus = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncPairsCompanion(
                id: id,
                accountId: accountId,
                name: name,
                localPath: localPath,
                driveFolderId: driveFolderId,
                driveFolderName: driveFolderName,
                mode: mode,
                conflictStrategy: conflictStrategy,
                filterJson: filterJson,
                constraintsJson: constraintsJson,
                enabled: enabled,
                startPageToken: startPageToken,
                lastSyncAt: lastSyncAt,
                lastStatus: lastStatus,
                lastError: lastError,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String accountId,
                required String name,
                required String localPath,
                required String driveFolderId,
                required String driveFolderName,
                required String mode,
                required String conflictStrategy,
                required String filterJson,
                required String constraintsJson,
                Value<bool> enabled = const Value.absent(),
                Value<String?> startPageToken = const Value.absent(),
                Value<DateTime?> lastSyncAt = const Value.absent(),
                Value<String?> lastStatus = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SyncPairsCompanion.insert(
                id: id,
                accountId: accountId,
                name: name,
                localPath: localPath,
                driveFolderId: driveFolderId,
                driveFolderName: driveFolderName,
                mode: mode,
                conflictStrategy: conflictStrategy,
                filterJson: filterJson,
                constraintsJson: constraintsJson,
                enabled: enabled,
                startPageToken: startPageToken,
                lastSyncAt: lastSyncAt,
                lastStatus: lastStatus,
                lastError: lastError,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncPairsTable, SyncPair>(table),
                  $$SyncPairsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                accountId = false,
                syncEntriesRefs = false,
                syncConflictsRefs = false,
                syncRunsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (syncEntriesRefs) db.syncEntries,
                    if (syncConflictsRefs) db.syncConflicts,
                    if (syncRunsRefs) db.syncRuns,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (accountId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.accountId,
                            referencedTable: $$SyncPairsTableReferences
                                ._accountIdTable(db),
                            referencedColumn: $$SyncPairsTableReferences
                                ._accountIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (syncEntriesRefs)
                        await $_getPrefetchedDataByColumns<
                          SyncPair,
                          $SyncPairsTable,
                          SyncEntry,
                          $SyncEntriesTable
                        >(
                          currentTable: table,
                          referencedTable: $$SyncPairsTableReferences
                              ._syncEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SyncPairsTableReferences(
                                db,
                                table,
                                p0,
                              ).syncEntriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'pair_id',
                          typedResults: items,
                        ),
                      if (syncConflictsRefs)
                        await $_getPrefetchedDataByColumns<
                          SyncPair,
                          $SyncPairsTable,
                          SyncConflict,
                          $SyncConflictsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SyncPairsTableReferences
                              ._syncConflictsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SyncPairsTableReferences(
                                db,
                                table,
                                p0,
                              ).syncConflictsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'pair_id',
                          typedResults: items,
                        ),
                      if (syncRunsRefs)
                        await $_getPrefetchedDataByColumns<
                          SyncPair,
                          $SyncPairsTable,
                          SyncRun,
                          $SyncRunsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SyncPairsTableReferences
                              ._syncRunsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SyncPairsTableReferences(
                                db,
                                table,
                                p0,
                              ).syncRunsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'pair_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SyncPairsTableProcessedTableManager =
    ProcessedTableManager<
      _$AmphionDatabase,
      $SyncPairsTable,
      SyncPair,
      $$SyncPairsTableFilterComposer,
      $$SyncPairsTableOrderingComposer,
      $$SyncPairsTableAnnotationComposer,
      $$SyncPairsTableCreateCompanionBuilder,
      $$SyncPairsTableUpdateCompanionBuilder,
      (SyncPair, $$SyncPairsTableReferences),
      SyncPair,
      PrefetchHooks Function({
        bool accountId,
        bool syncEntriesRefs,
        bool syncConflictsRefs,
        bool syncRunsRefs,
      })
    >;
typedef $$SyncEntriesTableCreateCompanionBuilder =
    SyncEntriesCompanion Function({
      Value<int> id,
      required String pairId,
      required String relativePath,
      Value<String?> driveFileId,
      Value<bool> isDir,
      Value<int?> baseLocalSize,
      Value<int?> baseLocalModifiedMs,
      Value<String?> baseLocalMd5,
      Value<String?> baseRemoteId,
      Value<String?> baseRemoteMd5,
      Value<String?> baseRemoteVersion,
      Value<int?> baseRemoteModifiedMs,
      Value<bool> localDeleted,
      Value<bool> remoteDeleted,
      Value<DateTime?> lastSyncedAt,
    });
typedef $$SyncEntriesTableUpdateCompanionBuilder =
    SyncEntriesCompanion Function({
      Value<int> id,
      Value<String> pairId,
      Value<String> relativePath,
      Value<String?> driveFileId,
      Value<bool> isDir,
      Value<int?> baseLocalSize,
      Value<int?> baseLocalModifiedMs,
      Value<String?> baseLocalMd5,
      Value<String?> baseRemoteId,
      Value<String?> baseRemoteMd5,
      Value<String?> baseRemoteVersion,
      Value<int?> baseRemoteModifiedMs,
      Value<bool> localDeleted,
      Value<bool> remoteDeleted,
      Value<DateTime?> lastSyncedAt,
    });

final class $$SyncEntriesTableReferences
    extends BaseReferences<_$AmphionDatabase, $SyncEntriesTable, SyncEntry> {
  $$SyncEntriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SyncPairsTable _pairIdTable(_$AmphionDatabase db) =>
      db.syncPairs.createAlias('sync_entries__pair_id__sync_pairs__id');

  $$SyncPairsTableProcessedTableManager get pairId {
    final $_column = $_itemColumn<String>('pair_id')!;

    final manager = $$SyncPairsTableTableManager(
      $_db,
      $_db.syncPairs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_pairIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SyncEntriesTableFilterComposer
    extends Composer<_$AmphionDatabase, $SyncEntriesTable> {
  $$SyncEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get driveFileId => $composableBuilder(
    column: $table.driveFileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDir => $composableBuilder(
    column: $table.isDir,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get baseLocalSize => $composableBuilder(
    column: $table.baseLocalSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get baseLocalModifiedMs => $composableBuilder(
    column: $table.baseLocalModifiedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseLocalMd5 => $composableBuilder(
    column: $table.baseLocalMd5,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseRemoteId => $composableBuilder(
    column: $table.baseRemoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseRemoteMd5 => $composableBuilder(
    column: $table.baseRemoteMd5,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseRemoteVersion => $composableBuilder(
    column: $table.baseRemoteVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get baseRemoteModifiedMs => $composableBuilder(
    column: $table.baseRemoteModifiedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get localDeleted => $composableBuilder(
    column: $table.localDeleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get remoteDeleted => $composableBuilder(
    column: $table.remoteDeleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SyncPairsTableFilterComposer get pairId {
    final $$SyncPairsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pairId,
      referencedTable: $db.syncPairs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncPairsTableFilterComposer(
            $db: $db,
            $table: $db.syncPairs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SyncEntriesTableOrderingComposer
    extends Composer<_$AmphionDatabase, $SyncEntriesTable> {
  $$SyncEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get driveFileId => $composableBuilder(
    column: $table.driveFileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDir => $composableBuilder(
    column: $table.isDir,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get baseLocalSize => $composableBuilder(
    column: $table.baseLocalSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get baseLocalModifiedMs => $composableBuilder(
    column: $table.baseLocalModifiedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseLocalMd5 => $composableBuilder(
    column: $table.baseLocalMd5,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseRemoteId => $composableBuilder(
    column: $table.baseRemoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseRemoteMd5 => $composableBuilder(
    column: $table.baseRemoteMd5,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseRemoteVersion => $composableBuilder(
    column: $table.baseRemoteVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get baseRemoteModifiedMs => $composableBuilder(
    column: $table.baseRemoteModifiedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get localDeleted => $composableBuilder(
    column: $table.localDeleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get remoteDeleted => $composableBuilder(
    column: $table.remoteDeleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SyncPairsTableOrderingComposer get pairId {
    final $$SyncPairsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pairId,
      referencedTable: $db.syncPairs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncPairsTableOrderingComposer(
            $db: $db,
            $table: $db.syncPairs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SyncEntriesTableAnnotationComposer
    extends Composer<_$AmphionDatabase, $SyncEntriesTable> {
  $$SyncEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get driveFileId => $composableBuilder(
    column: $table.driveFileId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDir =>
      $composableBuilder(column: $table.isDir, builder: (column) => column);

  GeneratedColumn<int> get baseLocalSize => $composableBuilder(
    column: $table.baseLocalSize,
    builder: (column) => column,
  );

  GeneratedColumn<int> get baseLocalModifiedMs => $composableBuilder(
    column: $table.baseLocalModifiedMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get baseLocalMd5 => $composableBuilder(
    column: $table.baseLocalMd5,
    builder: (column) => column,
  );

  GeneratedColumn<String> get baseRemoteId => $composableBuilder(
    column: $table.baseRemoteId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get baseRemoteMd5 => $composableBuilder(
    column: $table.baseRemoteMd5,
    builder: (column) => column,
  );

  GeneratedColumn<String> get baseRemoteVersion => $composableBuilder(
    column: $table.baseRemoteVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get baseRemoteModifiedMs => $composableBuilder(
    column: $table.baseRemoteModifiedMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get localDeleted => $composableBuilder(
    column: $table.localDeleted,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get remoteDeleted => $composableBuilder(
    column: $table.remoteDeleted,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => column,
  );

  $$SyncPairsTableAnnotationComposer get pairId {
    final $$SyncPairsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pairId,
      referencedTable: $db.syncPairs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncPairsTableAnnotationComposer(
            $db: $db,
            $table: $db.syncPairs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SyncEntriesTableTableManager
    extends
        RootTableManager<
          _$AmphionDatabase,
          $SyncEntriesTable,
          SyncEntry,
          $$SyncEntriesTableFilterComposer,
          $$SyncEntriesTableOrderingComposer,
          $$SyncEntriesTableAnnotationComposer,
          $$SyncEntriesTableCreateCompanionBuilder,
          $$SyncEntriesTableUpdateCompanionBuilder,
          (SyncEntry, $$SyncEntriesTableReferences),
          SyncEntry,
          PrefetchHooks Function({bool pairId})
        > {
  $$SyncEntriesTableTableManager(_$AmphionDatabase db, $SyncEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> pairId = const Value.absent(),
                Value<String> relativePath = const Value.absent(),
                Value<String?> driveFileId = const Value.absent(),
                Value<bool> isDir = const Value.absent(),
                Value<int?> baseLocalSize = const Value.absent(),
                Value<int?> baseLocalModifiedMs = const Value.absent(),
                Value<String?> baseLocalMd5 = const Value.absent(),
                Value<String?> baseRemoteId = const Value.absent(),
                Value<String?> baseRemoteMd5 = const Value.absent(),
                Value<String?> baseRemoteVersion = const Value.absent(),
                Value<int?> baseRemoteModifiedMs = const Value.absent(),
                Value<bool> localDeleted = const Value.absent(),
                Value<bool> remoteDeleted = const Value.absent(),
                Value<DateTime?> lastSyncedAt = const Value.absent(),
              }) => SyncEntriesCompanion(
                id: id,
                pairId: pairId,
                relativePath: relativePath,
                driveFileId: driveFileId,
                isDir: isDir,
                baseLocalSize: baseLocalSize,
                baseLocalModifiedMs: baseLocalModifiedMs,
                baseLocalMd5: baseLocalMd5,
                baseRemoteId: baseRemoteId,
                baseRemoteMd5: baseRemoteMd5,
                baseRemoteVersion: baseRemoteVersion,
                baseRemoteModifiedMs: baseRemoteModifiedMs,
                localDeleted: localDeleted,
                remoteDeleted: remoteDeleted,
                lastSyncedAt: lastSyncedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String pairId,
                required String relativePath,
                Value<String?> driveFileId = const Value.absent(),
                Value<bool> isDir = const Value.absent(),
                Value<int?> baseLocalSize = const Value.absent(),
                Value<int?> baseLocalModifiedMs = const Value.absent(),
                Value<String?> baseLocalMd5 = const Value.absent(),
                Value<String?> baseRemoteId = const Value.absent(),
                Value<String?> baseRemoteMd5 = const Value.absent(),
                Value<String?> baseRemoteVersion = const Value.absent(),
                Value<int?> baseRemoteModifiedMs = const Value.absent(),
                Value<bool> localDeleted = const Value.absent(),
                Value<bool> remoteDeleted = const Value.absent(),
                Value<DateTime?> lastSyncedAt = const Value.absent(),
              }) => SyncEntriesCompanion.insert(
                id: id,
                pairId: pairId,
                relativePath: relativePath,
                driveFileId: driveFileId,
                isDir: isDir,
                baseLocalSize: baseLocalSize,
                baseLocalModifiedMs: baseLocalModifiedMs,
                baseLocalMd5: baseLocalMd5,
                baseRemoteId: baseRemoteId,
                baseRemoteMd5: baseRemoteMd5,
                baseRemoteVersion: baseRemoteVersion,
                baseRemoteModifiedMs: baseRemoteModifiedMs,
                localDeleted: localDeleted,
                remoteDeleted: remoteDeleted,
                lastSyncedAt: lastSyncedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncEntriesTable, SyncEntry>(table),
                  $$SyncEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({pairId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (pairId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.pairId,
                        referencedTable: $$SyncEntriesTableReferences
                            ._pairIdTable(db),
                        referencedColumn: $$SyncEntriesTableReferences
                            ._pairIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SyncEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AmphionDatabase,
      $SyncEntriesTable,
      SyncEntry,
      $$SyncEntriesTableFilterComposer,
      $$SyncEntriesTableOrderingComposer,
      $$SyncEntriesTableAnnotationComposer,
      $$SyncEntriesTableCreateCompanionBuilder,
      $$SyncEntriesTableUpdateCompanionBuilder,
      (SyncEntry, $$SyncEntriesTableReferences),
      SyncEntry,
      PrefetchHooks Function({bool pairId})
    >;
typedef $$SyncConflictsTableCreateCompanionBuilder =
    SyncConflictsCompanion Function({
      Value<int> id,
      required String pairId,
      required String relativePath,
      Value<int?> localSize,
      Value<int?> localModifiedMs,
      Value<String?> localMd5,
      Value<String?> remoteFileId,
      Value<int?> remoteSize,
      Value<int?> remoteModifiedMs,
      Value<String?> remoteMd5,
      Value<String> status,
      required DateTime createdAt,
    });
typedef $$SyncConflictsTableUpdateCompanionBuilder =
    SyncConflictsCompanion Function({
      Value<int> id,
      Value<String> pairId,
      Value<String> relativePath,
      Value<int?> localSize,
      Value<int?> localModifiedMs,
      Value<String?> localMd5,
      Value<String?> remoteFileId,
      Value<int?> remoteSize,
      Value<int?> remoteModifiedMs,
      Value<String?> remoteMd5,
      Value<String> status,
      Value<DateTime> createdAt,
    });

final class $$SyncConflictsTableReferences
    extends BaseReferences<_$AmphionDatabase, $SyncConflictsTable, SyncConflict> {
  $$SyncConflictsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SyncPairsTable _pairIdTable(_$AmphionDatabase db) =>
      db.syncPairs.createAlias('sync_conflicts__pair_id__sync_pairs__id');

  $$SyncPairsTableProcessedTableManager get pairId {
    final $_column = $_itemColumn<String>('pair_id')!;

    final manager = $$SyncPairsTableTableManager(
      $_db,
      $_db.syncPairs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_pairIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SyncConflictsTableFilterComposer
    extends Composer<_$AmphionDatabase, $SyncConflictsTable> {
  $$SyncConflictsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localSize => $composableBuilder(
    column: $table.localSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localModifiedMs => $composableBuilder(
    column: $table.localModifiedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localMd5 => $composableBuilder(
    column: $table.localMd5,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteFileId => $composableBuilder(
    column: $table.remoteFileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remoteSize => $composableBuilder(
    column: $table.remoteSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remoteModifiedMs => $composableBuilder(
    column: $table.remoteModifiedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteMd5 => $composableBuilder(
    column: $table.remoteMd5,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SyncPairsTableFilterComposer get pairId {
    final $$SyncPairsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pairId,
      referencedTable: $db.syncPairs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncPairsTableFilterComposer(
            $db: $db,
            $table: $db.syncPairs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SyncConflictsTableOrderingComposer
    extends Composer<_$AmphionDatabase, $SyncConflictsTable> {
  $$SyncConflictsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localSize => $composableBuilder(
    column: $table.localSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localModifiedMs => $composableBuilder(
    column: $table.localModifiedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localMd5 => $composableBuilder(
    column: $table.localMd5,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteFileId => $composableBuilder(
    column: $table.remoteFileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remoteSize => $composableBuilder(
    column: $table.remoteSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remoteModifiedMs => $composableBuilder(
    column: $table.remoteModifiedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteMd5 => $composableBuilder(
    column: $table.remoteMd5,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SyncPairsTableOrderingComposer get pairId {
    final $$SyncPairsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pairId,
      referencedTable: $db.syncPairs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncPairsTableOrderingComposer(
            $db: $db,
            $table: $db.syncPairs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SyncConflictsTableAnnotationComposer
    extends Composer<_$AmphionDatabase, $SyncConflictsTable> {
  $$SyncConflictsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get localSize =>
      $composableBuilder(column: $table.localSize, builder: (column) => column);

  GeneratedColumn<int> get localModifiedMs => $composableBuilder(
    column: $table.localModifiedMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localMd5 =>
      $composableBuilder(column: $table.localMd5, builder: (column) => column);

  GeneratedColumn<String> get remoteFileId => $composableBuilder(
    column: $table.remoteFileId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get remoteSize => $composableBuilder(
    column: $table.remoteSize,
    builder: (column) => column,
  );

  GeneratedColumn<int> get remoteModifiedMs => $composableBuilder(
    column: $table.remoteModifiedMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get remoteMd5 =>
      $composableBuilder(column: $table.remoteMd5, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$SyncPairsTableAnnotationComposer get pairId {
    final $$SyncPairsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pairId,
      referencedTable: $db.syncPairs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncPairsTableAnnotationComposer(
            $db: $db,
            $table: $db.syncPairs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SyncConflictsTableTableManager
    extends
        RootTableManager<
          _$AmphionDatabase,
          $SyncConflictsTable,
          SyncConflict,
          $$SyncConflictsTableFilterComposer,
          $$SyncConflictsTableOrderingComposer,
          $$SyncConflictsTableAnnotationComposer,
          $$SyncConflictsTableCreateCompanionBuilder,
          $$SyncConflictsTableUpdateCompanionBuilder,
          (SyncConflict, $$SyncConflictsTableReferences),
          SyncConflict,
          PrefetchHooks Function({bool pairId})
        > {
  $$SyncConflictsTableTableManager(
    _$AmphionDatabase db,
    $SyncConflictsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncConflictsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncConflictsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncConflictsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> pairId = const Value.absent(),
                Value<String> relativePath = const Value.absent(),
                Value<int?> localSize = const Value.absent(),
                Value<int?> localModifiedMs = const Value.absent(),
                Value<String?> localMd5 = const Value.absent(),
                Value<String?> remoteFileId = const Value.absent(),
                Value<int?> remoteSize = const Value.absent(),
                Value<int?> remoteModifiedMs = const Value.absent(),
                Value<String?> remoteMd5 = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => SyncConflictsCompanion(
                id: id,
                pairId: pairId,
                relativePath: relativePath,
                localSize: localSize,
                localModifiedMs: localModifiedMs,
                localMd5: localMd5,
                remoteFileId: remoteFileId,
                remoteSize: remoteSize,
                remoteModifiedMs: remoteModifiedMs,
                remoteMd5: remoteMd5,
                status: status,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String pairId,
                required String relativePath,
                Value<int?> localSize = const Value.absent(),
                Value<int?> localModifiedMs = const Value.absent(),
                Value<String?> localMd5 = const Value.absent(),
                Value<String?> remoteFileId = const Value.absent(),
                Value<int?> remoteSize = const Value.absent(),
                Value<int?> remoteModifiedMs = const Value.absent(),
                Value<String?> remoteMd5 = const Value.absent(),
                Value<String> status = const Value.absent(),
                required DateTime createdAt,
              }) => SyncConflictsCompanion.insert(
                id: id,
                pairId: pairId,
                relativePath: relativePath,
                localSize: localSize,
                localModifiedMs: localModifiedMs,
                localMd5: localMd5,
                remoteFileId: remoteFileId,
                remoteSize: remoteSize,
                remoteModifiedMs: remoteModifiedMs,
                remoteMd5: remoteMd5,
                status: status,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncConflictsTable, SyncConflict>(table),
                  $$SyncConflictsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({pairId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (pairId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.pairId,
                        referencedTable: $$SyncConflictsTableReferences
                            ._pairIdTable(db),
                        referencedColumn: $$SyncConflictsTableReferences
                            ._pairIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SyncConflictsTableProcessedTableManager =
    ProcessedTableManager<
      _$AmphionDatabase,
      $SyncConflictsTable,
      SyncConflict,
      $$SyncConflictsTableFilterComposer,
      $$SyncConflictsTableOrderingComposer,
      $$SyncConflictsTableAnnotationComposer,
      $$SyncConflictsTableCreateCompanionBuilder,
      $$SyncConflictsTableUpdateCompanionBuilder,
      (SyncConflict, $$SyncConflictsTableReferences),
      SyncConflict,
      PrefetchHooks Function({bool pairId})
    >;
typedef $$SyncRunsTableCreateCompanionBuilder = SyncRunsCompanion Function({
  Value<int> id,
  required String pairId,
  required DateTime startedAt,
  Value<DateTime?> finishedAt,
  required String status,
  Value<bool> isDryRun,
  Value<int> uploaded,
  Value<int> downloaded,
  Value<int> deleted,
  Value<int> skipped,
  Value<int> conflicts,
  Value<int> errors,
  Value<int> bytesUp,
  Value<int> bytesDown,
  Value<String?> errorSummary,
});
typedef $$SyncRunsTableUpdateCompanionBuilder = SyncRunsCompanion Function({
  Value<int> id,
  Value<String> pairId,
  Value<DateTime> startedAt,
  Value<DateTime?> finishedAt,
  Value<String> status,
  Value<bool> isDryRun,
  Value<int> uploaded,
  Value<int> downloaded,
  Value<int> deleted,
  Value<int> skipped,
  Value<int> conflicts,
  Value<int> errors,
  Value<int> bytesUp,
  Value<int> bytesDown,
  Value<String?> errorSummary,
});

final class $$SyncRunsTableReferences
    extends BaseReferences<_$AmphionDatabase, $SyncRunsTable, SyncRun> {
  $$SyncRunsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SyncPairsTable _pairIdTable(_$AmphionDatabase db) =>
      db.syncPairs.createAlias('sync_runs__pair_id__sync_pairs__id');

  $$SyncPairsTableProcessedTableManager get pairId {
    final $_column = $_itemColumn<String>('pair_id')!;

    final manager = $$SyncPairsTableTableManager(
      $_db,
      $_db.syncPairs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_pairIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SyncLogsTable, List<SyncLog>> _syncLogsRefsTable(
    _$AmphionDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.syncLogs,
    aliasName: 'sync_runs__id__sync_logs__run_id',
  );

  $$SyncLogsTableProcessedTableManager get syncLogsRefs {
    final manager = $$SyncLogsTableTableManager(
      $_db,
      $_db.syncLogs,
    ).filter((f) => f.runId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_syncLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SyncRunsTableFilterComposer
    extends Composer<_$AmphionDatabase, $SyncRunsTable> {
  $$SyncRunsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDryRun => $composableBuilder(
    column: $table.isDryRun,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get uploaded => $composableBuilder(
    column: $table.uploaded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get downloaded => $composableBuilder(
    column: $table.downloaded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get skipped => $composableBuilder(
    column: $table.skipped,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get conflicts => $composableBuilder(
    column: $table.conflicts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get errors => $composableBuilder(
    column: $table.errors,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bytesUp => $composableBuilder(
    column: $table.bytesUp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bytesDown => $composableBuilder(
    column: $table.bytesDown,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorSummary => $composableBuilder(
    column: $table.errorSummary,
    builder: (column) => ColumnFilters(column),
  );

  $$SyncPairsTableFilterComposer get pairId {
    final $$SyncPairsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pairId,
      referencedTable: $db.syncPairs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncPairsTableFilterComposer(
            $db: $db,
            $table: $db.syncPairs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> syncLogsRefs(
    Expression<bool> Function($$SyncLogsTableFilterComposer f) f,
  ) {
    final $$SyncLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.syncLogs,
      getReferencedColumn: (t) => t.runId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncLogsTableFilterComposer(
            $db: $db,
            $table: $db.syncLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SyncRunsTableOrderingComposer
    extends Composer<_$AmphionDatabase, $SyncRunsTable> {
  $$SyncRunsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDryRun => $composableBuilder(
    column: $table.isDryRun,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get uploaded => $composableBuilder(
    column: $table.uploaded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get downloaded => $composableBuilder(
    column: $table.downloaded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get skipped => $composableBuilder(
    column: $table.skipped,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get conflicts => $composableBuilder(
    column: $table.conflicts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get errors => $composableBuilder(
    column: $table.errors,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bytesUp => $composableBuilder(
    column: $table.bytesUp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bytesDown => $composableBuilder(
    column: $table.bytesDown,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorSummary => $composableBuilder(
    column: $table.errorSummary,
    builder: (column) => ColumnOrderings(column),
  );

  $$SyncPairsTableOrderingComposer get pairId {
    final $$SyncPairsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pairId,
      referencedTable: $db.syncPairs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncPairsTableOrderingComposer(
            $db: $db,
            $table: $db.syncPairs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SyncRunsTableAnnotationComposer
    extends Composer<_$AmphionDatabase, $SyncRunsTable> {
  $$SyncRunsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<bool> get isDryRun =>
      $composableBuilder(column: $table.isDryRun, builder: (column) => column);

  GeneratedColumn<int> get uploaded =>
      $composableBuilder(column: $table.uploaded, builder: (column) => column);

  GeneratedColumn<int> get downloaded => $composableBuilder(
    column: $table.downloaded,
    builder: (column) => column,
  );

  GeneratedColumn<int> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<int> get skipped =>
      $composableBuilder(column: $table.skipped, builder: (column) => column);

  GeneratedColumn<int> get conflicts =>
      $composableBuilder(column: $table.conflicts, builder: (column) => column);

  GeneratedColumn<int> get errors =>
      $composableBuilder(column: $table.errors, builder: (column) => column);

  GeneratedColumn<int> get bytesUp =>
      $composableBuilder(column: $table.bytesUp, builder: (column) => column);

  GeneratedColumn<int> get bytesDown =>
      $composableBuilder(column: $table.bytesDown, builder: (column) => column);

  GeneratedColumn<String> get errorSummary => $composableBuilder(
    column: $table.errorSummary,
    builder: (column) => column,
  );

  $$SyncPairsTableAnnotationComposer get pairId {
    final $$SyncPairsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pairId,
      referencedTable: $db.syncPairs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncPairsTableAnnotationComposer(
            $db: $db,
            $table: $db.syncPairs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> syncLogsRefs<T extends Object>(
    Expression<T> Function($$SyncLogsTableAnnotationComposer a) f,
  ) {
    final $$SyncLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.syncLogs,
      getReferencedColumn: (t) => t.runId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.syncLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SyncRunsTableTableManager
    extends
        RootTableManager<
          _$AmphionDatabase,
          $SyncRunsTable,
          SyncRun,
          $$SyncRunsTableFilterComposer,
          $$SyncRunsTableOrderingComposer,
          $$SyncRunsTableAnnotationComposer,
          $$SyncRunsTableCreateCompanionBuilder,
          $$SyncRunsTableUpdateCompanionBuilder,
          (SyncRun, $$SyncRunsTableReferences),
          SyncRun,
          PrefetchHooks Function({bool pairId, bool syncLogsRefs})
        > {
  $$SyncRunsTableTableManager(_$AmphionDatabase db, $SyncRunsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncRunsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncRunsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncRunsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> pairId = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> finishedAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool> isDryRun = const Value.absent(),
                Value<int> uploaded = const Value.absent(),
                Value<int> downloaded = const Value.absent(),
                Value<int> deleted = const Value.absent(),
                Value<int> skipped = const Value.absent(),
                Value<int> conflicts = const Value.absent(),
                Value<int> errors = const Value.absent(),
                Value<int> bytesUp = const Value.absent(),
                Value<int> bytesDown = const Value.absent(),
                Value<String?> errorSummary = const Value.absent(),
              }) => SyncRunsCompanion(
                id: id,
                pairId: pairId,
                startedAt: startedAt,
                finishedAt: finishedAt,
                status: status,
                isDryRun: isDryRun,
                uploaded: uploaded,
                downloaded: downloaded,
                deleted: deleted,
                skipped: skipped,
                conflicts: conflicts,
                errors: errors,
                bytesUp: bytesUp,
                bytesDown: bytesDown,
                errorSummary: errorSummary,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String pairId,
                required DateTime startedAt,
                Value<DateTime?> finishedAt = const Value.absent(),
                required String status,
                Value<bool> isDryRun = const Value.absent(),
                Value<int> uploaded = const Value.absent(),
                Value<int> downloaded = const Value.absent(),
                Value<int> deleted = const Value.absent(),
                Value<int> skipped = const Value.absent(),
                Value<int> conflicts = const Value.absent(),
                Value<int> errors = const Value.absent(),
                Value<int> bytesUp = const Value.absent(),
                Value<int> bytesDown = const Value.absent(),
                Value<String?> errorSummary = const Value.absent(),
              }) => SyncRunsCompanion.insert(
                id: id,
                pairId: pairId,
                startedAt: startedAt,
                finishedAt: finishedAt,
                status: status,
                isDryRun: isDryRun,
                uploaded: uploaded,
                downloaded: downloaded,
                deleted: deleted,
                skipped: skipped,
                conflicts: conflicts,
                errors: errors,
                bytesUp: bytesUp,
                bytesDown: bytesDown,
                errorSummary: errorSummary,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncRunsTable, SyncRun>(table),
                  $$SyncRunsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({pairId = false, syncLogsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (syncLogsRefs) db.syncLogs],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (pairId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.pairId,
                        referencedTable: $$SyncRunsTableReferences._pairIdTable(
                          db,
                        ),
                        referencedColumn: $$SyncRunsTableReferences
                            ._pairIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (syncLogsRefs)
                    await $_getPrefetchedDataByColumns<
                      SyncRun,
                      $SyncRunsTable,
                      SyncLog,
                      $SyncLogsTable
                    >(
                      currentTable: table,
                      referencedTable: $$SyncRunsTableReferences
                          ._syncLogsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$SyncRunsTableReferences(db, table, p0).syncLogsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'run_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$SyncRunsTableProcessedTableManager =
    ProcessedTableManager<
      _$AmphionDatabase,
      $SyncRunsTable,
      SyncRun,
      $$SyncRunsTableFilterComposer,
      $$SyncRunsTableOrderingComposer,
      $$SyncRunsTableAnnotationComposer,
      $$SyncRunsTableCreateCompanionBuilder,
      $$SyncRunsTableUpdateCompanionBuilder,
      (SyncRun, $$SyncRunsTableReferences),
      SyncRun,
      PrefetchHooks Function({bool pairId, bool syncLogsRefs})
    >;
typedef $$SyncLogsTableCreateCompanionBuilder = SyncLogsCompanion Function({
  Value<int> id,
  required int runId,
  required String level,
  Value<String?> path,
  Value<String?> action,
  required String message,
  required DateTime createdAt,
});
typedef $$SyncLogsTableUpdateCompanionBuilder = SyncLogsCompanion Function({
  Value<int> id,
  Value<int> runId,
  Value<String> level,
  Value<String?> path,
  Value<String?> action,
  Value<String> message,
  Value<DateTime> createdAt,
});

final class $$SyncLogsTableReferences
    extends BaseReferences<_$AmphionDatabase, $SyncLogsTable, SyncLog> {
  $$SyncLogsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SyncRunsTable _runIdTable(_$AmphionDatabase db) =>
      db.syncRuns.createAlias('sync_logs__run_id__sync_runs__id');

  $$SyncRunsTableProcessedTableManager get runId {
    final $_column = $_itemColumn<int>('run_id')!;

    final manager = $$SyncRunsTableTableManager(
      $_db,
      $_db.syncRuns,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_runIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SyncLogsTableFilterComposer
    extends Composer<_$AmphionDatabase, $SyncLogsTable> {
  $$SyncLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SyncRunsTableFilterComposer get runId {
    final $$SyncRunsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.syncRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncRunsTableFilterComposer(
            $db: $db,
            $table: $db.syncRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SyncLogsTableOrderingComposer
    extends Composer<_$AmphionDatabase, $SyncLogsTable> {
  $$SyncLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SyncRunsTableOrderingComposer get runId {
    final $$SyncRunsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.syncRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncRunsTableOrderingComposer(
            $db: $db,
            $table: $db.syncRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SyncLogsTableAnnotationComposer
    extends Composer<_$AmphionDatabase, $SyncLogsTable> {
  $$SyncLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$SyncRunsTableAnnotationComposer get runId {
    final $$SyncRunsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.syncRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SyncRunsTableAnnotationComposer(
            $db: $db,
            $table: $db.syncRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SyncLogsTableTableManager
    extends
        RootTableManager<
          _$AmphionDatabase,
          $SyncLogsTable,
          SyncLog,
          $$SyncLogsTableFilterComposer,
          $$SyncLogsTableOrderingComposer,
          $$SyncLogsTableAnnotationComposer,
          $$SyncLogsTableCreateCompanionBuilder,
          $$SyncLogsTableUpdateCompanionBuilder,
          (SyncLog, $$SyncLogsTableReferences),
          SyncLog,
          PrefetchHooks Function({bool runId})
        > {
  $$SyncLogsTableTableManager(_$AmphionDatabase db, $SyncLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> runId = const Value.absent(),
                Value<String> level = const Value.absent(),
                Value<String?> path = const Value.absent(),
                Value<String?> action = const Value.absent(),
                Value<String> message = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => SyncLogsCompanion(
                id: id,
                runId: runId,
                level: level,
                path: path,
                action: action,
                message: message,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int runId,
                required String level,
                Value<String?> path = const Value.absent(),
                Value<String?> action = const Value.absent(),
                required String message,
                required DateTime createdAt,
              }) => SyncLogsCompanion.insert(
                id: id,
                runId: runId,
                level: level,
                path: path,
                action: action,
                message: message,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncLogsTable, SyncLog>(table),
                  $$SyncLogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({runId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (runId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.runId,
                        referencedTable: $$SyncLogsTableReferences._runIdTable(
                          db,
                        ),
                        referencedColumn: $$SyncLogsTableReferences
                            ._runIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SyncLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AmphionDatabase,
      $SyncLogsTable,
      SyncLog,
      $$SyncLogsTableFilterComposer,
      $$SyncLogsTableOrderingComposer,
      $$SyncLogsTableAnnotationComposer,
      $$SyncLogsTableCreateCompanionBuilder,
      $$SyncLogsTableUpdateCompanionBuilder,
      (SyncLog, $$SyncLogsTableReferences),
      SyncLog,
      PrefetchHooks Function({bool runId})
    >;

class $AmphionDatabaseManager {
  final _$AmphionDatabase _db;
  $AmphionDatabaseManager(this._db);
  $$DriveAccountsTableTableManager get driveAccounts =>
      $$DriveAccountsTableTableManager(_db, _db.driveAccounts);
  $$SyncPairsTableTableManager get syncPairs =>
      $$SyncPairsTableTableManager(_db, _db.syncPairs);
  $$SyncEntriesTableTableManager get syncEntries =>
      $$SyncEntriesTableTableManager(_db, _db.syncEntries);
  $$SyncConflictsTableTableManager get syncConflicts =>
      $$SyncConflictsTableTableManager(_db, _db.syncConflicts);
  $$SyncRunsTableTableManager get syncRuns =>
      $$SyncRunsTableTableManager(_db, _db.syncRuns);
  $$SyncLogsTableTableManager get syncLogs =>
      $$SyncLogsTableTableManager(_db, _db.syncLogs);
}
