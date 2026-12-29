// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $LibraryTable extends Library with TableInfo<$LibraryTable, LibraryEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LibraryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta('sourceId');
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mangaKeyMeta = const VerificationMeta('mangaKey');
  @override
  late final GeneratedColumn<String> mangaKey = GeneratedColumn<String>(
    'manga_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta('deleted');
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("deleted" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("dirty" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _coverUrlMeta = const VerificationMeta('coverUrl');
  @override
  late final GeneratedColumn<String> coverUrl = GeneratedColumn<String>(
    'cover_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _favoriteMeta = const VerificationMeta('favorite');
  @override
  late final GeneratedColumn<bool> favorite = GeneratedColumn<bool>(
    'favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("favorite" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> categories = GeneratedColumn<String>(
    'categories',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  ).withConverter<List<String>>($LibraryTable.$convertercategories);
  static const VerificationMeta _addedAtMeta = const VerificationMeta('addedAt');
  @override
  late final GeneratedColumn<int> addedAt = GeneratedColumn<int>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sourceId,
    mangaKey,
    updatedAt,
    deleted,
    dirty,
    title,
    coverUrl,
    favorite,
    categories,
    addedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'library';
  @override
  VerificationContext validateIntegrity(Insertable<LibraryEntry> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(_sourceIdMeta, sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta));
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('manga_key')) {
      context.handle(_mangaKeyMeta, mangaKey.isAcceptableOrUnknown(data['manga_key']!, _mangaKeyMeta));
    } else if (isInserting) {
      context.missing(_mangaKeyMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(_deletedMeta, deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta));
    }
    if (data.containsKey('dirty')) {
      context.handle(_dirtyMeta, dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta));
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('cover_url')) {
      context.handle(_coverUrlMeta, coverUrl.isAcceptableOrUnknown(data['cover_url']!, _coverUrlMeta));
    }
    if (data.containsKey('favorite')) {
      context.handle(_favoriteMeta, favorite.isAcceptableOrUnknown(data['favorite']!, _favoriteMeta));
    }
    if (data.containsKey('added_at')) {
      context.handle(_addedAtMeta, addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta));
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sourceId, mangaKey};
  @override
  LibraryEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LibraryEntry(
      sourceId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source_id'])!,
      mangaKey: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}manga_key'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      deleted: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}deleted'])!,
      dirty: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}dirty'])!,
      title: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      coverUrl: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}cover_url']),
      favorite: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}favorite'])!,
      categories: $LibraryTable.$convertercategories.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}categories'])!,
      ),
      addedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}added_at'])!,
    );
  }

  @override
  $LibraryTable createAlias(String alias) {
    return $LibraryTable(attachedDatabase, alias);
  }

  static TypeConverter<List<String>, String> $convertercategories = const StringListConverter();
}

class LibraryEntry extends DataClass implements Insertable<LibraryEntry> {
  final String sourceId;
  final String mangaKey;
  final int updatedAt;
  final bool deleted;
  final bool dirty;
  final String title;
  final String? coverUrl;
  final bool favorite;
  final List<String> categories;
  final int addedAt;
  const LibraryEntry({
    required this.sourceId,
    required this.mangaKey,
    required this.updatedAt,
    required this.deleted,
    required this.dirty,
    required this.title,
    this.coverUrl,
    required this.favorite,
    required this.categories,
    required this.addedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['manga_key'] = Variable<String>(mangaKey);
    map['updated_at'] = Variable<int>(updatedAt);
    map['deleted'] = Variable<bool>(deleted);
    map['dirty'] = Variable<bool>(dirty);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || coverUrl != null) {
      map['cover_url'] = Variable<String>(coverUrl);
    }
    map['favorite'] = Variable<bool>(favorite);
    {
      map['categories'] = Variable<String>($LibraryTable.$convertercategories.toSql(categories));
    }
    map['added_at'] = Variable<int>(addedAt);
    return map;
  }

  LibraryCompanion toCompanion(bool nullToAbsent) {
    return LibraryCompanion(
      sourceId: Value(sourceId),
      mangaKey: Value(mangaKey),
      updatedAt: Value(updatedAt),
      deleted: Value(deleted),
      dirty: Value(dirty),
      title: Value(title),
      coverUrl: coverUrl == null && nullToAbsent ? const Value.absent() : Value(coverUrl),
      favorite: Value(favorite),
      categories: Value(categories),
      addedAt: Value(addedAt),
    );
  }

  factory LibraryEntry.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LibraryEntry(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      mangaKey: serializer.fromJson<String>(json['mangaKey']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      dirty: serializer.fromJson<bool>(json['dirty']),
      title: serializer.fromJson<String>(json['title']),
      coverUrl: serializer.fromJson<String?>(json['coverUrl']),
      favorite: serializer.fromJson<bool>(json['favorite']),
      categories: serializer.fromJson<List<String>>(json['categories']),
      addedAt: serializer.fromJson<int>(json['addedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'mangaKey': serializer.toJson<String>(mangaKey),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deleted': serializer.toJson<bool>(deleted),
      'dirty': serializer.toJson<bool>(dirty),
      'title': serializer.toJson<String>(title),
      'coverUrl': serializer.toJson<String?>(coverUrl),
      'favorite': serializer.toJson<bool>(favorite),
      'categories': serializer.toJson<List<String>>(categories),
      'addedAt': serializer.toJson<int>(addedAt),
    };
  }

  LibraryEntry copyWith({
    String? sourceId,
    String? mangaKey,
    int? updatedAt,
    bool? deleted,
    bool? dirty,
    String? title,
    Value<String?> coverUrl = const Value.absent(),
    bool? favorite,
    List<String>? categories,
    int? addedAt,
  }) => LibraryEntry(
    sourceId: sourceId ?? this.sourceId,
    mangaKey: mangaKey ?? this.mangaKey,
    updatedAt: updatedAt ?? this.updatedAt,
    deleted: deleted ?? this.deleted,
    dirty: dirty ?? this.dirty,
    title: title ?? this.title,
    coverUrl: coverUrl.present ? coverUrl.value : this.coverUrl,
    favorite: favorite ?? this.favorite,
    categories: categories ?? this.categories,
    addedAt: addedAt ?? this.addedAt,
  );
  LibraryEntry copyWithCompanion(LibraryCompanion data) {
    return LibraryEntry(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      mangaKey: data.mangaKey.present ? data.mangaKey.value : this.mangaKey,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
      title: data.title.present ? data.title.value : this.title,
      coverUrl: data.coverUrl.present ? data.coverUrl.value : this.coverUrl,
      favorite: data.favorite.present ? data.favorite.value : this.favorite,
      categories: data.categories.present ? data.categories.value : this.categories,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LibraryEntry(')
          ..write('sourceId: $sourceId, ')
          ..write('mangaKey: $mangaKey, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deleted: $deleted, ')
          ..write('dirty: $dirty, ')
          ..write('title: $title, ')
          ..write('coverUrl: $coverUrl, ')
          ..write('favorite: $favorite, ')
          ..write('categories: $categories, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sourceId,
    mangaKey,
    updatedAt,
    deleted,
    dirty,
    title,
    coverUrl,
    favorite,
    categories,
    addedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LibraryEntry &&
          other.sourceId == this.sourceId &&
          other.mangaKey == this.mangaKey &&
          other.updatedAt == this.updatedAt &&
          other.deleted == this.deleted &&
          other.dirty == this.dirty &&
          other.title == this.title &&
          other.coverUrl == this.coverUrl &&
          other.favorite == this.favorite &&
          other.categories == this.categories &&
          other.addedAt == this.addedAt);
}

class LibraryCompanion extends UpdateCompanion<LibraryEntry> {
  final Value<String> sourceId;
  final Value<String> mangaKey;
  final Value<int> updatedAt;
  final Value<bool> deleted;
  final Value<bool> dirty;
  final Value<String> title;
  final Value<String?> coverUrl;
  final Value<bool> favorite;
  final Value<List<String>> categories;
  final Value<int> addedAt;
  final Value<int> rowid;
  const LibraryCompanion({
    this.sourceId = const Value.absent(),
    this.mangaKey = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deleted = const Value.absent(),
    this.dirty = const Value.absent(),
    this.title = const Value.absent(),
    this.coverUrl = const Value.absent(),
    this.favorite = const Value.absent(),
    this.categories = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LibraryCompanion.insert({
    required String sourceId,
    required String mangaKey,
    required int updatedAt,
    this.deleted = const Value.absent(),
    this.dirty = const Value.absent(),
    required String title,
    this.coverUrl = const Value.absent(),
    this.favorite = const Value.absent(),
    this.categories = const Value.absent(),
    required int addedAt,
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       mangaKey = Value(mangaKey),
       updatedAt = Value(updatedAt),
       title = Value(title),
       addedAt = Value(addedAt);
  static Insertable<LibraryEntry> custom({
    Expression<String>? sourceId,
    Expression<String>? mangaKey,
    Expression<int>? updatedAt,
    Expression<bool>? deleted,
    Expression<bool>? dirty,
    Expression<String>? title,
    Expression<String>? coverUrl,
    Expression<bool>? favorite,
    Expression<String>? categories,
    Expression<int>? addedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (mangaKey != null) 'manga_key': mangaKey,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deleted != null) 'deleted': deleted,
      if (dirty != null) 'dirty': dirty,
      if (title != null) 'title': title,
      if (coverUrl != null) 'cover_url': coverUrl,
      if (favorite != null) 'favorite': favorite,
      if (categories != null) 'categories': categories,
      if (addedAt != null) 'added_at': addedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LibraryCompanion copyWith({
    Value<String>? sourceId,
    Value<String>? mangaKey,
    Value<int>? updatedAt,
    Value<bool>? deleted,
    Value<bool>? dirty,
    Value<String>? title,
    Value<String?>? coverUrl,
    Value<bool>? favorite,
    Value<List<String>>? categories,
    Value<int>? addedAt,
    Value<int>? rowid,
  }) {
    return LibraryCompanion(
      sourceId: sourceId ?? this.sourceId,
      mangaKey: mangaKey ?? this.mangaKey,
      updatedAt: updatedAt ?? this.updatedAt,
      deleted: deleted ?? this.deleted,
      dirty: dirty ?? this.dirty,
      title: title ?? this.title,
      coverUrl: coverUrl ?? this.coverUrl,
      favorite: favorite ?? this.favorite,
      categories: categories ?? this.categories,
      addedAt: addedAt ?? this.addedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (mangaKey.present) {
      map['manga_key'] = Variable<String>(mangaKey.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (coverUrl.present) {
      map['cover_url'] = Variable<String>(coverUrl.value);
    }
    if (favorite.present) {
      map['favorite'] = Variable<bool>(favorite.value);
    }
    if (categories.present) {
      map['categories'] = Variable<String>($LibraryTable.$convertercategories.toSql(categories.value));
    }
    if (addedAt.present) {
      map['added_at'] = Variable<int>(addedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LibraryCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('mangaKey: $mangaKey, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deleted: $deleted, ')
          ..write('dirty: $dirty, ')
          ..write('title: $title, ')
          ..write('coverUrl: $coverUrl, ')
          ..write('favorite: $favorite, ')
          ..write('categories: $categories, ')
          ..write('addedAt: $addedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProgressTable extends Progress with TableInfo<$ProgressTable, ChapterProgress> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProgressTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta('sourceId');
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mangaKeyMeta = const VerificationMeta('mangaKey');
  @override
  late final GeneratedColumn<String> mangaKey = GeneratedColumn<String>(
    'manga_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta('deleted');
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("deleted" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("dirty" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _chapterKeyMeta = const VerificationMeta('chapterKey');
  @override
  late final GeneratedColumn<String> chapterKey = GeneratedColumn<String>(
    'chapter_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterNameMeta = const VerificationMeta('chapterName');
  @override
  late final GeneratedColumn<String> chapterName = GeneratedColumn<String>(
    'chapter_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterNumberMeta = const VerificationMeta('chapterNumber');
  @override
  late final GeneratedColumn<double> chapterNumber = GeneratedColumn<double>(
    'chapter_number',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastPageMeta = const VerificationMeta('lastPage');
  @override
  late final GeneratedColumn<int> lastPage = GeneratedColumn<int>(
    'last_page',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _readMeta = const VerificationMeta('read');
  @override
  late final GeneratedColumn<bool> read = GeneratedColumn<bool>(
    'read',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("read" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lastReadAtMeta = const VerificationMeta('lastReadAt');
  @override
  late final GeneratedColumn<int> lastReadAt = GeneratedColumn<int>(
    'last_read_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sourceId,
    mangaKey,
    updatedAt,
    deleted,
    dirty,
    chapterKey,
    chapterName,
    chapterNumber,
    lastPage,
    read,
    lastReadAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'progress';
  @override
  VerificationContext validateIntegrity(Insertable<ChapterProgress> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(_sourceIdMeta, sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta));
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('manga_key')) {
      context.handle(_mangaKeyMeta, mangaKey.isAcceptableOrUnknown(data['manga_key']!, _mangaKeyMeta));
    } else if (isInserting) {
      context.missing(_mangaKeyMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(_deletedMeta, deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta));
    }
    if (data.containsKey('dirty')) {
      context.handle(_dirtyMeta, dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta));
    }
    if (data.containsKey('chapter_key')) {
      context.handle(
        _chapterKeyMeta,
        chapterKey.isAcceptableOrUnknown(data['chapter_key']!, _chapterKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_chapterKeyMeta);
    }
    if (data.containsKey('chapter_name')) {
      context.handle(
        _chapterNameMeta,
        chapterName.isAcceptableOrUnknown(data['chapter_name']!, _chapterNameMeta),
      );
    } else if (isInserting) {
      context.missing(_chapterNameMeta);
    }
    if (data.containsKey('chapter_number')) {
      context.handle(
        _chapterNumberMeta,
        chapterNumber.isAcceptableOrUnknown(data['chapter_number']!, _chapterNumberMeta),
      );
    } else if (isInserting) {
      context.missing(_chapterNumberMeta);
    }
    if (data.containsKey('last_page')) {
      context.handle(_lastPageMeta, lastPage.isAcceptableOrUnknown(data['last_page']!, _lastPageMeta));
    }
    if (data.containsKey('read')) {
      context.handle(_readMeta, read.isAcceptableOrUnknown(data['read']!, _readMeta));
    }
    if (data.containsKey('last_read_at')) {
      context.handle(
        _lastReadAtMeta,
        lastReadAt.isAcceptableOrUnknown(data['last_read_at']!, _lastReadAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sourceId, mangaKey, chapterKey};
  @override
  ChapterProgress map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChapterProgress(
      sourceId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source_id'])!,
      mangaKey: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}manga_key'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      deleted: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}deleted'])!,
      dirty: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}dirty'])!,
      chapterKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_key'],
      )!,
      chapterName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_name'],
      )!,
      chapterNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}chapter_number'],
      )!,
      lastPage: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}last_page'])!,
      read: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}read'])!,
      lastReadAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}last_read_at']),
    );
  }

  @override
  $ProgressTable createAlias(String alias) {
    return $ProgressTable(attachedDatabase, alias);
  }
}

class ChapterProgress extends DataClass implements Insertable<ChapterProgress> {
  final String sourceId;
  final String mangaKey;
  final int updatedAt;
  final bool deleted;
  final bool dirty;
  final String chapterKey;
  final String chapterName;
  final double chapterNumber;
  final int lastPage;
  final bool read;
  final int? lastReadAt;
  const ChapterProgress({
    required this.sourceId,
    required this.mangaKey,
    required this.updatedAt,
    required this.deleted,
    required this.dirty,
    required this.chapterKey,
    required this.chapterName,
    required this.chapterNumber,
    required this.lastPage,
    required this.read,
    this.lastReadAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['manga_key'] = Variable<String>(mangaKey);
    map['updated_at'] = Variable<int>(updatedAt);
    map['deleted'] = Variable<bool>(deleted);
    map['dirty'] = Variable<bool>(dirty);
    map['chapter_key'] = Variable<String>(chapterKey);
    map['chapter_name'] = Variable<String>(chapterName);
    map['chapter_number'] = Variable<double>(chapterNumber);
    map['last_page'] = Variable<int>(lastPage);
    map['read'] = Variable<bool>(read);
    if (!nullToAbsent || lastReadAt != null) {
      map['last_read_at'] = Variable<int>(lastReadAt);
    }
    return map;
  }

  ProgressCompanion toCompanion(bool nullToAbsent) {
    return ProgressCompanion(
      sourceId: Value(sourceId),
      mangaKey: Value(mangaKey),
      updatedAt: Value(updatedAt),
      deleted: Value(deleted),
      dirty: Value(dirty),
      chapterKey: Value(chapterKey),
      chapterName: Value(chapterName),
      chapterNumber: Value(chapterNumber),
      lastPage: Value(lastPage),
      read: Value(read),
      lastReadAt: lastReadAt == null && nullToAbsent ? const Value.absent() : Value(lastReadAt),
    );
  }

  factory ChapterProgress.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChapterProgress(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      mangaKey: serializer.fromJson<String>(json['mangaKey']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      dirty: serializer.fromJson<bool>(json['dirty']),
      chapterKey: serializer.fromJson<String>(json['chapterKey']),
      chapterName: serializer.fromJson<String>(json['chapterName']),
      chapterNumber: serializer.fromJson<double>(json['chapterNumber']),
      lastPage: serializer.fromJson<int>(json['lastPage']),
      read: serializer.fromJson<bool>(json['read']),
      lastReadAt: serializer.fromJson<int?>(json['lastReadAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'mangaKey': serializer.toJson<String>(mangaKey),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deleted': serializer.toJson<bool>(deleted),
      'dirty': serializer.toJson<bool>(dirty),
      'chapterKey': serializer.toJson<String>(chapterKey),
      'chapterName': serializer.toJson<String>(chapterName),
      'chapterNumber': serializer.toJson<double>(chapterNumber),
      'lastPage': serializer.toJson<int>(lastPage),
      'read': serializer.toJson<bool>(read),
      'lastReadAt': serializer.toJson<int?>(lastReadAt),
    };
  }

  ChapterProgress copyWith({
    String? sourceId,
    String? mangaKey,
    int? updatedAt,
    bool? deleted,
    bool? dirty,
    String? chapterKey,
    String? chapterName,
    double? chapterNumber,
    int? lastPage,
    bool? read,
    Value<int?> lastReadAt = const Value.absent(),
  }) => ChapterProgress(
    sourceId: sourceId ?? this.sourceId,
    mangaKey: mangaKey ?? this.mangaKey,
    updatedAt: updatedAt ?? this.updatedAt,
    deleted: deleted ?? this.deleted,
    dirty: dirty ?? this.dirty,
    chapterKey: chapterKey ?? this.chapterKey,
    chapterName: chapterName ?? this.chapterName,
    chapterNumber: chapterNumber ?? this.chapterNumber,
    lastPage: lastPage ?? this.lastPage,
    read: read ?? this.read,
    lastReadAt: lastReadAt.present ? lastReadAt.value : this.lastReadAt,
  );
  ChapterProgress copyWithCompanion(ProgressCompanion data) {
    return ChapterProgress(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      mangaKey: data.mangaKey.present ? data.mangaKey.value : this.mangaKey,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
      chapterKey: data.chapterKey.present ? data.chapterKey.value : this.chapterKey,
      chapterName: data.chapterName.present ? data.chapterName.value : this.chapterName,
      chapterNumber: data.chapterNumber.present ? data.chapterNumber.value : this.chapterNumber,
      lastPage: data.lastPage.present ? data.lastPage.value : this.lastPage,
      read: data.read.present ? data.read.value : this.read,
      lastReadAt: data.lastReadAt.present ? data.lastReadAt.value : this.lastReadAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChapterProgress(')
          ..write('sourceId: $sourceId, ')
          ..write('mangaKey: $mangaKey, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deleted: $deleted, ')
          ..write('dirty: $dirty, ')
          ..write('chapterKey: $chapterKey, ')
          ..write('chapterName: $chapterName, ')
          ..write('chapterNumber: $chapterNumber, ')
          ..write('lastPage: $lastPage, ')
          ..write('read: $read, ')
          ..write('lastReadAt: $lastReadAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sourceId,
    mangaKey,
    updatedAt,
    deleted,
    dirty,
    chapterKey,
    chapterName,
    chapterNumber,
    lastPage,
    read,
    lastReadAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChapterProgress &&
          other.sourceId == this.sourceId &&
          other.mangaKey == this.mangaKey &&
          other.updatedAt == this.updatedAt &&
          other.deleted == this.deleted &&
          other.dirty == this.dirty &&
          other.chapterKey == this.chapterKey &&
          other.chapterName == this.chapterName &&
          other.chapterNumber == this.chapterNumber &&
          other.lastPage == this.lastPage &&
          other.read == this.read &&
          other.lastReadAt == this.lastReadAt);
}

class ProgressCompanion extends UpdateCompanion<ChapterProgress> {
  final Value<String> sourceId;
  final Value<String> mangaKey;
  final Value<int> updatedAt;
  final Value<bool> deleted;
  final Value<bool> dirty;
  final Value<String> chapterKey;
  final Value<String> chapterName;
  final Value<double> chapterNumber;
  final Value<int> lastPage;
  final Value<bool> read;
  final Value<int?> lastReadAt;
  final Value<int> rowid;
  const ProgressCompanion({
    this.sourceId = const Value.absent(),
    this.mangaKey = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deleted = const Value.absent(),
    this.dirty = const Value.absent(),
    this.chapterKey = const Value.absent(),
    this.chapterName = const Value.absent(),
    this.chapterNumber = const Value.absent(),
    this.lastPage = const Value.absent(),
    this.read = const Value.absent(),
    this.lastReadAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProgressCompanion.insert({
    required String sourceId,
    required String mangaKey,
    required int updatedAt,
    this.deleted = const Value.absent(),
    this.dirty = const Value.absent(),
    required String chapterKey,
    required String chapterName,
    required double chapterNumber,
    this.lastPage = const Value.absent(),
    this.read = const Value.absent(),
    this.lastReadAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       mangaKey = Value(mangaKey),
       updatedAt = Value(updatedAt),
       chapterKey = Value(chapterKey),
       chapterName = Value(chapterName),
       chapterNumber = Value(chapterNumber);
  static Insertable<ChapterProgress> custom({
    Expression<String>? sourceId,
    Expression<String>? mangaKey,
    Expression<int>? updatedAt,
    Expression<bool>? deleted,
    Expression<bool>? dirty,
    Expression<String>? chapterKey,
    Expression<String>? chapterName,
    Expression<double>? chapterNumber,
    Expression<int>? lastPage,
    Expression<bool>? read,
    Expression<int>? lastReadAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (mangaKey != null) 'manga_key': mangaKey,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deleted != null) 'deleted': deleted,
      if (dirty != null) 'dirty': dirty,
      if (chapterKey != null) 'chapter_key': chapterKey,
      if (chapterName != null) 'chapter_name': chapterName,
      if (chapterNumber != null) 'chapter_number': chapterNumber,
      if (lastPage != null) 'last_page': lastPage,
      if (read != null) 'read': read,
      if (lastReadAt != null) 'last_read_at': lastReadAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProgressCompanion copyWith({
    Value<String>? sourceId,
    Value<String>? mangaKey,
    Value<int>? updatedAt,
    Value<bool>? deleted,
    Value<bool>? dirty,
    Value<String>? chapterKey,
    Value<String>? chapterName,
    Value<double>? chapterNumber,
    Value<int>? lastPage,
    Value<bool>? read,
    Value<int?>? lastReadAt,
    Value<int>? rowid,
  }) {
    return ProgressCompanion(
      sourceId: sourceId ?? this.sourceId,
      mangaKey: mangaKey ?? this.mangaKey,
      updatedAt: updatedAt ?? this.updatedAt,
      deleted: deleted ?? this.deleted,
      dirty: dirty ?? this.dirty,
      chapterKey: chapterKey ?? this.chapterKey,
      chapterName: chapterName ?? this.chapterName,
      chapterNumber: chapterNumber ?? this.chapterNumber,
      lastPage: lastPage ?? this.lastPage,
      read: read ?? this.read,
      lastReadAt: lastReadAt ?? this.lastReadAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (mangaKey.present) {
      map['manga_key'] = Variable<String>(mangaKey.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (chapterKey.present) {
      map['chapter_key'] = Variable<String>(chapterKey.value);
    }
    if (chapterName.present) {
      map['chapter_name'] = Variable<String>(chapterName.value);
    }
    if (chapterNumber.present) {
      map['chapter_number'] = Variable<double>(chapterNumber.value);
    }
    if (lastPage.present) {
      map['last_page'] = Variable<int>(lastPage.value);
    }
    if (read.present) {
      map['read'] = Variable<bool>(read.value);
    }
    if (lastReadAt.present) {
      map['last_read_at'] = Variable<int>(lastReadAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProgressCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('mangaKey: $mangaKey, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deleted: $deleted, ')
          ..write('dirty: $dirty, ')
          ..write('chapterKey: $chapterKey, ')
          ..write('chapterName: $chapterName, ')
          ..write('chapterNumber: $chapterNumber, ')
          ..write('lastPage: $lastPage, ')
          ..write('read: $read, ')
          ..write('lastReadAt: $lastReadAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncCursorsTable extends SyncCursors with TableInfo<$SyncCursorsTable, SyncCursor> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncCursorsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<int> value = GeneratedColumn<int>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_cursors';
  @override
  VerificationContext validateIntegrity(Insertable<SyncCursor> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('value')) {
      context.handle(_valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncCursor map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncCursor(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      value: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $SyncCursorsTable createAlias(String alias) {
    return $SyncCursorsTable(attachedDatabase, alias);
  }
}

class SyncCursor extends DataClass implements Insertable<SyncCursor> {
  final int id;
  final int value;
  const SyncCursor({required this.id, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['value'] = Variable<int>(value);
    return map;
  }

  SyncCursorsCompanion toCompanion(bool nullToAbsent) {
    return SyncCursorsCompanion(id: Value(id), value: Value(value));
  }

  factory SyncCursor.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncCursor(
      id: serializer.fromJson<int>(json['id']),
      value: serializer.fromJson<int>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'id': serializer.toJson<int>(id), 'value': serializer.toJson<int>(value)};
  }

  SyncCursor copyWith({int? id, int? value}) => SyncCursor(id: id ?? this.id, value: value ?? this.value);
  SyncCursor copyWithCompanion(SyncCursorsCompanion data) {
    return SyncCursor(
      id: data.id.present ? data.id.value : this.id,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncCursor(')
          ..write('id: $id, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is SyncCursor && other.id == this.id && other.value == this.value);
}

class SyncCursorsCompanion extends UpdateCompanion<SyncCursor> {
  final Value<int> id;
  final Value<int> value;
  const SyncCursorsCompanion({this.id = const Value.absent(), this.value = const Value.absent()});
  SyncCursorsCompanion.insert({this.id = const Value.absent(), required int value}) : value = Value(value);
  static Insertable<SyncCursor> custom({Expression<int>? id, Expression<int>? value}) {
    return RawValuesInsertable({if (id != null) 'id': id, if (value != null) 'value': value});
  }

  SyncCursorsCompanion copyWith({Value<int>? id, Value<int>? value}) {
    return SyncCursorsCompanion(id: id ?? this.id, value: value ?? this.value);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (value.present) {
      map['value'] = Variable<int>(value.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncCursorsCompanion(')
          ..write('id: $id, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }
}

class $ReaderSettingsTable extends ReaderSettings with TableInfo<$ReaderSettingsTable, ReaderSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReaderSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta('sourceId');
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mangaKeyMeta = const VerificationMeta('mangaKey');
  @override
  late final GeneratedColumn<String> mangaKey = GeneratedColumn<String>(
    'manga_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ReaderMode, String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<ReaderMode>($ReaderSettingsTable.$convertermode);
  @override
  List<GeneratedColumn> get $columns => [sourceId, mangaKey, mode];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reader_settings';
  @override
  VerificationContext validateIntegrity(Insertable<ReaderSetting> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(_sourceIdMeta, sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta));
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('manga_key')) {
      context.handle(_mangaKeyMeta, mangaKey.isAcceptableOrUnknown(data['manga_key']!, _mangaKeyMeta));
    } else if (isInserting) {
      context.missing(_mangaKeyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sourceId, mangaKey};
  @override
  ReaderSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReaderSetting(
      sourceId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source_id'])!,
      mangaKey: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}manga_key'])!,
      mode: $ReaderSettingsTable.$convertermode.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}mode'])!,
      ),
    );
  }

  @override
  $ReaderSettingsTable createAlias(String alias) {
    return $ReaderSettingsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ReaderMode, String, String> $convertermode = const EnumNameConverter<ReaderMode>(
    ReaderMode.values,
  );
}

class ReaderSetting extends DataClass implements Insertable<ReaderSetting> {
  final String sourceId;
  final String mangaKey;
  final ReaderMode mode;
  const ReaderSetting({required this.sourceId, required this.mangaKey, required this.mode});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['manga_key'] = Variable<String>(mangaKey);
    {
      map['mode'] = Variable<String>($ReaderSettingsTable.$convertermode.toSql(mode));
    }
    return map;
  }

  ReaderSettingsCompanion toCompanion(bool nullToAbsent) {
    return ReaderSettingsCompanion(sourceId: Value(sourceId), mangaKey: Value(mangaKey), mode: Value(mode));
  }

  factory ReaderSetting.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReaderSetting(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      mangaKey: serializer.fromJson<String>(json['mangaKey']),
      mode: $ReaderSettingsTable.$convertermode.fromJson(serializer.fromJson<String>(json['mode'])),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'mangaKey': serializer.toJson<String>(mangaKey),
      'mode': serializer.toJson<String>($ReaderSettingsTable.$convertermode.toJson(mode)),
    };
  }

  ReaderSetting copyWith({String? sourceId, String? mangaKey, ReaderMode? mode}) => ReaderSetting(
    sourceId: sourceId ?? this.sourceId,
    mangaKey: mangaKey ?? this.mangaKey,
    mode: mode ?? this.mode,
  );
  ReaderSetting copyWithCompanion(ReaderSettingsCompanion data) {
    return ReaderSetting(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      mangaKey: data.mangaKey.present ? data.mangaKey.value : this.mangaKey,
      mode: data.mode.present ? data.mode.value : this.mode,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReaderSetting(')
          ..write('sourceId: $sourceId, ')
          ..write('mangaKey: $mangaKey, ')
          ..write('mode: $mode')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sourceId, mangaKey, mode);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReaderSetting &&
          other.sourceId == this.sourceId &&
          other.mangaKey == this.mangaKey &&
          other.mode == this.mode);
}

class ReaderSettingsCompanion extends UpdateCompanion<ReaderSetting> {
  final Value<String> sourceId;
  final Value<String> mangaKey;
  final Value<ReaderMode> mode;
  final Value<int> rowid;
  const ReaderSettingsCompanion({
    this.sourceId = const Value.absent(),
    this.mangaKey = const Value.absent(),
    this.mode = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReaderSettingsCompanion.insert({
    required String sourceId,
    required String mangaKey,
    required ReaderMode mode,
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       mangaKey = Value(mangaKey),
       mode = Value(mode);
  static Insertable<ReaderSetting> custom({
    Expression<String>? sourceId,
    Expression<String>? mangaKey,
    Expression<String>? mode,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (mangaKey != null) 'manga_key': mangaKey,
      if (mode != null) 'mode': mode,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReaderSettingsCompanion copyWith({
    Value<String>? sourceId,
    Value<String>? mangaKey,
    Value<ReaderMode>? mode,
    Value<int>? rowid,
  }) {
    return ReaderSettingsCompanion(
      sourceId: sourceId ?? this.sourceId,
      mangaKey: mangaKey ?? this.mangaKey,
      mode: mode ?? this.mode,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (mangaKey.present) {
      map['manga_key'] = Variable<String>(mangaKey.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>($ReaderSettingsTable.$convertermode.toSql(mode.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReaderSettingsCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('mangaKey: $mangaKey, ')
          ..write('mode: $mode, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $LibraryTable library = $LibraryTable(this);
  late final $ProgressTable progress = $ProgressTable(this);
  late final $SyncCursorsTable syncCursors = $SyncCursorsTable(this);
  late final $ReaderSettingsTable readerSettings = $ReaderSettingsTable(this);
  late final Index progressLastReadAt = Index(
    'progress_last_read_at',
    'CREATE INDEX progress_last_read_at ON progress (last_read_at)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    library,
    progress,
    syncCursors,
    readerSettings,
    progressLastReadAt,
  ];
}

typedef $$LibraryTableCreateCompanionBuilder = LibraryCompanion Function({
  required String sourceId,
  required String mangaKey,
  required int updatedAt,
  Value<bool> deleted,
  Value<bool> dirty,
  required String title,
  Value<String?> coverUrl,
  Value<bool> favorite,
  Value<List<String>> categories,
  required int addedAt,
  Value<int> rowid,
});
typedef $$LibraryTableUpdateCompanionBuilder = LibraryCompanion Function({
  Value<String> sourceId,
  Value<String> mangaKey,
  Value<int> updatedAt,
  Value<bool> deleted,
  Value<bool> dirty,
  Value<String> title,
  Value<String?> coverUrl,
  Value<bool> favorite,
  Value<List<String>> categories,
  Value<int> addedAt,
  Value<int> rowid,
});

class $$LibraryTableFilterComposer extends Composer<_$AppDatabase, $LibraryTable> {
  $$LibraryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get mangaKey =>
      $composableBuilder(column: $table.mangaKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get coverUrl =>
      $composableBuilder(column: $table.coverUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get favorite =>
      $composableBuilder(column: $table.favorite, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<List<String>, List<String>, String> get categories => $composableBuilder(
    column: $table.categories,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => ColumnFilters(column));
}

class $$LibraryTableOrderingComposer extends Composer<_$AppDatabase, $LibraryTable> {
  $$LibraryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mangaKey =>
      $composableBuilder(column: $table.mangaKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get coverUrl =>
      $composableBuilder(column: $table.coverUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get favorite =>
      $composableBuilder(column: $table.favorite, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get categories =>
      $composableBuilder(column: $table.categories, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => ColumnOrderings(column));
}

class $$LibraryTableAnnotationComposer extends Composer<_$AppDatabase, $LibraryTable> {
  $$LibraryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get mangaKey =>
      $composableBuilder(column: $table.mangaKey, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<bool> get dirty => $composableBuilder(column: $table.dirty, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get coverUrl =>
      $composableBuilder(column: $table.coverUrl, builder: (column) => column);

  GeneratedColumn<bool> get favorite =>
      $composableBuilder(column: $table.favorite, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get categories =>
      $composableBuilder(column: $table.categories, builder: (column) => column);

  GeneratedColumn<int> get addedAt => $composableBuilder(column: $table.addedAt, builder: (column) => column);
}

class $$LibraryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LibraryTable,
          LibraryEntry,
          $$LibraryTableFilterComposer,
          $$LibraryTableOrderingComposer,
          $$LibraryTableAnnotationComposer,
          $$LibraryTableCreateCompanionBuilder,
          $$LibraryTableUpdateCompanionBuilder,
          (LibraryEntry, BaseReferences<_$AppDatabase, $LibraryTable, LibraryEntry>),
          LibraryEntry,
          PrefetchHooks Function()
        > {
  $$LibraryTableTableManager(_$AppDatabase db, $LibraryTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LibraryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LibraryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$LibraryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sourceId = const Value.absent(),
                Value<String> mangaKey = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> coverUrl = const Value.absent(),
                Value<bool> favorite = const Value.absent(),
                Value<List<String>> categories = const Value.absent(),
                Value<int> addedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LibraryCompanion(
                sourceId: sourceId,
                mangaKey: mangaKey,
                updatedAt: updatedAt,
                deleted: deleted,
                dirty: dirty,
                title: title,
                coverUrl: coverUrl,
                favorite: favorite,
                categories: categories,
                addedAt: addedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceId,
                required String mangaKey,
                required int updatedAt,
                Value<bool> deleted = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                required String title,
                Value<String?> coverUrl = const Value.absent(),
                Value<bool> favorite = const Value.absent(),
                Value<List<String>> categories = const Value.absent(),
                required int addedAt,
                Value<int> rowid = const Value.absent(),
              }) => LibraryCompanion.insert(
                sourceId: sourceId,
                mangaKey: mangaKey,
                updatedAt: updatedAt,
                deleted: deleted,
                dirty: dirty,
                title: title,
                coverUrl: coverUrl,
                favorite: favorite,
                categories: categories,
                addedAt: addedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LibraryTable, LibraryEntry>(table),
                  BaseReferences<_$AppDatabase, $LibraryTable, LibraryEntry>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LibraryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LibraryTable,
      LibraryEntry,
      $$LibraryTableFilterComposer,
      $$LibraryTableOrderingComposer,
      $$LibraryTableAnnotationComposer,
      $$LibraryTableCreateCompanionBuilder,
      $$LibraryTableUpdateCompanionBuilder,
      (LibraryEntry, BaseReferences<_$AppDatabase, $LibraryTable, LibraryEntry>),
      LibraryEntry,
      PrefetchHooks Function()
    >;
typedef $$ProgressTableCreateCompanionBuilder = ProgressCompanion Function({
  required String sourceId,
  required String mangaKey,
  required int updatedAt,
  Value<bool> deleted,
  Value<bool> dirty,
  required String chapterKey,
  required String chapterName,
  required double chapterNumber,
  Value<int> lastPage,
  Value<bool> read,
  Value<int?> lastReadAt,
  Value<int> rowid,
});
typedef $$ProgressTableUpdateCompanionBuilder = ProgressCompanion Function({
  Value<String> sourceId,
  Value<String> mangaKey,
  Value<int> updatedAt,
  Value<bool> deleted,
  Value<bool> dirty,
  Value<String> chapterKey,
  Value<String> chapterName,
  Value<double> chapterNumber,
  Value<int> lastPage,
  Value<bool> read,
  Value<int?> lastReadAt,
  Value<int> rowid,
});

class $$ProgressTableFilterComposer extends Composer<_$AppDatabase, $ProgressTable> {
  $$ProgressTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get mangaKey =>
      $composableBuilder(column: $table.mangaKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get chapterKey =>
      $composableBuilder(column: $table.chapterKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get chapterName =>
      $composableBuilder(column: $table.chapterName, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get chapterNumber =>
      $composableBuilder(column: $table.chapterNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lastPage =>
      $composableBuilder(column: $table.lastPage, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get read =>
      $composableBuilder(column: $table.read, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lastReadAt =>
      $composableBuilder(column: $table.lastReadAt, builder: (column) => ColumnFilters(column));
}

class $$ProgressTableOrderingComposer extends Composer<_$AppDatabase, $ProgressTable> {
  $$ProgressTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mangaKey =>
      $composableBuilder(column: $table.mangaKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get chapterKey =>
      $composableBuilder(column: $table.chapterKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get chapterName =>
      $composableBuilder(column: $table.chapterName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get chapterNumber =>
      $composableBuilder(column: $table.chapterNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastPage =>
      $composableBuilder(column: $table.lastPage, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get read =>
      $composableBuilder(column: $table.read, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastReadAt =>
      $composableBuilder(column: $table.lastReadAt, builder: (column) => ColumnOrderings(column));
}

class $$ProgressTableAnnotationComposer extends Composer<_$AppDatabase, $ProgressTable> {
  $$ProgressTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get mangaKey =>
      $composableBuilder(column: $table.mangaKey, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<bool> get dirty => $composableBuilder(column: $table.dirty, builder: (column) => column);

  GeneratedColumn<String> get chapterKey =>
      $composableBuilder(column: $table.chapterKey, builder: (column) => column);

  GeneratedColumn<String> get chapterName =>
      $composableBuilder(column: $table.chapterName, builder: (column) => column);

  GeneratedColumn<double> get chapterNumber =>
      $composableBuilder(column: $table.chapterNumber, builder: (column) => column);

  GeneratedColumn<int> get lastPage =>
      $composableBuilder(column: $table.lastPage, builder: (column) => column);

  GeneratedColumn<bool> get read => $composableBuilder(column: $table.read, builder: (column) => column);

  GeneratedColumn<int> get lastReadAt =>
      $composableBuilder(column: $table.lastReadAt, builder: (column) => column);
}

class $$ProgressTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProgressTable,
          ChapterProgress,
          $$ProgressTableFilterComposer,
          $$ProgressTableOrderingComposer,
          $$ProgressTableAnnotationComposer,
          $$ProgressTableCreateCompanionBuilder,
          $$ProgressTableUpdateCompanionBuilder,
          (ChapterProgress, BaseReferences<_$AppDatabase, $ProgressTable, ChapterProgress>),
          ChapterProgress,
          PrefetchHooks Function()
        > {
  $$ProgressTableTableManager(_$AppDatabase db, $ProgressTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ProgressTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ProgressTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ProgressTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sourceId = const Value.absent(),
                Value<String> mangaKey = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<String> chapterKey = const Value.absent(),
                Value<String> chapterName = const Value.absent(),
                Value<double> chapterNumber = const Value.absent(),
                Value<int> lastPage = const Value.absent(),
                Value<bool> read = const Value.absent(),
                Value<int?> lastReadAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProgressCompanion(
                sourceId: sourceId,
                mangaKey: mangaKey,
                updatedAt: updatedAt,
                deleted: deleted,
                dirty: dirty,
                chapterKey: chapterKey,
                chapterName: chapterName,
                chapterNumber: chapterNumber,
                lastPage: lastPage,
                read: read,
                lastReadAt: lastReadAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceId,
                required String mangaKey,
                required int updatedAt,
                Value<bool> deleted = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                required String chapterKey,
                required String chapterName,
                required double chapterNumber,
                Value<int> lastPage = const Value.absent(),
                Value<bool> read = const Value.absent(),
                Value<int?> lastReadAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProgressCompanion.insert(
                sourceId: sourceId,
                mangaKey: mangaKey,
                updatedAt: updatedAt,
                deleted: deleted,
                dirty: dirty,
                chapterKey: chapterKey,
                chapterName: chapterName,
                chapterNumber: chapterNumber,
                lastPage: lastPage,
                read: read,
                lastReadAt: lastReadAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProgressTable, ChapterProgress>(table),
                  BaseReferences<_$AppDatabase, $ProgressTable, ChapterProgress>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProgressTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProgressTable,
      ChapterProgress,
      $$ProgressTableFilterComposer,
      $$ProgressTableOrderingComposer,
      $$ProgressTableAnnotationComposer,
      $$ProgressTableCreateCompanionBuilder,
      $$ProgressTableUpdateCompanionBuilder,
      (ChapterProgress, BaseReferences<_$AppDatabase, $ProgressTable, ChapterProgress>),
      ChapterProgress,
      PrefetchHooks Function()
    >;
typedef $$SyncCursorsTableCreateCompanionBuilder = SyncCursorsCompanion Function({
  Value<int> id,
  required int value,
});
typedef $$SyncCursorsTableUpdateCompanionBuilder = SyncCursorsCompanion Function({
  Value<int> id,
  Value<int> value,
});

class $$SyncCursorsTableFilterComposer extends Composer<_$AppDatabase, $SyncCursorsTable> {
  $$SyncCursorsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$SyncCursorsTableOrderingComposer extends Composer<_$AppDatabase, $SyncCursorsTable> {
  $$SyncCursorsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$SyncCursorsTableAnnotationComposer extends Composer<_$AppDatabase, $SyncCursorsTable> {
  $$SyncCursorsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get value => $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SyncCursorsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncCursorsTable,
          SyncCursor,
          $$SyncCursorsTableFilterComposer,
          $$SyncCursorsTableOrderingComposer,
          $$SyncCursorsTableAnnotationComposer,
          $$SyncCursorsTableCreateCompanionBuilder,
          $$SyncCursorsTableUpdateCompanionBuilder,
          (SyncCursor, BaseReferences<_$AppDatabase, $SyncCursorsTable, SyncCursor>),
          SyncCursor,
          PrefetchHooks Function()
        > {
  $$SyncCursorsTableTableManager(_$AppDatabase db, $SyncCursorsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SyncCursorsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SyncCursorsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SyncCursorsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> value = const Value.absent(),
          }) => SyncCursorsCompanion(id: id, value: value),
          createCompanionCallback: ({Value<int> id = const Value.absent(), required int value}) =>
              SyncCursorsCompanion.insert(id: id, value: value),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncCursorsTable, SyncCursor>(table),
                  BaseReferences<_$AppDatabase, $SyncCursorsTable, SyncCursor>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncCursorsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncCursorsTable,
      SyncCursor,
      $$SyncCursorsTableFilterComposer,
      $$SyncCursorsTableOrderingComposer,
      $$SyncCursorsTableAnnotationComposer,
      $$SyncCursorsTableCreateCompanionBuilder,
      $$SyncCursorsTableUpdateCompanionBuilder,
      (SyncCursor, BaseReferences<_$AppDatabase, $SyncCursorsTable, SyncCursor>),
      SyncCursor,
      PrefetchHooks Function()
    >;
typedef $$ReaderSettingsTableCreateCompanionBuilder = ReaderSettingsCompanion Function({
  required String sourceId,
  required String mangaKey,
  required ReaderMode mode,
  Value<int> rowid,
});
typedef $$ReaderSettingsTableUpdateCompanionBuilder = ReaderSettingsCompanion Function({
  Value<String> sourceId,
  Value<String> mangaKey,
  Value<ReaderMode> mode,
  Value<int> rowid,
});

class $$ReaderSettingsTableFilterComposer extends Composer<_$AppDatabase, $ReaderSettingsTable> {
  $$ReaderSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get mangaKey =>
      $composableBuilder(column: $table.mangaKey, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<ReaderMode, ReaderMode, String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => ColumnWithTypeConverterFilters(column));
}

class $$ReaderSettingsTableOrderingComposer extends Composer<_$AppDatabase, $ReaderSettingsTable> {
  $$ReaderSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mangaKey =>
      $composableBuilder(column: $table.mangaKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => ColumnOrderings(column));
}

class $$ReaderSettingsTableAnnotationComposer extends Composer<_$AppDatabase, $ReaderSettingsTable> {
  $$ReaderSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get mangaKey =>
      $composableBuilder(column: $table.mangaKey, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ReaderMode, String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);
}

class $$ReaderSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReaderSettingsTable,
          ReaderSetting,
          $$ReaderSettingsTableFilterComposer,
          $$ReaderSettingsTableOrderingComposer,
          $$ReaderSettingsTableAnnotationComposer,
          $$ReaderSettingsTableCreateCompanionBuilder,
          $$ReaderSettingsTableUpdateCompanionBuilder,
          (ReaderSetting, BaseReferences<_$AppDatabase, $ReaderSettingsTable, ReaderSetting>),
          ReaderSetting,
          PrefetchHooks Function()
        > {
  $$ReaderSettingsTableTableManager(_$AppDatabase db, $ReaderSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ReaderSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ReaderSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ReaderSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> sourceId = const Value.absent(),
            Value<String> mangaKey = const Value.absent(),
            Value<ReaderMode> mode = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => ReaderSettingsCompanion(sourceId: sourceId, mangaKey: mangaKey, mode: mode, rowid: rowid),
          createCompanionCallback:
              ({
                required String sourceId,
                required String mangaKey,
                required ReaderMode mode,
                Value<int> rowid = const Value.absent(),
              }) => ReaderSettingsCompanion.insert(
                sourceId: sourceId,
                mangaKey: mangaKey,
                mode: mode,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReaderSettingsTable, ReaderSetting>(table),
                  BaseReferences<_$AppDatabase, $ReaderSettingsTable, ReaderSetting>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReaderSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReaderSettingsTable,
      ReaderSetting,
      $$ReaderSettingsTableFilterComposer,
      $$ReaderSettingsTableOrderingComposer,
      $$ReaderSettingsTableAnnotationComposer,
      $$ReaderSettingsTableCreateCompanionBuilder,
      $$ReaderSettingsTableUpdateCompanionBuilder,
      (ReaderSetting, BaseReferences<_$AppDatabase, $ReaderSettingsTable, ReaderSetting>),
      ReaderSetting,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$LibraryTableTableManager get library => $$LibraryTableTableManager(_db, _db.library);
  $$ProgressTableTableManager get progress => $$ProgressTableTableManager(_db, _db.progress);
  $$SyncCursorsTableTableManager get syncCursors => $$SyncCursorsTableTableManager(_db, _db.syncCursors);
  $$ReaderSettingsTableTableManager get readerSettings =>
      $$ReaderSettingsTableTableManager(_db, _db.readerSettings);
}
