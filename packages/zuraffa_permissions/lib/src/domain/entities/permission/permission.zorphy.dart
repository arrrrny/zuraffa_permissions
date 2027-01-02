// dart format width=80
part of 'permission.dart';

// ignore_for_file: type=lint
final class Permission
    implements ZorphyEntityBase<String>, ZorphyBoundedWireEncodable {
  const Permission.fromTrusted({
    required this.id,
    required this.name,
    required this.description,
    required this.scopeId,
  });

  final String id;

  final String name;

  final String description;

  final String scopeId;

  static const PermissionLenses lenses = PermissionLenses();

  static const ZorphySingleKeyDescriptor<Permission> descriptor =
      _PermissionDescriptor._();

  static const String idPointer = '/id';

  static const String namePointer = '/name';

  static const String descriptionPointer = '/description';

  static const String scopeIdPointer = '/scopeId';

  PermissionCopyWith get copyWith => _PermissionCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Permission &&
        this.id == other.id &&
        this.name == other.name &&
        this.description == other.description &&
        this.scopeId == other.scopeId;
  }

  @override
  int get hashCode => Object.hashAll([id, name, description, scopeId]);

  @override
  String toString() =>
      'Permission(id: ${id}, name: ${name}, description: ${description}, scopeId: ${scopeId})';

  String get principalKey => id;

  static ZorphyBoundaryResult<Permission> fromWire(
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
      return BoundaryErr<Permission>(
        targetType: 'Permission',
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
        if (!<String>{'id', 'name', 'description', 'scopeId'}.contains(key)) {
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
    final Object? raw_id = rawMap['id'];
    final String? _id = _boundaryAs<String>(raw_id, idPointer, violations);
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
    final Object? raw_scopeId = rawMap['scopeId'];
    final String? _scopeId = _boundaryAs<String>(
      raw_scopeId,
      scopeIdPointer,
      violations,
    );
    if (violations.isNotEmpty) {
      return BoundaryErr<Permission>(
        targetType: 'Permission',
        violations: violations,
      );
    }
    return BoundaryOk<Permission>(
      Permission.fromTrusted(
        id: _id!,
        name: _name!,
        description: _description!,
        scopeId: _scopeId!,
      ),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding Permission',
      );
    }
    final map = <String, Object?>{};
    map['id'] = this.id;
    map['name'] = this.name;
    map['description'] = this.description;
    map['scopeId'] = this.scopeId;
    return map;
  }

  static ZorphyBoundaryResult<Permission> fromJson(Map<String, dynamic> json) {
    return Permission.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [Permission].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<Permission, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      idPointer => ZorphyLens<Permission, Object?>(
        path: idPointer,
        get: (root) => root.id,
        set: (root, value) => root.copyWith(id: value as String),
      ),
      namePointer => ZorphyLens<Permission, Object?>(
        path: namePointer,
        get: (root) => root.name,
        set: (root, value) => root.copyWith(name: value as String),
      ),
      descriptionPointer => ZorphyLens<Permission, Object?>(
        path: descriptionPointer,
        get: (root) => root.description,
        set: (root, value) => root.copyWith(description: value as String),
      ),
      scopeIdPointer => ZorphyLens<Permission, Object?>(
        path: scopeIdPointer,
        get: (root) => root.scopeId,
        set: (root, value) => root.copyWith(scopeId: value as String),
      ),
      _ => null,
    };
  }
}

abstract interface class PermissionCopyWith {
  Permission call({
    String? id,
    String? name,
    String? description,
    String? scopeId,
  });
}

final class _PermissionCopyWith implements PermissionCopyWith {
  const _PermissionCopyWith(this._value);

  final Permission _value;

  @override
  Permission call({
    Object? id,
    Object? name,
    Object? description,
    Object? scopeId,
  }) {
    _value;
    return Permission.fromTrusted(
      id: id == null ? _value.id : id as String,
      name: name == null ? _value.name : name as String,
      description: description == null
          ? _value.description
          : description as String,
      scopeId: scopeId == null ? _value.scopeId : scopeId as String,
    );
  }
}

final class PermissionPatch implements ZorphyPatch<Permission> {
  PermissionPatch({
    PatchValue<String> id = const PatchValue.unchanged(),
    PatchValue<String> name = const PatchValue.unchanged(),
    PatchValue<String> description = const PatchValue.unchanged(),
    PatchValue<String> scopeId = const PatchValue.unchanged(),
  }) : id = id,
       name = name,
       description = description,
       scopeId = scopeId;

  final PatchValue<String> id;

  final PatchValue<String> name;

  final PatchValue<String> description;

  final PatchValue<String> scopeId;

  PermissionPatch withId(String value) {
    return PermissionPatch(
      id: PatchValue.set(value),
      name: this.name,
      description: this.description,
      scopeId: this.scopeId,
    );
  }

  PermissionPatch withName(String value) {
    return PermissionPatch(
      id: this.id,
      name: PatchValue.set(value),
      description: this.description,
      scopeId: this.scopeId,
    );
  }

  PermissionPatch withDescription(String value) {
    return PermissionPatch(
      id: this.id,
      name: this.name,
      description: PatchValue.set(value),
      scopeId: this.scopeId,
    );
  }

  PermissionPatch withScopeId(String value) {
    return PermissionPatch(
      id: this.id,
      name: this.name,
      description: this.description,
      scopeId: PatchValue.set(value),
    );
  }

  @override
  bool get isEmpty {
    return id.isUnchanged &&
        name.isUnchanged &&
        description.isUnchanged &&
        scopeId.isUnchanged;
  }

  @override
  bool get isNotEmpty {
    return !isEmpty;
  }

  @override
  Set<String> get changedPaths {
    final paths = <String>{};
    for (final pointer in this.id.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? Permission.idPointer
            : '${Permission.idPointer}$pointer',
      );
    }
    for (final pointer in this.name.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? Permission.namePointer
            : '${Permission.namePointer}$pointer',
      );
    }
    for (final pointer in this.description.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? Permission.descriptionPointer
            : '${Permission.descriptionPointer}$pointer',
      );
    }
    for (final pointer in this.scopeId.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? Permission.scopeIdPointer
            : '${Permission.scopeIdPointer}$pointer',
      );
    }
    return paths;
  }

  @override
  Permission apply(covariant Permission target) {
    if (isEmpty) return target;
    return target.copyWith(
      id: this.id.isUnchanged ? target.id : this.id.valueOrNull,
      name: this.name.isUnchanged ? target.name : this.name.valueOrNull,
      description: this.description.isUnchanged
          ? target.description
          : this.description.valueOrNull,
      scopeId: this.scopeId.isUnchanged
          ? target.scopeId
          : this.scopeId.valueOrNull,
    );
  }

  @override
  PermissionPatch compose(ZorphyPatch<Permission> next) {
    if (next.isEmpty) return this;
    if (next is! PermissionPatch) {
      throw ArgumentError.value(
        next,
        'next',
        'PermissionPatch cannot compose ${next.runtimeType}',
      );
    }
    if (isEmpty) return next;
    return PermissionPatch(
      id: next.id.isUnchanged ? this.id : next.id,
      name: next.name.isUnchanged ? this.name : next.name,
      description: next.description.isUnchanged
          ? this.description
          : next.description,
      scopeId: next.scopeId.isUnchanged ? this.scopeId : next.scopeId,
    );
  }

  @override
  PermissionPatch invert(Permission before) {
    return PermissionPatch(
      id: this.id.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.id),
      name: this.name.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.name),
      description: this.description.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.description),
      scopeId: this.scopeId.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.scopeId),
    );
  }

  @override
  Map<String, Object?> toWire() {
    final wire = <String, Object?>{};
    if (this.id.isSet) wire['id'] = this.id.valueOrNull;
    if (this.name.isSet) wire['name'] = this.name.valueOrNull;
    if (this.description.isSet)
      wire['description'] = this.description.valueOrNull;
    if (this.scopeId.isSet) wire['scopeId'] = this.scopeId.valueOrNull;
    return wire;
  }

  Map<String, Object?> toEnvelope({Object? principalKey}) {
    return <String, Object?>{
      'entityType': 'Permission',
      'patchKind': 'Permission',
      'principalKey': principalKey,
      'ops': toWire(),
    };
  }

  static PermissionPatch diff(Permission previous, Permission next) {
    if (identical(previous, next)) return PermissionPatch();
    final patch_id = previous.id != next.id
        ? PatchValue<String>.set(next.id)
        : const PatchValue<String>.unchanged();
    final patch_name = previous.name != next.name
        ? PatchValue<String>.set(next.name)
        : const PatchValue<String>.unchanged();
    final patch_description = previous.description != next.description
        ? PatchValue<String>.set(next.description)
        : const PatchValue<String>.unchanged();
    final patch_scopeId = previous.scopeId != next.scopeId
        ? PatchValue<String>.set(next.scopeId)
        : const PatchValue<String>.unchanged();
    return PermissionPatch(
      id: patch_id,
      name: patch_name,
      description: patch_description,
      scopeId: patch_scopeId,
    );
  }

  static ZorphyBoundaryResult<PermissionPatch> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
    int depth = 0,
    int maxDepth = 64,
  }) {
    final violations = <FieldViolation>[];
    final ops = ZorphyPatchWire.opsOf(raw, '', violations);
    final prefix = ZorphyPatchWire.opsPathOf(raw);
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
    PatchValue<String>? scopeIdValue;
    if (ops != null && ops.containsKey('scopeId')) {
      final Object? rawValue = ZorphyPatchWire.fieldValue(
        ops['scopeId'],
        '$prefix/scopeId',
        violations,
      );
      scopeIdValue = (() {
        final scopeIdDecoded = ZorphyPatchWire.as<String>(
          rawValue,
          '$prefix/scopeId',
          violations,
        );
        return scopeIdDecoded == null
            ? null
            : PatchValue<String>.set(scopeIdDecoded);
      })();
    }
    if (violations.isNotEmpty) {
      return BoundaryErr<PermissionPatch>(
        targetType: 'PermissionPatch',
        violations: violations,
      );
    }
    return BoundaryOk<PermissionPatch>(
      PermissionPatch(
        id: idValue ?? const PatchValue<String>.unchanged(),
        name: nameValue ?? const PatchValue<String>.unchanged(),
        description: descriptionValue ?? const PatchValue<String>.unchanged(),
        scopeId: scopeIdValue ?? const PatchValue<String>.unchanged(),
      ),
    );
  }
}

class PermissionMockData {
  PermissionMockData._();

  static Permission single({int seed = 0, int depth = 0}) {
    return Permission.fromTrusted(
      id: 'id-${seed}',
      name: 'name-${seed}',
      description: 'description-${seed}',
      scopeId: 'scopeid-${seed}',
    );
  }

  static Permission? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<Permission> list({int count = 10}) {
    return List<Permission>.generate(count, (index) => single(seed: index));
  }

  static PermissionPatch samplePatch() {
    var patch = PermissionPatch();
    patch = patch.withId('id-${0}');
    patch = patch.withName('name-${0}');
    patch = patch.withDescription('description-${0}');
    patch = patch.withScopeId('scopeid-${0}');
    return patch;
  }
}

class PermissionWireFixtures {
  PermissionWireFixtures._();

  static Map<String, Object?> validMap({int seed = 0}) {
    return PermissionMockData.single(seed: seed).toWire();
  }

  static List<Map<String, Object?>> corruptMaps() {
    final base = validMap();
    final maps = <Map<String, Object?>>[];
    maps.add(Map<String, Object?>.of(base)..remove('id'));
    maps.add(Map<String, Object?>.of(base)..['id'] = 12345);
    maps.add(Map<String, Object?>.of(base)..remove('name'));
    maps.add(Map<String, Object?>.of(base)..['name'] = 12345);
    maps.add(Map<String, Object?>.of(base)..remove('description'));
    maps.add(Map<String, Object?>.of(base)..['description'] = 12345);
    maps.add(Map<String, Object?>.of(base)..remove('scopeId'));
    maps.add(Map<String, Object?>.of(base)..['scopeId'] = 12345);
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

/// Typed lenses over [Permission] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `Permission.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class PermissionLenses {
  const PermissionLenses();

  ZorphyLens<Permission, String> get id => const ZorphyLens<Permission, String>(
    path: Permission.idPointer,
    get: _getId,
    set: _setId,
  );

  static String _getId(Permission root) => root.id;

  static Permission _setId(Permission root, String value) =>
      root.copyWith(id: value);

  ZorphyLens<Permission, String> get name =>
      const ZorphyLens<Permission, String>(
        path: Permission.namePointer,
        get: _getName,
        set: _setName,
      );

  static String _getName(Permission root) => root.name;

  static Permission _setName(Permission root, String value) =>
      root.copyWith(name: value);

  ZorphyLens<Permission, String> get description =>
      const ZorphyLens<Permission, String>(
        path: Permission.descriptionPointer,
        get: _getDescription,
        set: _setDescription,
      );

  static String _getDescription(Permission root) => root.description;

  static Permission _setDescription(Permission root, String value) =>
      root.copyWith(description: value);

  ZorphyLens<Permission, String> get scopeId =>
      const ZorphyLens<Permission, String>(
        path: Permission.scopeIdPointer,
        get: _getScopeId,
        set: _setScopeId,
      );

  static String _getScopeId(Permission root) => root.scopeId;

  static Permission _setScopeId(Permission root, String value) =>
      root.copyWith(scopeId: value);
}

/// Typed field descriptors over [Permission] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `PermissionFields.all`.
abstract final class PermissionFields {
  static const ZorphyField<Permission, String> id =
      ZorphyField<Permission, String>(
        name: 'id',
        jsonKey: 'id',
        pointer: Permission.idPointer,
        get: _getId,
        set: _setId,
      );

  static const ZorphyField<Permission, String> name =
      ZorphyField<Permission, String>(
        name: 'name',
        jsonKey: 'name',
        pointer: Permission.namePointer,
        get: _getName,
        set: _setName,
      );

  static const ZorphyField<Permission, String> description =
      ZorphyField<Permission, String>(
        name: 'description',
        jsonKey: 'description',
        pointer: Permission.descriptionPointer,
        get: _getDescription,
        set: _setDescription,
      );

  static const ZorphyField<Permission, String> scopeId =
      ZorphyField<Permission, String>(
        name: 'scopeId',
        jsonKey: 'scopeId',
        pointer: Permission.scopeIdPointer,
        get: _getScopeId,
        set: _setScopeId,
      );

  static final List<ZorphyField<Permission, Object?>> all = List.unmodifiable([
    id.asObject,
    name.asObject,
    description.asObject,
    scopeId.asObject,
  ]);

  static String _getId(Permission root) => root.id;

  static Permission _setId(Permission root, String value) =>
      root.copyWith(id: value);

  static String _getName(Permission root) => root.name;

  static Permission _setName(Permission root, String value) =>
      root.copyWith(name: value);

  static String _getDescription(Permission root) => root.description;

  static Permission _setDescription(Permission root, String value) =>
      root.copyWith(description: value);

  static String _getScopeId(Permission root) => root.scopeId;

  static Permission _setScopeId(Permission root, String value) =>
      root.copyWith(scopeId: value);
}

/// The reflection-free descriptor for [Permission] (issue #251).
final class _PermissionDescriptor
    implements
        ZorphySingleKeyDescriptor<Permission>,
        ZorphyPatchWireDecodable<Permission>,
        ZorphyKeyMapDigestible<Permission>,
        ZorphySingleKeyDigestible<Permission> {
  const _PermissionDescriptor._();

  static final List<ZorphyDescriptorField<Permission, Object?>>
  _descriptorAllFields = [
    (ZorphyDescriptorField<Permission, Object?>(
      'id',
      (entity) => entity.id,
      (entity, value) => entity.copyWith(id: value as String),
    )),
    (ZorphyDescriptorField<Permission, Object?>(
      'name',
      (entity) => entity.name,
      (entity, value) => entity.copyWith(name: value as String),
    )),
    (ZorphyDescriptorField<Permission, Object?>(
      'description',
      (entity) => entity.description,
      (entity, value) => entity.copyWith(description: value as String),
    )),
    (ZorphyDescriptorField<Permission, Object?>(
      'scopeId',
      (entity) => entity.scopeId,
      (entity, value) => entity.copyWith(scopeId: value as String),
    )),
  ];

  static final List<String> _descriptorPointers = [
    Permission.idPointer,
    Permission.namePointer,
    Permission.descriptionPointer,
    Permission.scopeIdPointer,
  ];

  static final List<String> _descriptorWirePointers = [
    Permission.idPointer,
    Permission.namePointer,
    Permission.descriptionPointer,
    Permission.scopeIdPointer,
  ];

  String get typeName {
    return 'Permission';
  }

  int get schemaVersion {
    return 1;
  }

  Map<String, Object?> Function(Map<String, Object?> raw, int fromVersion)?
  get migrateWire {
    return null;
  }

  List<ZorphyDescriptorField<Permission, Object?>> get principalKeyFields {
    return [
      ZorphyDescriptorField<Permission, Object?>(
        'id',
        (entity) => entity.id,
        (entity, value) => entity.copyWith(id: value as String),
      ),
    ];
  }

  ZorphyDescriptorField<Permission, Object?> get principalKeyField {
    return principalKeyFields.single;
  }

  Map<String, Object?> encodeKey(Permission entity) {
    return <String, Object?>{'id': entity.id};
  }

  ZorphyBoundaryResult<void> validateKey(Permission entity) {
    final violations = <FieldViolation>[];
    if (violations.isEmpty) return const BoundaryOk<void>(null);
    return BoundaryErr<void>(
      targetType: 'Permission',
      violations: List<FieldViolation>.unmodifiable(violations),
    );
  }

  String keyDigest(Permission entity) {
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

  Object? keyComponent(Permission entity, String field) {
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
          path: Permission.idPointer,
          expected: 'String',
          actual: c0 == null ? 'null' : c0.runtimeType.toString(),
          code: c0 == null ? 'missing_principal_key' : 'invalid_principal_key',
        ),
      );
    }
    if (violations.isNotEmpty) {
      return BoundaryErr(
        targetType: 'Permission',
        violations: List<FieldViolation>.unmodifiable(violations),
      );
    }
    return BoundaryOk(c0 as String);
  }

  List<ZorphyDescriptorField<Permission, Object?>> get fields {
    return [
      ZorphyDescriptorField<Permission, Object?>(
        'id',
        (entity) => entity.id,
        (entity, value) => entity.copyWith(id: value as String),
      ),
      ZorphyDescriptorField<Permission, Object?>(
        'name',
        (entity) => entity.name,
        (entity, value) => entity.copyWith(name: value as String),
      ),
      ZorphyDescriptorField<Permission, Object?>(
        'description',
        (entity) => entity.description,
        (entity, value) => entity.copyWith(description: value as String),
      ),
      ZorphyDescriptorField<Permission, Object?>(
        'scopeId',
        (entity) => entity.scopeId,
        (entity, value) => entity.copyWith(scopeId: value as String),
      ),
    ];
  }

  List<ZorphyIndex<Permission>> get indexes {
    return const <ZorphyIndex<Permission>>[];
  }

  ZorphyPatch<Permission> diff(Permission previous, Permission next) {
    return PermissionPatch.diff(previous, next);
  }

  Permission applyPatch(Permission entity, ZorphyPatch<Permission> patch) {
    return patch.apply(entity);
  }

  Map<String, Object?> toWire(Permission entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<Permission> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return Permission.fromWire(raw, mode: mode);
  }

  ZorphyBoundaryResult<ZorphyPatch<Permission>> patchFromWire(
    Map<String, Object?> raw,
  ) {
    return PermissionPatch.fromWire(raw)
        .fold<ZorphyBoundaryResult<ZorphyPatch<Permission>>>(
          (value) => BoundaryOk<ZorphyPatch<Permission>>(value),
          (error) => BoundaryErr<ZorphyPatch<Permission>>(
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

  Object principalKeyOf(Permission entity) {
    return entity.id;
  }

  ZorphyDescriptorField<Permission, Object?>? fieldByPath(String jsonPointer) {
    return _descriptorByPointer(jsonPointer);
  }

  Set<String> conflictingPaths(
    ZorphyPatch<Permission> a,
    ZorphyPatch<Permission> b,
  ) {
    return a.conflictingPaths(b);
  }

  ZorphyPatch<Permission> composePatches(
    ZorphyPatch<Permission> base,
    ZorphyPatch<Permission> next,
  ) {
    return base.compose(next);
  }

  static ZorphyDescriptorField<Permission, Object?>? _descriptorByPointer(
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
