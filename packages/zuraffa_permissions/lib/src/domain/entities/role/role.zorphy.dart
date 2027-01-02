// dart format width=80
part of 'role.dart';

// ignore_for_file: type=lint
final class Role
    implements ZorphyEntityBase<String>, ZorphyBoundedWireEncodable {
  const Role.fromTrusted({
    required this.id,
    required this.name,
    required this.description,
  });

  final String id;

  final String name;

  final String description;

  static const RoleLenses lenses = RoleLenses();

  static const ZorphySingleKeyDescriptor<Role> descriptor = _RoleDescriptor._();

  static const String idPointer = '/id';

  static const String namePointer = '/name';

  static const String descriptionPointer = '/description';

  RoleCopyWith get copyWith => _RoleCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Role &&
        this.id == other.id &&
        this.name == other.name &&
        this.description == other.description;
  }

  @override
  int get hashCode => Object.hashAll([id, name, description]);

  @override
  String toString() =>
      'Role(id: ${id}, name: ${name}, description: ${description})';

  String get principalKey => id;

  static ZorphyBoundaryResult<Role> fromWire(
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
      return BoundaryErr<Role>(
        targetType: 'Role',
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
        if (!<String>{'id', 'name', 'description'}.contains(key)) {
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
    if (violations.isNotEmpty) {
      return BoundaryErr<Role>(targetType: 'Role', violations: violations);
    }
    return BoundaryOk<Role>(
      Role.fromTrusted(id: _id!, name: _name!, description: _description!),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding Role',
      );
    }
    final map = <String, Object?>{};
    map['id'] = this.id;
    map['name'] = this.name;
    map['description'] = this.description;
    return map;
  }

  static ZorphyBoundaryResult<Role> fromJson(Map<String, dynamic> json) {
    return Role.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [Role].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<Role, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      idPointer => ZorphyLens<Role, Object?>(
        path: idPointer,
        get: (root) => root.id,
        set: (root, value) => root.copyWith(id: value as String),
      ),
      namePointer => ZorphyLens<Role, Object?>(
        path: namePointer,
        get: (root) => root.name,
        set: (root, value) => root.copyWith(name: value as String),
      ),
      descriptionPointer => ZorphyLens<Role, Object?>(
        path: descriptionPointer,
        get: (root) => root.description,
        set: (root, value) => root.copyWith(description: value as String),
      ),
      _ => null,
    };
  }
}

abstract interface class RoleCopyWith {
  Role call({String? id, String? name, String? description});
}

final class _RoleCopyWith implements RoleCopyWith {
  const _RoleCopyWith(this._value);

  final Role _value;

  @override
  Role call({Object? id, Object? name, Object? description}) {
    _value;
    return Role.fromTrusted(
      id: id == null ? _value.id : id as String,
      name: name == null ? _value.name : name as String,
      description: description == null
          ? _value.description
          : description as String,
    );
  }
}

final class RolePatch implements ZorphyPatch<Role> {
  RolePatch({
    PatchValue<String> id = const PatchValue.unchanged(),
    PatchValue<String> name = const PatchValue.unchanged(),
    PatchValue<String> description = const PatchValue.unchanged(),
  }) : id = id,
       name = name,
       description = description;

  final PatchValue<String> id;

  final PatchValue<String> name;

  final PatchValue<String> description;

  RolePatch withId(String value) {
    return RolePatch(
      id: PatchValue.set(value),
      name: this.name,
      description: this.description,
    );
  }

  RolePatch withName(String value) {
    return RolePatch(
      id: this.id,
      name: PatchValue.set(value),
      description: this.description,
    );
  }

  RolePatch withDescription(String value) {
    return RolePatch(
      id: this.id,
      name: this.name,
      description: PatchValue.set(value),
    );
  }

  @override
  bool get isEmpty {
    return id.isUnchanged && name.isUnchanged && description.isUnchanged;
  }

  @override
  bool get isNotEmpty {
    return !isEmpty;
  }

  @override
  Set<String> get changedPaths {
    final paths = <String>{};
    for (final pointer in this.id.changedPaths) {
      paths.add(pointer.isEmpty ? Role.idPointer : '${Role.idPointer}$pointer');
    }
    for (final pointer in this.name.changedPaths) {
      paths.add(
        pointer.isEmpty ? Role.namePointer : '${Role.namePointer}$pointer',
      );
    }
    for (final pointer in this.description.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? Role.descriptionPointer
            : '${Role.descriptionPointer}$pointer',
      );
    }
    return paths;
  }

  @override
  Role apply(covariant Role target) {
    if (isEmpty) return target;
    return target.copyWith(
      id: this.id.isUnchanged ? target.id : this.id.valueOrNull,
      name: this.name.isUnchanged ? target.name : this.name.valueOrNull,
      description: this.description.isUnchanged
          ? target.description
          : this.description.valueOrNull,
    );
  }

  @override
  RolePatch compose(ZorphyPatch<Role> next) {
    if (next.isEmpty) return this;
    if (next is! RolePatch) {
      throw ArgumentError.value(
        next,
        'next',
        'RolePatch cannot compose ${next.runtimeType}',
      );
    }
    if (isEmpty) return next;
    return RolePatch(
      id: next.id.isUnchanged ? this.id : next.id,
      name: next.name.isUnchanged ? this.name : next.name,
      description: next.description.isUnchanged
          ? this.description
          : next.description,
    );
  }

  @override
  RolePatch invert(Role before) {
    return RolePatch(
      id: this.id.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.id),
      name: this.name.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.name),
      description: this.description.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.description),
    );
  }

  @override
  Map<String, Object?> toWire() {
    final wire = <String, Object?>{};
    if (this.id.isSet) wire['id'] = this.id.valueOrNull;
    if (this.name.isSet) wire['name'] = this.name.valueOrNull;
    if (this.description.isSet)
      wire['description'] = this.description.valueOrNull;
    return wire;
  }

  Map<String, Object?> toEnvelope({Object? principalKey}) {
    return <String, Object?>{
      'entityType': 'Role',
      'patchKind': 'Role',
      'principalKey': principalKey,
      'ops': toWire(),
    };
  }

  static RolePatch diff(Role previous, Role next) {
    if (identical(previous, next)) return RolePatch();
    final patch_id = previous.id != next.id
        ? PatchValue<String>.set(next.id)
        : const PatchValue<String>.unchanged();
    final patch_name = previous.name != next.name
        ? PatchValue<String>.set(next.name)
        : const PatchValue<String>.unchanged();
    final patch_description = previous.description != next.description
        ? PatchValue<String>.set(next.description)
        : const PatchValue<String>.unchanged();
    return RolePatch(
      id: patch_id,
      name: patch_name,
      description: patch_description,
    );
  }

  static ZorphyBoundaryResult<RolePatch> fromWire(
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
    if (violations.isNotEmpty) {
      return BoundaryErr<RolePatch>(
        targetType: 'RolePatch',
        violations: violations,
      );
    }
    return BoundaryOk<RolePatch>(
      RolePatch(
        id: idValue ?? const PatchValue<String>.unchanged(),
        name: nameValue ?? const PatchValue<String>.unchanged(),
        description: descriptionValue ?? const PatchValue<String>.unchanged(),
      ),
    );
  }
}

class RoleMockData {
  RoleMockData._();

  static Role single({int seed = 0, int depth = 0}) {
    return Role.fromTrusted(
      id: 'id-${seed}',
      name: 'name-${seed}',
      description: 'description-${seed}',
    );
  }

  static Role? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<Role> list({int count = 10}) {
    return List<Role>.generate(count, (index) => single(seed: index));
  }

  static RolePatch samplePatch() {
    var patch = RolePatch();
    patch = patch.withId('id-${0}');
    patch = patch.withName('name-${0}');
    patch = patch.withDescription('description-${0}');
    return patch;
  }
}

class RoleWireFixtures {
  RoleWireFixtures._();

  static Map<String, Object?> validMap({int seed = 0}) {
    return RoleMockData.single(seed: seed).toWire();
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

/// Typed lenses over [Role] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `Role.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class RoleLenses {
  const RoleLenses();

  ZorphyLens<Role, String> get id => const ZorphyLens<Role, String>(
    path: Role.idPointer,
    get: _getId,
    set: _setId,
  );

  static String _getId(Role root) => root.id;

  static Role _setId(Role root, String value) => root.copyWith(id: value);

  ZorphyLens<Role, String> get name => const ZorphyLens<Role, String>(
    path: Role.namePointer,
    get: _getName,
    set: _setName,
  );

  static String _getName(Role root) => root.name;

  static Role _setName(Role root, String value) => root.copyWith(name: value);

  ZorphyLens<Role, String> get description => const ZorphyLens<Role, String>(
    path: Role.descriptionPointer,
    get: _getDescription,
    set: _setDescription,
  );

  static String _getDescription(Role root) => root.description;

  static Role _setDescription(Role root, String value) =>
      root.copyWith(description: value);
}

/// Typed field descriptors over [Role] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `RoleFields.all`.
abstract final class RoleFields {
  static const ZorphyField<Role, String> id = ZorphyField<Role, String>(
    name: 'id',
    jsonKey: 'id',
    pointer: Role.idPointer,
    get: _getId,
    set: _setId,
  );

  static const ZorphyField<Role, String> name = ZorphyField<Role, String>(
    name: 'name',
    jsonKey: 'name',
    pointer: Role.namePointer,
    get: _getName,
    set: _setName,
  );

  static const ZorphyField<Role, String> description =
      ZorphyField<Role, String>(
        name: 'description',
        jsonKey: 'description',
        pointer: Role.descriptionPointer,
        get: _getDescription,
        set: _setDescription,
      );

  static final List<ZorphyField<Role, Object?>> all = List.unmodifiable([
    id.asObject,
    name.asObject,
    description.asObject,
  ]);

  static String _getId(Role root) => root.id;

  static Role _setId(Role root, String value) => root.copyWith(id: value);

  static String _getName(Role root) => root.name;

  static Role _setName(Role root, String value) => root.copyWith(name: value);

  static String _getDescription(Role root) => root.description;

  static Role _setDescription(Role root, String value) =>
      root.copyWith(description: value);
}

/// The reflection-free descriptor for [Role] (issue #251).
final class _RoleDescriptor
    implements
        ZorphySingleKeyDescriptor<Role>,
        ZorphyPatchWireDecodable<Role>,
        ZorphyKeyMapDigestible<Role>,
        ZorphySingleKeyDigestible<Role> {
  const _RoleDescriptor._();

  static final List<ZorphyDescriptorField<Role, Object?>> _descriptorAllFields =
      [
        (ZorphyDescriptorField<Role, Object?>(
          'id',
          (entity) => entity.id,
          (entity, value) => entity.copyWith(id: value as String),
        )),
        (ZorphyDescriptorField<Role, Object?>(
          'name',
          (entity) => entity.name,
          (entity, value) => entity.copyWith(name: value as String),
        )),
        (ZorphyDescriptorField<Role, Object?>(
          'description',
          (entity) => entity.description,
          (entity, value) => entity.copyWith(description: value as String),
        )),
      ];

  static final List<String> _descriptorPointers = [
    Role.idPointer,
    Role.namePointer,
    Role.descriptionPointer,
  ];

  static final List<String> _descriptorWirePointers = [
    Role.idPointer,
    Role.namePointer,
    Role.descriptionPointer,
  ];

  String get typeName {
    return 'Role';
  }

  int get schemaVersion {
    return 1;
  }

  Map<String, Object?> Function(Map<String, Object?> raw, int fromVersion)?
  get migrateWire {
    return null;
  }

  List<ZorphyDescriptorField<Role, Object?>> get principalKeyFields {
    return [
      ZorphyDescriptorField<Role, Object?>(
        'id',
        (entity) => entity.id,
        (entity, value) => entity.copyWith(id: value as String),
      ),
    ];
  }

  ZorphyDescriptorField<Role, Object?> get principalKeyField {
    return principalKeyFields.single;
  }

  Map<String, Object?> encodeKey(Role entity) {
    return <String, Object?>{'id': entity.id};
  }

  ZorphyBoundaryResult<void> validateKey(Role entity) {
    final violations = <FieldViolation>[];
    if (violations.isEmpty) return const BoundaryOk<void>(null);
    return BoundaryErr<void>(
      targetType: 'Role',
      violations: List<FieldViolation>.unmodifiable(violations),
    );
  }

  String keyDigest(Role entity) {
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

  Object? keyComponent(Role entity, String field) {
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
          path: Role.idPointer,
          expected: 'String',
          actual: c0 == null ? 'null' : c0.runtimeType.toString(),
          code: c0 == null ? 'missing_principal_key' : 'invalid_principal_key',
        ),
      );
    }
    if (violations.isNotEmpty) {
      return BoundaryErr(
        targetType: 'Role',
        violations: List<FieldViolation>.unmodifiable(violations),
      );
    }
    return BoundaryOk(c0 as String);
  }

  List<ZorphyDescriptorField<Role, Object?>> get fields {
    return [
      ZorphyDescriptorField<Role, Object?>(
        'id',
        (entity) => entity.id,
        (entity, value) => entity.copyWith(id: value as String),
      ),
      ZorphyDescriptorField<Role, Object?>(
        'name',
        (entity) => entity.name,
        (entity, value) => entity.copyWith(name: value as String),
      ),
      ZorphyDescriptorField<Role, Object?>(
        'description',
        (entity) => entity.description,
        (entity, value) => entity.copyWith(description: value as String),
      ),
    ];
  }

  List<ZorphyIndex<Role>> get indexes {
    return const <ZorphyIndex<Role>>[];
  }

  ZorphyPatch<Role> diff(Role previous, Role next) {
    return RolePatch.diff(previous, next);
  }

  Role applyPatch(Role entity, ZorphyPatch<Role> patch) {
    return patch.apply(entity);
  }

  Map<String, Object?> toWire(Role entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<Role> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return Role.fromWire(raw, mode: mode);
  }

  ZorphyBoundaryResult<ZorphyPatch<Role>> patchFromWire(
    Map<String, Object?> raw,
  ) {
    return RolePatch.fromWire(raw)
        .fold<ZorphyBoundaryResult<ZorphyPatch<Role>>>(
          (value) => BoundaryOk<ZorphyPatch<Role>>(value),
          (error) => BoundaryErr<ZorphyPatch<Role>>(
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

  Object principalKeyOf(Role entity) {
    return entity.id;
  }

  ZorphyDescriptorField<Role, Object?>? fieldByPath(String jsonPointer) {
    return _descriptorByPointer(jsonPointer);
  }

  Set<String> conflictingPaths(ZorphyPatch<Role> a, ZorphyPatch<Role> b) {
    return a.conflictingPaths(b);
  }

  ZorphyPatch<Role> composePatches(
    ZorphyPatch<Role> base,
    ZorphyPatch<Role> next,
  ) {
    return base.compose(next);
  }

  static ZorphyDescriptorField<Role, Object?>? _descriptorByPointer(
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
