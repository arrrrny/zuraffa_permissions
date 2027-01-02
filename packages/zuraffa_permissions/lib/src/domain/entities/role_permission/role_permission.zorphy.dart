// dart format width=80
part of 'role_permission.dart';

// ignore_for_file: type=lint
typedef RolePermissionKey = ({String roleId, String permissionId});

final class RolePermission
    implements ZorphyEntityBase<RolePermissionKey>, ZorphyBoundedWireEncodable {
  const RolePermission.fromTrusted({
    required this.roleId,
    required this.permissionId,
  });

  final String roleId;

  final String permissionId;

  static const RolePermissionLenses lenses = RolePermissionLenses();

  static const ZorphyCompositeKeyDescriptor<RolePermission, RolePermissionKey>
  descriptor = _RolePermissionDescriptor._();

  static const String roleIdPointer = '/roleId';

  static const String permissionIdPointer = '/permissionId';

  RolePermissionCopyWith get copyWith => _RolePermissionCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RolePermission &&
        this.roleId == other.roleId &&
        this.permissionId == other.permissionId;
  }

  @override
  int get hashCode => Object.hashAll([roleId, permissionId]);

  @override
  String toString() =>
      'RolePermission(roleId: ${roleId}, permissionId: ${permissionId})';

  Map<String, Object?> get principalKey => <String, Object?>{
    'roleId': roleId,
    'permissionId': permissionId,
  };

  static ZorphyBoundaryResult<RolePermission> fromWire(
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
      return BoundaryErr<RolePermission>(
        targetType: 'RolePermission',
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
        if (!<String>{'roleId', 'permissionId'}.contains(key)) {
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
    final Object? raw_roleId = rawMap['roleId'];
    final String? _roleId = _boundaryAs<String>(
      raw_roleId,
      roleIdPointer,
      violations,
    );
    final Object? raw_permissionId = rawMap['permissionId'];
    final String? _permissionId = _boundaryAs<String>(
      raw_permissionId,
      permissionIdPointer,
      violations,
    );
    if (violations.isNotEmpty) {
      return BoundaryErr<RolePermission>(
        targetType: 'RolePermission',
        violations: violations,
      );
    }
    return BoundaryOk<RolePermission>(
      RolePermission.fromTrusted(
        roleId: _roleId!,
        permissionId: _permissionId!,
      ),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding RolePermission',
      );
    }
    final map = <String, Object?>{};
    map['roleId'] = this.roleId;
    map['permissionId'] = this.permissionId;
    return map;
  }

  static ZorphyBoundaryResult<RolePermission> fromJson(
    Map<String, dynamic> json,
  ) {
    return RolePermission.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [RolePermission].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<RolePermission, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      roleIdPointer => ZorphyLens<RolePermission, Object?>(
        path: roleIdPointer,
        get: (root) => root.roleId,
        set: (root, value) => root.copyWith(roleId: value as String),
      ),
      permissionIdPointer => ZorphyLens<RolePermission, Object?>(
        path: permissionIdPointer,
        get: (root) => root.permissionId,
        set: (root, value) => root.copyWith(permissionId: value as String),
      ),
      _ => null,
    };
  }
}

abstract interface class RolePermissionCopyWith {
  RolePermission call({String? roleId, String? permissionId});
}

final class _RolePermissionCopyWith implements RolePermissionCopyWith {
  const _RolePermissionCopyWith(this._value);

  final RolePermission _value;

  @override
  RolePermission call({Object? roleId, Object? permissionId}) {
    _value;
    return RolePermission.fromTrusted(
      roleId: roleId == null ? _value.roleId : roleId as String,
      permissionId: permissionId == null
          ? _value.permissionId
          : permissionId as String,
    );
  }
}

final class RolePermissionPatch implements ZorphyPatch<RolePermission> {
  RolePermissionPatch({
    PatchValue<String> roleId = const PatchValue.unchanged(),
    PatchValue<String> permissionId = const PatchValue.unchanged(),
  }) : roleId = roleId,
       permissionId = permissionId;

  final PatchValue<String> roleId;

  final PatchValue<String> permissionId;

  RolePermissionPatch withRoleId(String value) {
    return RolePermissionPatch(
      roleId: PatchValue.set(value),
      permissionId: this.permissionId,
    );
  }

  RolePermissionPatch withPermissionId(String value) {
    return RolePermissionPatch(
      roleId: this.roleId,
      permissionId: PatchValue.set(value),
    );
  }

  @override
  bool get isEmpty {
    return roleId.isUnchanged && permissionId.isUnchanged;
  }

  @override
  bool get isNotEmpty {
    return !isEmpty;
  }

  @override
  Set<String> get changedPaths {
    final paths = <String>{};
    for (final pointer in this.roleId.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? RolePermission.roleIdPointer
            : '${RolePermission.roleIdPointer}$pointer',
      );
    }
    for (final pointer in this.permissionId.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? RolePermission.permissionIdPointer
            : '${RolePermission.permissionIdPointer}$pointer',
      );
    }
    return paths;
  }

  @override
  RolePermission apply(covariant RolePermission target) {
    if (isEmpty) return target;
    return target.copyWith(
      roleId: this.roleId.isUnchanged ? target.roleId : this.roleId.valueOrNull,
      permissionId: this.permissionId.isUnchanged
          ? target.permissionId
          : this.permissionId.valueOrNull,
    );
  }

  @override
  RolePermissionPatch compose(ZorphyPatch<RolePermission> next) {
    if (next.isEmpty) return this;
    if (next is! RolePermissionPatch) {
      throw ArgumentError.value(
        next,
        'next',
        'RolePermissionPatch cannot compose ${next.runtimeType}',
      );
    }
    if (isEmpty) return next;
    return RolePermissionPatch(
      roleId: next.roleId.isUnchanged ? this.roleId : next.roleId,
      permissionId: next.permissionId.isUnchanged
          ? this.permissionId
          : next.permissionId,
    );
  }

  @override
  RolePermissionPatch invert(RolePermission before) {
    return RolePermissionPatch(
      roleId: this.roleId.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.roleId),
      permissionId: this.permissionId.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.permissionId),
    );
  }

  @override
  Map<String, Object?> toWire() {
    final wire = <String, Object?>{};
    if (this.roleId.isSet) wire['roleId'] = this.roleId.valueOrNull;
    if (this.permissionId.isSet)
      wire['permissionId'] = this.permissionId.valueOrNull;
    return wire;
  }

  Map<String, Object?> toEnvelope({Object? principalKey}) {
    return <String, Object?>{
      'entityType': 'RolePermission',
      'patchKind': 'RolePermission',
      'principalKey': principalKey,
      'ops': toWire(),
    };
  }

  static RolePermissionPatch diff(
    RolePermission previous,
    RolePermission next,
  ) {
    if (identical(previous, next)) return RolePermissionPatch();
    final patch_roleId = previous.roleId != next.roleId
        ? PatchValue<String>.set(next.roleId)
        : const PatchValue<String>.unchanged();
    final patch_permissionId = previous.permissionId != next.permissionId
        ? PatchValue<String>.set(next.permissionId)
        : const PatchValue<String>.unchanged();
    return RolePermissionPatch(
      roleId: patch_roleId,
      permissionId: patch_permissionId,
    );
  }

  static ZorphyBoundaryResult<RolePermissionPatch> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
    int depth = 0,
    int maxDepth = 64,
  }) {
    final violations = <FieldViolation>[];
    final ops = ZorphyPatchWire.opsOf(raw, '', violations);
    final prefix = ZorphyPatchWire.opsPathOf(raw);
    PatchValue<String>? roleIdValue;
    if (ops != null && ops.containsKey('roleId')) {
      final Object? rawValue = ZorphyPatchWire.fieldValue(
        ops['roleId'],
        '$prefix/roleId',
        violations,
      );
      roleIdValue = (() {
        final roleIdDecoded = ZorphyPatchWire.as<String>(
          rawValue,
          '$prefix/roleId',
          violations,
        );
        return roleIdDecoded == null
            ? null
            : PatchValue<String>.set(roleIdDecoded);
      })();
    }
    PatchValue<String>? permissionIdValue;
    if (ops != null && ops.containsKey('permissionId')) {
      final Object? rawValue = ZorphyPatchWire.fieldValue(
        ops['permissionId'],
        '$prefix/permissionId',
        violations,
      );
      permissionIdValue = (() {
        final permissionIdDecoded = ZorphyPatchWire.as<String>(
          rawValue,
          '$prefix/permissionId',
          violations,
        );
        return permissionIdDecoded == null
            ? null
            : PatchValue<String>.set(permissionIdDecoded);
      })();
    }
    if (violations.isNotEmpty) {
      return BoundaryErr<RolePermissionPatch>(
        targetType: 'RolePermissionPatch',
        violations: violations,
      );
    }
    return BoundaryOk<RolePermissionPatch>(
      RolePermissionPatch(
        roleId: roleIdValue ?? const PatchValue<String>.unchanged(),
        permissionId: permissionIdValue ?? const PatchValue<String>.unchanged(),
      ),
    );
  }
}

class RolePermissionMockData {
  RolePermissionMockData._();

  static RolePermission single({
    int seed = 0,
    int depth = 0,
    RolePermissionKey? key,
  }) {
    return RolePermission.fromTrusted(
      roleId: key != null ? key.roleId : 'roleid-${seed}',
      permissionId: key != null ? key.permissionId : 'permissionid-${seed}',
    );
  }

  static RolePermission? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<RolePermission> list({int count = 10}) {
    return List<RolePermission>.generate(count, (index) => single(seed: index));
  }

  static RolePermissionPatch samplePatch() {
    var patch = RolePermissionPatch();
    patch = patch.withRoleId('roleid-${0}');
    patch = patch.withPermissionId('permissionid-${0}');
    return patch;
  }
}

class RolePermissionWireFixtures {
  RolePermissionWireFixtures._();

  static Map<String, Object?> validMap({int seed = 0}) {
    return RolePermissionMockData.single(seed: seed).toWire();
  }

  static List<Map<String, Object?>> corruptMaps() {
    final base = validMap();
    final maps = <Map<String, Object?>>[];
    maps.add(Map<String, Object?>.of(base)..remove('roleId'));
    maps.add(Map<String, Object?>.of(base)..['roleId'] = 12345);
    maps.add(Map<String, Object?>.of(base)..remove('permissionId'));
    maps.add(Map<String, Object?>.of(base)..['permissionId'] = 12345);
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

/// Typed lenses over [RolePermission] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `RolePermission.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class RolePermissionLenses {
  const RolePermissionLenses();

  ZorphyLens<RolePermission, String> get roleId =>
      const ZorphyLens<RolePermission, String>(
        path: RolePermission.roleIdPointer,
        get: _getRoleId,
        set: _setRoleId,
      );

  static String _getRoleId(RolePermission root) => root.roleId;

  static RolePermission _setRoleId(RolePermission root, String value) =>
      root.copyWith(roleId: value);

  ZorphyLens<RolePermission, String> get permissionId =>
      const ZorphyLens<RolePermission, String>(
        path: RolePermission.permissionIdPointer,
        get: _getPermissionId,
        set: _setPermissionId,
      );

  static String _getPermissionId(RolePermission root) => root.permissionId;

  static RolePermission _setPermissionId(RolePermission root, String value) =>
      root.copyWith(permissionId: value);
}

/// Typed field descriptors over [RolePermission] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `RolePermissionFields.all`.
abstract final class RolePermissionFields {
  static const ZorphyField<RolePermission, String> roleId =
      ZorphyField<RolePermission, String>(
        name: 'roleId',
        jsonKey: 'roleId',
        pointer: RolePermission.roleIdPointer,
        get: _getRoleId,
        set: _setRoleId,
      );

  static const ZorphyField<RolePermission, String> permissionId =
      ZorphyField<RolePermission, String>(
        name: 'permissionId',
        jsonKey: 'permissionId',
        pointer: RolePermission.permissionIdPointer,
        get: _getPermissionId,
        set: _setPermissionId,
      );

  static final List<ZorphyField<RolePermission, Object?>> all =
      List.unmodifiable([roleId.asObject, permissionId.asObject]);

  static const RolePermissionKeyField key = RolePermissionKeyField();

  static String _getRoleId(RolePermission root) => root.roleId;

  static RolePermission _setRoleId(RolePermission root, String value) =>
      root.copyWith(roleId: value);

  static String _getPermissionId(RolePermission root) => root.permissionId;

  static RolePermission _setPermissionId(RolePermission root, String value) =>
      root.copyWith(permissionId: value);
}

/// The composite principal-key field of [RolePermission]
/// (zorphy#997).
final class RolePermissionKeyField {
  const RolePermissionKeyField();

  ZorphyFilter<RolePermission> equals({
    required String roleId,
    required String permissionId,
  }) {
    return ZorphyAnd<RolePermission>(<ZorphyFilter<RolePermission>>[
      RolePermissionFields.roleId.equals(roleId),
      RolePermissionFields.permissionId.equals(permissionId),
    ]);
  }

  ZorphyFilter<RolePermission> isIn(Iterable<RolePermissionKey> keys) {
    return ZorphyOr<RolePermission>([
      for (final key in keys)
        equals(roleId: key.roleId, permissionId: key.permissionId),
    ]);
  }

  ZorphyKeySort<RolePermission> asc({bool nullsFirst = false}) {
    return ZorphyKeySort<RolePermission>(
      components: [
        RolePermissionFields.roleId.asObject,
        RolePermissionFields.permissionId.asObject,
      ],
      nullsFirst: nullsFirst,
    );
  }

  ZorphyKeySort<RolePermission> desc({bool nullsFirst = false}) {
    return ZorphyKeySort<RolePermission>(
      components: [
        RolePermissionFields.roleId.asObject,
        RolePermissionFields.permissionId.asObject,
      ],
      descending: true,
      nullsFirst: nullsFirst,
    );
  }
}

/// The reflection-free descriptor for [RolePermission] (issue #251).
final class _RolePermissionDescriptor
    implements
        ZorphyCompositeKeyDescriptor<RolePermission, RolePermissionKey>,
        ZorphyPatchWireDecodable<RolePermission>,
        ZorphyKeyMapDigestible<RolePermission>,
        ZorphyCompositeKeyDigestible<RolePermission, RolePermissionKey> {
  const _RolePermissionDescriptor._();

  static final List<ZorphyDescriptorField<RolePermission, Object?>>
  _descriptorAllFields = [
    (ZorphyDescriptorField<RolePermission, Object?>(
      'roleId',
      (entity) => entity.roleId,
      (entity, value) => entity.copyWith(roleId: value as String),
    )),
    (ZorphyDescriptorField<RolePermission, Object?>(
      'permissionId',
      (entity) => entity.permissionId,
      (entity, value) => entity.copyWith(permissionId: value as String),
    )),
  ];

  static final List<String> _descriptorPointers = [
    RolePermission.roleIdPointer,
    RolePermission.permissionIdPointer,
  ];

  static final List<String> _descriptorWirePointers = [
    RolePermission.roleIdPointer,
    RolePermission.permissionIdPointer,
  ];

  String get typeName {
    return 'RolePermission';
  }

  int get schemaVersion {
    return 1;
  }

  Map<String, Object?> Function(Map<String, Object?> raw, int fromVersion)?
  get migrateWire {
    return null;
  }

  List<ZorphyDescriptorField<RolePermission, Object?>> get principalKeyFields {
    return [
      ZorphyDescriptorField<RolePermission, Object?>(
        'roleId',
        (entity) => entity.roleId,
        (entity, value) => entity.copyWith(roleId: value as String),
      ),
      ZorphyDescriptorField<RolePermission, Object?>(
        'permissionId',
        (entity) => entity.permissionId,
        (entity, value) => entity.copyWith(permissionId: value as String),
      ),
    ];
  }

  Map<String, Object?> encodeKey(RolePermission entity) {
    return <String, Object?>{
      'roleId': entity.roleId,
      'permissionId': entity.permissionId,
    };
  }

  ZorphyBoundaryResult<void> validateKey(RolePermission entity) {
    final violations = <FieldViolation>[];
    if (violations.isEmpty) return const BoundaryOk<void>(null);
    return BoundaryErr<void>(
      targetType: 'RolePermission',
      violations: List<FieldViolation>.unmodifiable(violations),
    );
  }

  String keyDigest(RolePermission entity) {
    return _keySegment('roleId', entity.roleId) +
        _keySegment('permissionId', entity.permissionId);
  }

  static String _keySegment(String field, Object? value) {
    final text = value == null ? '' : value.toString();
    final tag = value == null ? '~' : '=';
    return '${field.length}:$field^@$tag${text.length}:$text|';
  }

  String keyDigestOf(RolePermissionKey key) {
    return _keySegment('roleId', key.roleId) +
        _keySegment('permissionId', key.permissionId);
  }

  Object? keyComponent(RolePermission entity, String field) {
    switch (field) {
      case 'roleId':
        return entity.roleId;
      case 'permissionId':
        return entity.permissionId;
    }
    return null;
  }

  ZorphyBoundaryResult<RolePermissionKey> decodeKey(Map<String, Object?> key) {
    final violations = <FieldViolation>[];
    final c0 = key['roleId'];
    if (c0 is! String) {
      violations.add(
        FieldViolation(
          path: RolePermission.roleIdPointer,
          expected: 'String',
          actual: c0 == null ? 'null' : c0.runtimeType.toString(),
          code: c0 == null ? 'missing_principal_key' : 'invalid_principal_key',
        ),
      );
    }
    final c1 = key['permissionId'];
    if (c1 is! String) {
      violations.add(
        FieldViolation(
          path: RolePermission.permissionIdPointer,
          expected: 'String',
          actual: c1 == null ? 'null' : c1.runtimeType.toString(),
          code: c1 == null ? 'missing_principal_key' : 'invalid_principal_key',
        ),
      );
    }
    if (violations.isNotEmpty) {
      return BoundaryErr(
        targetType: 'RolePermission',
        violations: List<FieldViolation>.unmodifiable(violations),
      );
    }
    return BoundaryOk((roleId: c0 as String, permissionId: c1 as String));
  }

  List<ZorphyDescriptorField<RolePermission, Object?>> get fields {
    return [
      ZorphyDescriptorField<RolePermission, Object?>(
        'roleId',
        (entity) => entity.roleId,
        (entity, value) => entity.copyWith(roleId: value as String),
      ),
      ZorphyDescriptorField<RolePermission, Object?>(
        'permissionId',
        (entity) => entity.permissionId,
        (entity, value) => entity.copyWith(permissionId: value as String),
      ),
    ];
  }

  List<ZorphyIndex<RolePermission>> get indexes {
    return const <ZorphyIndex<RolePermission>>[];
  }

  ZorphyPatch<RolePermission> diff(
    RolePermission previous,
    RolePermission next,
  ) {
    return RolePermissionPatch.diff(previous, next);
  }

  RolePermission applyPatch(
    RolePermission entity,
    ZorphyPatch<RolePermission> patch,
  ) {
    return patch.apply(entity);
  }

  Map<String, Object?> toWire(RolePermission entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<RolePermission> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return RolePermission.fromWire(raw, mode: mode);
  }

  ZorphyBoundaryResult<ZorphyPatch<RolePermission>> patchFromWire(
    Map<String, Object?> raw,
  ) {
    return RolePermissionPatch.fromWire(raw)
        .fold<ZorphyBoundaryResult<ZorphyPatch<RolePermission>>>(
          (value) => BoundaryOk<ZorphyPatch<RolePermission>>(value),
          (error) => BoundaryErr<ZorphyPatch<RolePermission>>(
            targetType: error.targetType,
            violations: error.violations,
          ),
        );
  }

  ZorphyBoundaryResult<String> keyDigestFromMap(Map<String, Object?> key) {
    final decoded = decodeKey(key);
    return decoded.fold<ZorphyBoundaryResult<String>>(
      (value) => BoundaryOk<String>(
        _keySegment('roleId', value.roleId) +
            _keySegment('permissionId', value.permissionId),
      ),
      (error) => BoundaryErr<String>(
        targetType: error.targetType,
        violations: error.violations,
      ),
    );
  }

  ZorphyDescriptorField<RolePermission, Object?>? fieldByPath(
    String jsonPointer,
  ) {
    return _descriptorByPointer(jsonPointer);
  }

  Set<String> conflictingPaths(
    ZorphyPatch<RolePermission> a,
    ZorphyPatch<RolePermission> b,
  ) {
    return a.conflictingPaths(b);
  }

  ZorphyPatch<RolePermission> composePatches(
    ZorphyPatch<RolePermission> base,
    ZorphyPatch<RolePermission> next,
  ) {
    return base.compose(next);
  }

  static ZorphyDescriptorField<RolePermission, Object?>? _descriptorByPointer(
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
