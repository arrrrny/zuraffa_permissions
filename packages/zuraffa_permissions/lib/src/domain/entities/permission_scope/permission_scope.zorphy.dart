// dart format width=80
part of 'permission_scope.dart';

// ignore_for_file: type=lint
final class PermissionScope
    implements ZorphyEntityBase<String>, ZorphyBoundedWireEncodable {
  const PermissionScope.fromTrusted({
    required this.name,
    required this.description,
    required this.platformGroup,
    required this.id,
  });

  final String name;

  final String description;

  final String platformGroup;

  final String id;

  static const PermissionScopeLenses lenses = PermissionScopeLenses();

  static const ZorphySingleKeyDescriptor<PermissionScope> descriptor =
      _PermissionScopeDescriptor._();

  static const String namePointer = '/name';

  static const String descriptionPointer = '/description';

  static const String platformGroupPointer = '/platformGroup';

  static const String idPointer = '/id';

  PermissionScopeCopyWith get copyWith => _PermissionScopeCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PermissionScope &&
        this.name == other.name &&
        this.description == other.description &&
        this.platformGroup == other.platformGroup &&
        this.id == other.id;
  }

  @override
  int get hashCode => Object.hashAll([name, description, platformGroup, id]);

  @override
  String toString() =>
      'PermissionScope(name: ${name}, description: ${description}, platformGroup: ${platformGroup}, id: ${id})';

  String get principalKey => id;

  static ZorphyBoundaryResult<PermissionScope> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
    int depth = 0,
    int maxDepth = 64,
  }) {
    final violations = <FieldViolation>[];
    var rawMap = raw;
    final persistedVersion = rawMap['schemaVersion'] ?? 1;
    if (persistedVersion is! int) {
      violations.add(
        FieldViolation(
          path: '/schemaVersion',
          expected: 'int',
          actual: _boundaryDescribe(persistedVersion),
        ),
      );
    } else if (persistedVersion > 1) {
      violations.add(
        FieldViolation(
          path: '/schemaVersion',
          expected: 'int <= 1',
          actual: _boundaryDescribe(persistedVersion),
        ),
      );
    } else if (persistedVersion < 1) {
      rawMap = rawMap;
    }
    if (rawMap.containsKey('schemaVersion')) {
      rawMap = Map<String, Object?>.of(rawMap)..remove('schemaVersion');
    }
    if (depth > maxDepth) {
      return BoundaryErr<PermissionScope>(
        targetType: 'PermissionScope',
        violations: <FieldViolation>[
          FieldViolation(
            path: '',
            expected: 'depth <= $maxDepth',
            actual: 'depth $depth',
            code: 'max_depth_exceeded',
          ),
        ],
      );
    }
    if (mode == ZorphyWireMode.strict) {
      for (final key in rawMap.keys) {
        if (!<String>{
          'name',
          'description',
          'platformGroup',
          'id',
        }.contains(key)) {
          violations.add(
            FieldViolation(
              path: '/${ZorphyPatchWire.pointerToken(key)}',
              expected: 'a declared field',
              actual: 'unknown key',
              code: 'unknown_field',
            ),
          );
        }
      }
    }
    final Object? raw_name = rawMap['name'];
    final String? _name = _boundaryAs<String>(
      raw_name,
      namePointer,
      violations,
    );
    final Object? raw_description = rawMap['description'];
    final String? _description = _boundaryAs<String>(
      raw_description,
      descriptionPointer,
      violations,
    );
    final Object? raw_platformGroup = rawMap['platformGroup'];
    final String? _platformGroup = _boundaryAs<String>(
      raw_platformGroup,
      platformGroupPointer,
      violations,
    );
    final Object? raw_id = rawMap['id'];
    final String? _id = _boundaryAs<String>(raw_id, idPointer, violations);
    if (violations.isNotEmpty) {
      return BoundaryErr<PermissionScope>(
        targetType: 'PermissionScope',
        violations: violations,
      );
    }
    return BoundaryOk<PermissionScope>(
      PermissionScope.fromTrusted(
        name: _name!,
        description: _description!,
        platformGroup: _platformGroup!,
        id: _id!,
      ),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding PermissionScope',
      );
    }
    final map = <String, Object?>{};
    map['name'] = this.name;
    map['description'] = this.description;
    map['platformGroup'] = this.platformGroup;
    map['id'] = this.id;
    return map;
  }

  static ZorphyBoundaryResult<PermissionScope> fromJson(
    Map<String, dynamic> json,
  ) {
    return PermissionScope.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [PermissionScope].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<PermissionScope, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      namePointer => ZorphyLens<PermissionScope, Object?>(
        path: namePointer,
        get: (root) => root.name,
        set: (root, value) => root.copyWith(name: value as String),
      ),
      descriptionPointer => ZorphyLens<PermissionScope, Object?>(
        path: descriptionPointer,
        get: (root) => root.description,
        set: (root, value) => root.copyWith(description: value as String),
      ),
      platformGroupPointer => ZorphyLens<PermissionScope, Object?>(
        path: platformGroupPointer,
        get: (root) => root.platformGroup,
        set: (root, value) => root.copyWith(platformGroup: value as String),
      ),
      idPointer => ZorphyLens<PermissionScope, Object?>(
        path: idPointer,
        get: (root) => root.id,
        set: (root, value) => root.copyWith(id: value as String),
      ),
      _ => null,
    };
  }
}

abstract interface class PermissionScopeCopyWith {
  PermissionScope call({
    String? name,
    String? description,
    String? platformGroup,
    String? id,
  });
}

final class _PermissionScopeCopyWith implements PermissionScopeCopyWith {
  const _PermissionScopeCopyWith(this._value);

  final PermissionScope _value;

  @override
  PermissionScope call({
    Object? name,
    Object? description,
    Object? platformGroup,
    Object? id,
  }) {
    _value;
    return PermissionScope.fromTrusted(
      name: name == null ? _value.name : name as String,
      description: description == null
          ? _value.description
          : description as String,
      platformGroup: platformGroup == null
          ? _value.platformGroup
          : platformGroup as String,
      id: id == null ? _value.id : id as String,
    );
  }
}

final class PermissionScopePatch implements ZorphyPatch<PermissionScope> {
  PermissionScopePatch({
    PatchValue<String> name = const PatchValue.unchanged(),
    PatchValue<String> description = const PatchValue.unchanged(),
    PatchValue<String> platformGroup = const PatchValue.unchanged(),
    PatchValue<String> id = const PatchValue.unchanged(),
  }) : name = name,
       description = description,
       platformGroup = platformGroup,
       id = id;

  final PatchValue<String> name;

  final PatchValue<String> description;

  final PatchValue<String> platformGroup;

  final PatchValue<String> id;

  PermissionScopePatch withName(String value) {
    return PermissionScopePatch(
      name: PatchValue.set(value),
      description: this.description,
      platformGroup: this.platformGroup,
      id: this.id,
    );
  }

  PermissionScopePatch withDescription(String value) {
    return PermissionScopePatch(
      name: this.name,
      description: PatchValue.set(value),
      platformGroup: this.platformGroup,
      id: this.id,
    );
  }

  PermissionScopePatch withPlatformGroup(String value) {
    return PermissionScopePatch(
      name: this.name,
      description: this.description,
      platformGroup: PatchValue.set(value),
      id: this.id,
    );
  }

  PermissionScopePatch withId(String value) {
    return PermissionScopePatch(
      name: this.name,
      description: this.description,
      platformGroup: this.platformGroup,
      id: PatchValue.set(value),
    );
  }

  @override
  bool get isEmpty {
    return name.isUnchanged &&
        description.isUnchanged &&
        platformGroup.isUnchanged &&
        id.isUnchanged;
  }

  @override
  bool get isNotEmpty {
    return !isEmpty;
  }

  @override
  Set<String> get changedPaths {
    final paths = <String>{};
    for (final pointer in this.name.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? PermissionScope.namePointer
            : '${PermissionScope.namePointer}$pointer',
      );
    }
    for (final pointer in this.description.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? PermissionScope.descriptionPointer
            : '${PermissionScope.descriptionPointer}$pointer',
      );
    }
    for (final pointer in this.platformGroup.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? PermissionScope.platformGroupPointer
            : '${PermissionScope.platformGroupPointer}$pointer',
      );
    }
    for (final pointer in this.id.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? PermissionScope.idPointer
            : '${PermissionScope.idPointer}$pointer',
      );
    }
    return paths;
  }

  @override
  PermissionScope apply(covariant PermissionScope target) {
    if (isEmpty) return target;
    return target.copyWith(
      name: this.name.isUnchanged ? target.name : this.name.valueOrNull,
      description: this.description.isUnchanged
          ? target.description
          : this.description.valueOrNull,
      platformGroup: this.platformGroup.isUnchanged
          ? target.platformGroup
          : this.platformGroup.valueOrNull,
      id: this.id.isUnchanged ? target.id : this.id.valueOrNull,
    );
  }

  @override
  PermissionScopePatch compose(ZorphyPatch<PermissionScope> next) {
    if (next.isEmpty) return this;
    if (next is! PermissionScopePatch) {
      throw ArgumentError.value(
        next,
        'next',
        'PermissionScopePatch cannot compose ${next.runtimeType}',
      );
    }
    if (isEmpty) return next;
    return PermissionScopePatch(
      name: next.name.isUnchanged ? this.name : next.name,
      description: next.description.isUnchanged
          ? this.description
          : next.description,
      platformGroup: next.platformGroup.isUnchanged
          ? this.platformGroup
          : next.platformGroup,
      id: next.id.isUnchanged ? this.id : next.id,
    );
  }

  @override
  PermissionScopePatch invert(PermissionScope before) {
    return PermissionScopePatch(
      name: this.name.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.name),
      description: this.description.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.description),
      platformGroup: this.platformGroup.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.platformGroup),
      id: this.id.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.id),
    );
  }

  @override
  Map<String, Object?> toWire() {
    final wire = <String, Object?>{};
    if (this.name.isSet) wire['name'] = this.name.valueOrNull;
    if (this.description.isSet)
      wire['description'] = this.description.valueOrNull;
    if (this.platformGroup.isSet)
      wire['platformGroup'] = this.platformGroup.valueOrNull;
    if (this.id.isSet) wire['id'] = this.id.valueOrNull;
    return wire;
  }

  Map<String, Object?> toEnvelope({Object? principalKey}) {
    return <String, Object?>{
      'entityType': 'PermissionScope',
      'patchKind': 'PermissionScope',
      'principalKey': principalKey,
      'ops': toWire(),
    };
  }

  static PermissionScopePatch diff(
    PermissionScope previous,
    PermissionScope next,
  ) {
    if (identical(previous, next)) return PermissionScopePatch();
    final patch_name = previous.name != next.name
        ? PatchValue<String>.set(next.name)
        : const PatchValue<String>.unchanged();
    final patch_description = previous.description != next.description
        ? PatchValue<String>.set(next.description)
        : const PatchValue<String>.unchanged();
    final patch_platformGroup = previous.platformGroup != next.platformGroup
        ? PatchValue<String>.set(next.platformGroup)
        : const PatchValue<String>.unchanged();
    final patch_id = previous.id != next.id
        ? PatchValue<String>.set(next.id)
        : const PatchValue<String>.unchanged();
    return PermissionScopePatch(
      name: patch_name,
      description: patch_description,
      platformGroup: patch_platformGroup,
      id: patch_id,
    );
  }

  static ZorphyBoundaryResult<PermissionScopePatch> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
    int depth = 0,
    int maxDepth = 64,
  }) {
    final violations = <FieldViolation>[];
    final ops = ZorphyPatchWire.opsOf(raw, '', violations);
    final prefix = ZorphyPatchWire.opsPathOf(raw);
    PatchValue<String>? nameValue;
    if (ops != null && ops.containsKey('name')) {
      final Object? rawValue = ZorphyPatchWire.fieldValue(
        ops['name'],
        '$prefix/name',
        violations,
      );
      nameValue = (() {
        final nameDecoded = ZorphyPatchWire.as<String>(
          rawValue,
          '$prefix/name',
          violations,
        );
        return nameDecoded == null ? null : PatchValue<String>.set(nameDecoded);
      })();
    }
    PatchValue<String>? descriptionValue;
    if (ops != null && ops.containsKey('description')) {
      final Object? rawValue = ZorphyPatchWire.fieldValue(
        ops['description'],
        '$prefix/description',
        violations,
      );
      descriptionValue = (() {
        final descriptionDecoded = ZorphyPatchWire.as<String>(
          rawValue,
          '$prefix/description',
          violations,
        );
        return descriptionDecoded == null
            ? null
            : PatchValue<String>.set(descriptionDecoded);
      })();
    }
    PatchValue<String>? platformGroupValue;
    if (ops != null && ops.containsKey('platformGroup')) {
      final Object? rawValue = ZorphyPatchWire.fieldValue(
        ops['platformGroup'],
        '$prefix/platformGroup',
        violations,
      );
      platformGroupValue = (() {
        final platformGroupDecoded = ZorphyPatchWire.as<String>(
          rawValue,
          '$prefix/platformGroup',
          violations,
        );
        return platformGroupDecoded == null
            ? null
            : PatchValue<String>.set(platformGroupDecoded);
      })();
    }
    PatchValue<String>? idValue;
    if (ops != null && ops.containsKey('id')) {
      final Object? rawValue = ZorphyPatchWire.fieldValue(
        ops['id'],
        '$prefix/id',
        violations,
      );
      idValue = (() {
        final idDecoded = ZorphyPatchWire.as<String>(
          rawValue,
          '$prefix/id',
          violations,
        );
        return idDecoded == null ? null : PatchValue<String>.set(idDecoded);
      })();
    }
    if (violations.isNotEmpty) {
      return BoundaryErr<PermissionScopePatch>(
        targetType: 'PermissionScopePatch',
        violations: violations,
      );
    }
    return BoundaryOk<PermissionScopePatch>(
      PermissionScopePatch(
        name: nameValue ?? const PatchValue<String>.unchanged(),
        description: descriptionValue ?? const PatchValue<String>.unchanged(),
        platformGroup:
            platformGroupValue ?? const PatchValue<String>.unchanged(),
        id: idValue ?? const PatchValue<String>.unchanged(),
      ),
    );
  }
}

class PermissionScopeMockData {
  PermissionScopeMockData._();

  static PermissionScope single({int seed = 0, int depth = 0}) {
    return PermissionScope.fromTrusted(
      name: 'name-${seed}',
      description: 'description-${seed}',
      platformGroup: 'platformgroup-${seed}',
      id: 'id-${seed}',
    );
  }

  static PermissionScope? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<PermissionScope> list({int count = 10}) {
    return List<PermissionScope>.generate(
      count,
      (index) => single(seed: index),
    );
  }

  static PermissionScopePatch samplePatch() {
    var patch = PermissionScopePatch();
    patch = patch.withName('name-${0}');
    patch = patch.withDescription('description-${0}');
    patch = patch.withPlatformGroup('platformgroup-${0}');
    patch = patch.withId('id-${0}');
    return patch;
  }
}

class PermissionScopeWireFixtures {
  PermissionScopeWireFixtures._();

  static Map<String, Object?> validMap({int seed = 0}) {
    return PermissionScopeMockData.single(seed: seed).toWire();
  }

  static List<Map<String, Object?>> corruptMaps() {
    final base = validMap();
    final maps = <Map<String, Object?>>[];
    maps.add(Map<String, Object?>.of(base)..remove('name'));
    maps.add(Map<String, Object?>.of(base)..['name'] = 12345);
    maps.add(Map<String, Object?>.of(base)..remove('description'));
    maps.add(Map<String, Object?>.of(base)..['description'] = 12345);
    maps.add(Map<String, Object?>.of(base)..remove('platformGroup'));
    maps.add(Map<String, Object?>.of(base)..['platformGroup'] = 12345);
    maps.add(Map<String, Object?>.of(base)..remove('id'));
    maps.add(Map<String, Object?>.of(base)..['id'] = 12345);
    return maps;
  }
}

String _boundaryDescribe(Object? value) {
  if (value == null) {
    return 'null';
  }
  final text = value.toString();
  final clipped = text.length > 60 ? '${text.substring(0, 60)}…' : text;
  return '${value.runtimeType} ("$clipped")';
}

T? _boundaryAs<T>(Object? value, String path, List<FieldViolation> violations) {
  if (value is T) {
    return value;
  }
  violations.add(
    FieldViolation(
      path: path,
      expected: '$T',
      actual: _boundaryDescribe(value),
    ),
  );
  return null;
}

/// Typed lenses over [PermissionScope] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `PermissionScope.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class PermissionScopeLenses {
  const PermissionScopeLenses();

  ZorphyLens<PermissionScope, String> get name =>
      const ZorphyLens<PermissionScope, String>(
        path: PermissionScope.namePointer,
        get: _getName,
        set: _setName,
      );

  static String _getName(PermissionScope root) => root.name;

  static PermissionScope _setName(PermissionScope root, String value) =>
      root.copyWith(name: value);

  ZorphyLens<PermissionScope, String> get description =>
      const ZorphyLens<PermissionScope, String>(
        path: PermissionScope.descriptionPointer,
        get: _getDescription,
        set: _setDescription,
      );

  static String _getDescription(PermissionScope root) => root.description;

  static PermissionScope _setDescription(PermissionScope root, String value) =>
      root.copyWith(description: value);

  ZorphyLens<PermissionScope, String> get platformGroup =>
      const ZorphyLens<PermissionScope, String>(
        path: PermissionScope.platformGroupPointer,
        get: _getPlatformGroup,
        set: _setPlatformGroup,
      );

  static String _getPlatformGroup(PermissionScope root) => root.platformGroup;

  static PermissionScope _setPlatformGroup(
    PermissionScope root,
    String value,
  ) => root.copyWith(platformGroup: value);

  ZorphyLens<PermissionScope, String> get id =>
      const ZorphyLens<PermissionScope, String>(
        path: PermissionScope.idPointer,
        get: _getId,
        set: _setId,
      );

  static String _getId(PermissionScope root) => root.id;

  static PermissionScope _setId(PermissionScope root, String value) =>
      root.copyWith(id: value);
}

/// Typed field descriptors over [PermissionScope] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `PermissionScopeFields.all`.
abstract final class PermissionScopeFields {
  static const ZorphyField<PermissionScope, String> name =
      ZorphyField<PermissionScope, String>(
        name: 'name',
        jsonKey: 'name',
        pointer: PermissionScope.namePointer,
        get: _getName,
        set: _setName,
      );

  static const ZorphyField<PermissionScope, String> description =
      ZorphyField<PermissionScope, String>(
        name: 'description',
        jsonKey: 'description',
        pointer: PermissionScope.descriptionPointer,
        get: _getDescription,
        set: _setDescription,
      );

  static const ZorphyField<PermissionScope, String> platformGroup =
      ZorphyField<PermissionScope, String>(
        name: 'platformGroup',
        jsonKey: 'platformGroup',
        pointer: PermissionScope.platformGroupPointer,
        get: _getPlatformGroup,
        set: _setPlatformGroup,
      );

  static const ZorphyField<PermissionScope, String> id =
      ZorphyField<PermissionScope, String>(
        name: 'id',
        jsonKey: 'id',
        pointer: PermissionScope.idPointer,
        get: _getId,
        set: _setId,
      );

  static final List<ZorphyField<PermissionScope, Object?>> all =
      List.unmodifiable([
        name.asObject,
        description.asObject,
        platformGroup.asObject,
        id.asObject,
      ]);

  static String _getName(PermissionScope root) => root.name;

  static PermissionScope _setName(PermissionScope root, String value) =>
      root.copyWith(name: value);

  static String _getDescription(PermissionScope root) => root.description;

  static PermissionScope _setDescription(PermissionScope root, String value) =>
      root.copyWith(description: value);

  static String _getPlatformGroup(PermissionScope root) => root.platformGroup;

  static PermissionScope _setPlatformGroup(
    PermissionScope root,
    String value,
  ) => root.copyWith(platformGroup: value);

  static String _getId(PermissionScope root) => root.id;

  static PermissionScope _setId(PermissionScope root, String value) =>
      root.copyWith(id: value);
}

/// The reflection-free descriptor for [PermissionScope] (issue #251).
final class _PermissionScopeDescriptor
    implements
        ZorphySingleKeyDescriptor<PermissionScope>,
        ZorphyPatchWireDecodable<PermissionScope>,
        ZorphyKeyMapDigestible<PermissionScope>,
        ZorphySingleKeyDigestible<PermissionScope> {
  const _PermissionScopeDescriptor._();

  static final List<ZorphyDescriptorField<PermissionScope, Object?>>
  _descriptorAllFields = [
    (ZorphyDescriptorField<PermissionScope, Object?>(
      'name',
      (entity) => entity.name,
      (entity, value) => entity.copyWith(name: value as String),
    )),
    (ZorphyDescriptorField<PermissionScope, Object?>(
      'description',
      (entity) => entity.description,
      (entity, value) => entity.copyWith(description: value as String),
    )),
    (ZorphyDescriptorField<PermissionScope, Object?>(
      'platformGroup',
      (entity) => entity.platformGroup,
      (entity, value) => entity.copyWith(platformGroup: value as String),
    )),
    (ZorphyDescriptorField<PermissionScope, Object?>(
      'id',
      (entity) => entity.id,
      (entity, value) => entity.copyWith(id: value as String),
    )),
  ];

  static final List<String> _descriptorPointers = [
    PermissionScope.namePointer,
    PermissionScope.descriptionPointer,
    PermissionScope.platformGroupPointer,
    PermissionScope.idPointer,
  ];

  static final List<String> _descriptorWirePointers = [
    PermissionScope.namePointer,
    PermissionScope.descriptionPointer,
    PermissionScope.platformGroupPointer,
    PermissionScope.idPointer,
  ];

  String get typeName {
    return 'PermissionScope';
  }

  int get schemaVersion {
    return 1;
  }

  Map<String, Object?> Function(Map<String, Object?> raw, int fromVersion)?
  get migrateWire {
    return null;
  }

  List<ZorphyDescriptorField<PermissionScope, Object?>> get principalKeyFields {
    return [
      ZorphyDescriptorField<PermissionScope, Object?>(
        'id',
        (entity) => entity.id,
        (entity, value) => entity.copyWith(id: value as String),
      ),
    ];
  }

  ZorphyDescriptorField<PermissionScope, Object?> get principalKeyField {
    return principalKeyFields.single;
  }

  Map<String, Object?> encodeKey(PermissionScope entity) {
    return <String, Object?>{'id': entity.id};
  }

  ZorphyBoundaryResult<void> validateKey(PermissionScope entity) {
    final violations = <FieldViolation>[];
    if (violations.isEmpty) return const BoundaryOk<void>(null);
    return BoundaryErr<void>(
      targetType: 'PermissionScope',
      violations: List<FieldViolation>.unmodifiable(violations),
    );
  }

  String keyDigest(PermissionScope entity) {
    return _keySegment('id', entity.id);
  }

  static String _keySegment(String field, Object? value) {
    final text = value == null ? '' : value.toString();
    final tag = value == null ? '~' : '=';
    return '${field.length}:$field^@$tag${text.length}:$text|';
  }

  String keyDigestOf(Object key) {
    if (key is! String) {
      throw ArgumentError.value(key, 'id', 'expected String');
    }
    return _keySegment('id', key);
  }

  Object? keyComponent(PermissionScope entity, String field) {
    switch (field) {
      case 'id':
        return entity.id;
    }
    return null;
  }

  ZorphyBoundaryResult<String> decodeKey(Map<String, Object?> key) {
    final violations = <FieldViolation>[];
    final c0 = key['id'];
    if (c0 is! String) {
      violations.add(
        FieldViolation(
          path: PermissionScope.idPointer,
          expected: 'String',
          actual: c0 == null ? 'null' : c0.runtimeType.toString(),
          code: c0 == null ? 'missing_principal_key' : 'invalid_principal_key',
        ),
      );
    }
    if (violations.isNotEmpty) {
      return BoundaryErr(
        targetType: 'PermissionScope',
        violations: List<FieldViolation>.unmodifiable(violations),
      );
    }
    return BoundaryOk(c0 as String);
  }

  List<ZorphyDescriptorField<PermissionScope, Object?>> get fields {
    return [
      ZorphyDescriptorField<PermissionScope, Object?>(
        'name',
        (entity) => entity.name,
        (entity, value) => entity.copyWith(name: value as String),
      ),
      ZorphyDescriptorField<PermissionScope, Object?>(
        'description',
        (entity) => entity.description,
        (entity, value) => entity.copyWith(description: value as String),
      ),
      ZorphyDescriptorField<PermissionScope, Object?>(
        'platformGroup',
        (entity) => entity.platformGroup,
        (entity, value) => entity.copyWith(platformGroup: value as String),
      ),
      ZorphyDescriptorField<PermissionScope, Object?>(
        'id',
        (entity) => entity.id,
        (entity, value) => entity.copyWith(id: value as String),
      ),
    ];
  }

  List<ZorphyIndex<PermissionScope>> get indexes {
    return const <ZorphyIndex<PermissionScope>>[];
  }

  ZorphyPatch<PermissionScope> diff(
    PermissionScope previous,
    PermissionScope next,
  ) {
    return PermissionScopePatch.diff(previous, next);
  }

  PermissionScope applyPatch(
    PermissionScope entity,
    ZorphyPatch<PermissionScope> patch,
  ) {
    return patch.apply(entity);
  }

  Map<String, Object?> toWire(PermissionScope entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<PermissionScope> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return PermissionScope.fromWire(raw, mode: mode);
  }

  ZorphyBoundaryResult<ZorphyPatch<PermissionScope>> patchFromWire(
    Map<String, Object?> raw,
  ) {
    return PermissionScopePatch.fromWire(raw)
        .fold<ZorphyBoundaryResult<ZorphyPatch<PermissionScope>>>(
          (value) => BoundaryOk<ZorphyPatch<PermissionScope>>(value),
          (error) => BoundaryErr<ZorphyPatch<PermissionScope>>(
            targetType: error.targetType,
            violations: error.violations,
          ),
        );
  }

  ZorphyBoundaryResult<String> keyDigestFromMap(Map<String, Object?> key) {
    final decoded = decodeKey(key);
    return decoded.fold<ZorphyBoundaryResult<String>>(
      (value) => BoundaryOk<String>(_keySegment('id', value)),
      (error) => BoundaryErr<String>(
        targetType: error.targetType,
        violations: error.violations,
      ),
    );
  }

  Object principalKeyOf(PermissionScope entity) {
    return entity.id;
  }

  ZorphyDescriptorField<PermissionScope, Object?>? fieldByPath(
    String jsonPointer,
  ) {
    return _descriptorByPointer(jsonPointer);
  }

  Set<String> conflictingPaths(
    ZorphyPatch<PermissionScope> a,
    ZorphyPatch<PermissionScope> b,
  ) {
    return a.conflictingPaths(b);
  }

  ZorphyPatch<PermissionScope> composePatches(
    ZorphyPatch<PermissionScope> base,
    ZorphyPatch<PermissionScope> next,
  ) {
    return base.compose(next);
  }

  static ZorphyDescriptorField<PermissionScope, Object?>? _descriptorByPointer(
    String pointer,
  ) {
    final trimmed = pointer.startsWith('/') ? pointer.substring(1) : pointer;
    final tokens = trimmed
        .split('/')
        .map((t) => t.replaceAll('~1', '/').replaceAll('~0', '~'))
        .toList();
    final canonical = '/${tokens.join('/')}';
    for (var i = 0; i < _descriptorAllFields.length; i++) {
      if (_descriptorPointers[i] == canonical ||
          _descriptorWirePointers[i] == canonical) {
        return _descriptorAllFields[i];
      }
    }
    return null;
  }
}
