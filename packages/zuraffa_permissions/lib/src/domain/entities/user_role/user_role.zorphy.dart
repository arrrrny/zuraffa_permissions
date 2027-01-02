// dart format width=80
part of 'user_role.dart';

// ignore_for_file: type=lint
typedef UserRoleKey = ({String userId, String roleId});

final class UserRole
    implements ZorphyEntityBase<UserRoleKey>, ZorphyBoundedWireEncodable {
  const UserRole.fromTrusted({
    required this.userId,
    required this.roleId,
    required this.assignedAt,
  });

  final String userId;

  final String roleId;

  final int assignedAt;

  static const UserRoleLenses lenses = UserRoleLenses();

  static const ZorphyCompositeKeyDescriptor<UserRole, UserRoleKey> descriptor =
      _UserRoleDescriptor._();

  static const String userIdPointer = '/userId';

  static const String roleIdPointer = '/roleId';

  static const String assignedAtPointer = '/assignedAt';

  UserRoleCopyWith get copyWith => _UserRoleCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserRole &&
        this.userId == other.userId &&
        this.roleId == other.roleId &&
        this.assignedAt == other.assignedAt;
  }

  @override
  int get hashCode => Object.hashAll([userId, roleId, assignedAt]);

  @override
  String toString() =>
      'UserRole(userId: ${userId}, roleId: ${roleId}, assignedAt: ${assignedAt})';

  Map<String, Object?> get principalKey => <String, Object?>{
    'userId': userId,
    'roleId': roleId,
  };

  static ZorphyBoundaryResult<UserRole> fromWire(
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
      return BoundaryErr<UserRole>(
        targetType: 'UserRole',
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
        if (!<String>{'userId', 'roleId', 'assignedAt'}.contains(key)) {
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
    final Object? raw_userId = rawMap['userId'];
    final String? _userId = _boundaryAs<String>(
      raw_userId,
      userIdPointer,
      violations,
    );
    final Object? raw_roleId = rawMap['roleId'];
    final String? _roleId = _boundaryAs<String>(
      raw_roleId,
      roleIdPointer,
      violations,
    );
    final Object? raw_assignedAt = rawMap['assignedAt'];
    final int? _assignedAt = _boundaryAs<int>(
      raw_assignedAt,
      assignedAtPointer,
      violations,
    );
    if (violations.isNotEmpty) {
      return BoundaryErr<UserRole>(
        targetType: 'UserRole',
        violations: violations,
      );
    }
    return BoundaryOk<UserRole>(
      UserRole.fromTrusted(
        userId: _userId!,
        roleId: _roleId!,
        assignedAt: _assignedAt!,
      ),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding UserRole',
      );
    }
    final map = <String, Object?>{};
    map['userId'] = this.userId;
    map['roleId'] = this.roleId;
    map['assignedAt'] = this.assignedAt;
    return map;
  }

  static ZorphyBoundaryResult<UserRole> fromJson(Map<String, dynamic> json) {
    return UserRole.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [UserRole].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<UserRole, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      userIdPointer => ZorphyLens<UserRole, Object?>(
        path: userIdPointer,
        get: (root) => root.userId,
        set: (root, value) => root.copyWith(userId: value as String),
      ),
      roleIdPointer => ZorphyLens<UserRole, Object?>(
        path: roleIdPointer,
        get: (root) => root.roleId,
        set: (root, value) => root.copyWith(roleId: value as String),
      ),
      assignedAtPointer => ZorphyLens<UserRole, Object?>(
        path: assignedAtPointer,
        get: (root) => root.assignedAt,
        set: (root, value) => root.copyWith(assignedAt: value as int),
      ),
      _ => null,
    };
  }
}

abstract interface class UserRoleCopyWith {
  UserRole call({String? userId, String? roleId, int? assignedAt});
}

final class _UserRoleCopyWith implements UserRoleCopyWith {
  const _UserRoleCopyWith(this._value);

  final UserRole _value;

  @override
  UserRole call({Object? userId, Object? roleId, Object? assignedAt}) {
    _value;
    return UserRole.fromTrusted(
      userId: userId == null ? _value.userId : userId as String,
      roleId: roleId == null ? _value.roleId : roleId as String,
      assignedAt: assignedAt == null ? _value.assignedAt : assignedAt as int,
    );
  }
}

final class UserRolePatch implements ZorphyPatch<UserRole> {
  UserRolePatch({
    PatchValue<String> userId = const PatchValue.unchanged(),
    PatchValue<String> roleId = const PatchValue.unchanged(),
    PatchValue<int> assignedAt = const PatchValue.unchanged(),
  }) : userId = userId,
       roleId = roleId,
       assignedAt = assignedAt;

  final PatchValue<String> userId;

  final PatchValue<String> roleId;

  final PatchValue<int> assignedAt;

  UserRolePatch withUserId(String value) {
    return UserRolePatch(
      userId: PatchValue.set(value),
      roleId: this.roleId,
      assignedAt: this.assignedAt,
    );
  }

  UserRolePatch withRoleId(String value) {
    return UserRolePatch(
      userId: this.userId,
      roleId: PatchValue.set(value),
      assignedAt: this.assignedAt,
    );
  }

  UserRolePatch withAssignedAt(int value) {
    return UserRolePatch(
      userId: this.userId,
      roleId: this.roleId,
      assignedAt: PatchValue.set(value),
    );
  }

  @override
  bool get isEmpty {
    return userId.isUnchanged && roleId.isUnchanged && assignedAt.isUnchanged;
  }

  @override
  bool get isNotEmpty {
    return !isEmpty;
  }

  @override
  Set<String> get changedPaths {
    final paths = <String>{};
    for (final pointer in this.userId.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? UserRole.userIdPointer
            : '${UserRole.userIdPointer}$pointer',
      );
    }
    for (final pointer in this.roleId.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? UserRole.roleIdPointer
            : '${UserRole.roleIdPointer}$pointer',
      );
    }
    for (final pointer in this.assignedAt.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? UserRole.assignedAtPointer
            : '${UserRole.assignedAtPointer}$pointer',
      );
    }
    return paths;
  }

  @override
  UserRole apply(covariant UserRole target) {
    if (isEmpty) return target;
    return target.copyWith(
      userId: this.userId.isUnchanged ? target.userId : this.userId.valueOrNull,
      roleId: this.roleId.isUnchanged ? target.roleId : this.roleId.valueOrNull,
      assignedAt: this.assignedAt.isUnchanged
          ? target.assignedAt
          : this.assignedAt.valueOrNull,
    );
  }

  @override
  UserRolePatch compose(ZorphyPatch<UserRole> next) {
    if (next.isEmpty) return this;
    if (next is! UserRolePatch) {
      throw ArgumentError.value(
        next,
        'next',
        'UserRolePatch cannot compose ${next.runtimeType}',
      );
    }
    if (isEmpty) return next;
    return UserRolePatch(
      userId: next.userId.isUnchanged ? this.userId : next.userId,
      roleId: next.roleId.isUnchanged ? this.roleId : next.roleId,
      assignedAt: next.assignedAt.isUnchanged
          ? this.assignedAt
          : next.assignedAt,
    );
  }

  @override
  UserRolePatch invert(UserRole before) {
    return UserRolePatch(
      userId: this.userId.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.userId),
      roleId: this.roleId.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.roleId),
      assignedAt: this.assignedAt.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.assignedAt),
    );
  }

  @override
  Map<String, Object?> toWire() {
    final wire = <String, Object?>{};
    if (this.userId.isSet) wire['userId'] = this.userId.valueOrNull;
    if (this.roleId.isSet) wire['roleId'] = this.roleId.valueOrNull;
    if (this.assignedAt.isSet) wire['assignedAt'] = this.assignedAt.valueOrNull;
    return wire;
  }

  Map<String, Object?> toEnvelope({Object? principalKey}) {
    return <String, Object?>{
      'entityType': 'UserRole',
      'patchKind': 'UserRole',
      'principalKey': principalKey,
      'ops': toWire(),
    };
  }

  static UserRolePatch diff(UserRole previous, UserRole next) {
    if (identical(previous, next)) return UserRolePatch();
    final patch_userId = previous.userId != next.userId
        ? PatchValue<String>.set(next.userId)
        : const PatchValue<String>.unchanged();
    final patch_roleId = previous.roleId != next.roleId
        ? PatchValue<String>.set(next.roleId)
        : const PatchValue<String>.unchanged();
    final patch_assignedAt = previous.assignedAt != next.assignedAt
        ? PatchValue<int>.set(next.assignedAt)
        : const PatchValue<int>.unchanged();
    return UserRolePatch(
      userId: patch_userId,
      roleId: patch_roleId,
      assignedAt: patch_assignedAt,
    );
  }

  static ZorphyBoundaryResult<UserRolePatch> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
    int depth = 0,
    int maxDepth = 64,
  }) {
    final violations = <FieldViolation>[];
    final ops = ZorphyPatchWire.opsOf(raw, '', violations);
    final prefix = ZorphyPatchWire.opsPathOf(raw);
    PatchValue<String>? userIdValue;
    if (ops != null && ops.containsKey('userId')) {
      final Object? rawValue = ZorphyPatchWire.fieldValue(
        ops['userId'],
        '$prefix/userId',
        violations,
      );
      userIdValue = (() {
        final userIdDecoded = ZorphyPatchWire.as<String>(
          rawValue,
          '$prefix/userId',
          violations,
        );
        return userIdDecoded == null
            ? null
            : PatchValue<String>.set(userIdDecoded);
      })();
    }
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
    PatchValue<int>? assignedAtValue;
    if (ops != null && ops.containsKey('assignedAt')) {
      final Object? rawValue = ZorphyPatchWire.fieldValue(
        ops['assignedAt'],
        '$prefix/assignedAt',
        violations,
      );
      assignedAtValue = (() {
        final assignedAtDecoded = ZorphyPatchWire.as<int>(
          rawValue,
          '$prefix/assignedAt',
          violations,
        );
        return assignedAtDecoded == null
            ? null
            : PatchValue<int>.set(assignedAtDecoded);
      })();
    }
    if (violations.isNotEmpty) {
      return BoundaryErr<UserRolePatch>(
        targetType: 'UserRolePatch',
        violations: violations,
      );
    }
    return BoundaryOk<UserRolePatch>(
      UserRolePatch(
        userId: userIdValue ?? const PatchValue<String>.unchanged(),
        roleId: roleIdValue ?? const PatchValue<String>.unchanged(),
        assignedAt: assignedAtValue ?? const PatchValue<int>.unchanged(),
      ),
    );
  }
}

class UserRoleMockData {
  UserRoleMockData._();

  static UserRole single({int seed = 0, int depth = 0, UserRoleKey? key}) {
    return UserRole.fromTrusted(
      userId: key != null ? key.userId : 'userid-${seed}',
      roleId: key != null ? key.roleId : 'roleid-${seed}',
      assignedAt: seed % 97 + 57,
    );
  }

  static UserRole? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<UserRole> list({int count = 10}) {
    return List<UserRole>.generate(count, (index) => single(seed: index));
  }

  static UserRolePatch samplePatch() {
    var patch = UserRolePatch();
    patch = patch.withUserId('userid-${0}');
    patch = patch.withRoleId('roleid-${0}');
    patch = patch.withAssignedAt(0 % 97 + 57);
    return patch;
  }
}

class UserRoleWireFixtures {
  UserRoleWireFixtures._();

  static Map<String, Object?> validMap({int seed = 0}) {
    return UserRoleMockData.single(seed: seed).toWire();
  }

  static List<Map<String, Object?>> corruptMaps() {
    final base = validMap();
    final maps = <Map<String, Object?>>[];
    maps.add(Map<String, Object?>.of(base)..remove('userId'));
    maps.add(Map<String, Object?>.of(base)..['userId'] = 12345);
    maps.add(Map<String, Object?>.of(base)..remove('roleId'));
    maps.add(Map<String, Object?>.of(base)..['roleId'] = 12345);
    maps.add(Map<String, Object?>.of(base)..remove('assignedAt'));
    maps.add(Map<String, Object?>.of(base)..['assignedAt'] = 'not-an-int');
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

/// Typed lenses over [UserRole] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `UserRole.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class UserRoleLenses {
  const UserRoleLenses();

  ZorphyLens<UserRole, String> get userId => const ZorphyLens<UserRole, String>(
    path: UserRole.userIdPointer,
    get: _getUserId,
    set: _setUserId,
  );

  static String _getUserId(UserRole root) => root.userId;

  static UserRole _setUserId(UserRole root, String value) =>
      root.copyWith(userId: value);

  ZorphyLens<UserRole, String> get roleId => const ZorphyLens<UserRole, String>(
    path: UserRole.roleIdPointer,
    get: _getRoleId,
    set: _setRoleId,
  );

  static String _getRoleId(UserRole root) => root.roleId;

  static UserRole _setRoleId(UserRole root, String value) =>
      root.copyWith(roleId: value);

  ZorphyLens<UserRole, int> get assignedAt => const ZorphyLens<UserRole, int>(
    path: UserRole.assignedAtPointer,
    get: _getAssignedAt,
    set: _setAssignedAt,
  );

  static int _getAssignedAt(UserRole root) => root.assignedAt;

  static UserRole _setAssignedAt(UserRole root, int value) =>
      root.copyWith(assignedAt: value);
}

/// Typed field descriptors over [UserRole] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `UserRoleFields.all`.
abstract final class UserRoleFields {
  static const ZorphyField<UserRole, String> userId =
      ZorphyField<UserRole, String>(
        name: 'userId',
        jsonKey: 'userId',
        pointer: UserRole.userIdPointer,
        get: _getUserId,
        set: _setUserId,
      );

  static const ZorphyField<UserRole, String> roleId =
      ZorphyField<UserRole, String>(
        name: 'roleId',
        jsonKey: 'roleId',
        pointer: UserRole.roleIdPointer,
        get: _getRoleId,
        set: _setRoleId,
      );

  static const ZorphyField<UserRole, int> assignedAt =
      ZorphyField<UserRole, int>(
        name: 'assignedAt',
        jsonKey: 'assignedAt',
        pointer: UserRole.assignedAtPointer,
        get: _getAssignedAt,
        set: _setAssignedAt,
      );

  static final List<ZorphyField<UserRole, Object?>> all = List.unmodifiable([
    userId.asObject,
    roleId.asObject,
    assignedAt.asObject,
  ]);

  static const UserRoleKeyField key = UserRoleKeyField();

  static String _getUserId(UserRole root) => root.userId;

  static UserRole _setUserId(UserRole root, String value) =>
      root.copyWith(userId: value);

  static String _getRoleId(UserRole root) => root.roleId;

  static UserRole _setRoleId(UserRole root, String value) =>
      root.copyWith(roleId: value);

  static int _getAssignedAt(UserRole root) => root.assignedAt;

  static UserRole _setAssignedAt(UserRole root, int value) =>
      root.copyWith(assignedAt: value);
}

/// The composite principal-key field of [UserRole]
/// (zorphy#997).
final class UserRoleKeyField {
  const UserRoleKeyField();

  ZorphyFilter<UserRole> equals({
    required String userId,
    required String roleId,
  }) {
    return ZorphyAnd<UserRole>(<ZorphyFilter<UserRole>>[
      UserRoleFields.userId.equals(userId),
      UserRoleFields.roleId.equals(roleId),
    ]);
  }

  ZorphyFilter<UserRole> isIn(Iterable<UserRoleKey> keys) {
    return ZorphyOr<UserRole>([
      for (final key in keys) equals(userId: key.userId, roleId: key.roleId),
    ]);
  }

  ZorphyKeySort<UserRole> asc({bool nullsFirst = false}) {
    return ZorphyKeySort<UserRole>(
      components: [
        UserRoleFields.userId.asObject,
        UserRoleFields.roleId.asObject,
      ],
      nullsFirst: nullsFirst,
    );
  }

  ZorphyKeySort<UserRole> desc({bool nullsFirst = false}) {
    return ZorphyKeySort<UserRole>(
      components: [
        UserRoleFields.userId.asObject,
        UserRoleFields.roleId.asObject,
      ],
      descending: true,
      nullsFirst: nullsFirst,
    );
  }
}

/// The reflection-free descriptor for [UserRole] (issue #251).
final class _UserRoleDescriptor
    implements
        ZorphyCompositeKeyDescriptor<UserRole, UserRoleKey>,
        ZorphyPatchWireDecodable<UserRole>,
        ZorphyKeyMapDigestible<UserRole>,
        ZorphyCompositeKeyDigestible<UserRole, UserRoleKey> {
  const _UserRoleDescriptor._();

  static final List<ZorphyDescriptorField<UserRole, Object?>>
  _descriptorAllFields = [
    (ZorphyDescriptorField<UserRole, Object?>(
      'userId',
      (entity) => entity.userId,
      (entity, value) => entity.copyWith(userId: value as String),
    )),
    (ZorphyDescriptorField<UserRole, Object?>(
      'roleId',
      (entity) => entity.roleId,
      (entity, value) => entity.copyWith(roleId: value as String),
    )),
    (ZorphyDescriptorField<UserRole, Object?>(
      'assignedAt',
      (entity) => entity.assignedAt,
      (entity, value) => entity.copyWith(assignedAt: value as int),
    )),
  ];

  static final List<String> _descriptorPointers = [
    UserRole.userIdPointer,
    UserRole.roleIdPointer,
    UserRole.assignedAtPointer,
  ];

  static final List<String> _descriptorWirePointers = [
    UserRole.userIdPointer,
    UserRole.roleIdPointer,
    UserRole.assignedAtPointer,
  ];

  String get typeName {
    return 'UserRole';
  }

  int get schemaVersion {
    return 1;
  }

  Map<String, Object?> Function(Map<String, Object?> raw, int fromVersion)?
  get migrateWire {
    return null;
  }

  List<ZorphyDescriptorField<UserRole, Object?>> get principalKeyFields {
    return [
      ZorphyDescriptorField<UserRole, Object?>(
        'userId',
        (entity) => entity.userId,
        (entity, value) => entity.copyWith(userId: value as String),
      ),
      ZorphyDescriptorField<UserRole, Object?>(
        'roleId',
        (entity) => entity.roleId,
        (entity, value) => entity.copyWith(roleId: value as String),
      ),
    ];
  }

  Map<String, Object?> encodeKey(UserRole entity) {
    return <String, Object?>{'userId': entity.userId, 'roleId': entity.roleId};
  }

  ZorphyBoundaryResult<void> validateKey(UserRole entity) {
    final violations = <FieldViolation>[];
    if (violations.isEmpty) return const BoundaryOk<void>(null);
    return BoundaryErr<void>(
      targetType: 'UserRole',
      violations: List<FieldViolation>.unmodifiable(violations),
    );
  }

  String keyDigest(UserRole entity) {
    return _keySegment('userId', entity.userId) +
        _keySegment('roleId', entity.roleId);
  }

  static String _keySegment(String field, Object? value) {
    final text = value == null ? '' : value.toString();
    final tag = value == null ? '~' : '=';
    return '${field.length}:$field^@$tag${text.length}:$text|';
  }

  String keyDigestOf(UserRoleKey key) {
    return _keySegment('userId', key.userId) +
        _keySegment('roleId', key.roleId);
  }

  Object? keyComponent(UserRole entity, String field) {
    switch (field) {
      case 'userId':
        return entity.userId;
      case 'roleId':
        return entity.roleId;
    }
    return null;
  }

  ZorphyBoundaryResult<UserRoleKey> decodeKey(Map<String, Object?> key) {
    final violations = <FieldViolation>[];
    final c0 = key['userId'];
    if (c0 is! String) {
      violations.add(
        FieldViolation(
          path: UserRole.userIdPointer,
          expected: 'String',
          actual: c0 == null ? 'null' : c0.runtimeType.toString(),
          code: c0 == null ? 'missing_principal_key' : 'invalid_principal_key',
        ),
      );
    }
    final c1 = key['roleId'];
    if (c1 is! String) {
      violations.add(
        FieldViolation(
          path: UserRole.roleIdPointer,
          expected: 'String',
          actual: c1 == null ? 'null' : c1.runtimeType.toString(),
          code: c1 == null ? 'missing_principal_key' : 'invalid_principal_key',
        ),
      );
    }
    if (violations.isNotEmpty) {
      return BoundaryErr(
        targetType: 'UserRole',
        violations: List<FieldViolation>.unmodifiable(violations),
      );
    }
    return BoundaryOk((userId: c0 as String, roleId: c1 as String));
  }

  List<ZorphyDescriptorField<UserRole, Object?>> get fields {
    return [
      ZorphyDescriptorField<UserRole, Object?>(
        'userId',
        (entity) => entity.userId,
        (entity, value) => entity.copyWith(userId: value as String),
      ),
      ZorphyDescriptorField<UserRole, Object?>(
        'roleId',
        (entity) => entity.roleId,
        (entity, value) => entity.copyWith(roleId: value as String),
      ),
      ZorphyDescriptorField<UserRole, Object?>(
        'assignedAt',
        (entity) => entity.assignedAt,
        (entity, value) => entity.copyWith(assignedAt: value as int),
      ),
    ];
  }

  List<ZorphyIndex<UserRole>> get indexes {
    return const <ZorphyIndex<UserRole>>[];
  }

  ZorphyPatch<UserRole> diff(UserRole previous, UserRole next) {
    return UserRolePatch.diff(previous, next);
  }

  UserRole applyPatch(UserRole entity, ZorphyPatch<UserRole> patch) {
    return patch.apply(entity);
  }

  Map<String, Object?> toWire(UserRole entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<UserRole> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return UserRole.fromWire(raw, mode: mode);
  }

  ZorphyBoundaryResult<ZorphyPatch<UserRole>> patchFromWire(
    Map<String, Object?> raw,
  ) {
    return UserRolePatch.fromWire(raw)
        .fold<ZorphyBoundaryResult<ZorphyPatch<UserRole>>>(
          (value) => BoundaryOk<ZorphyPatch<UserRole>>(value),
          (error) => BoundaryErr<ZorphyPatch<UserRole>>(
            targetType: error.targetType,
            violations: error.violations,
          ),
        );
  }

  ZorphyBoundaryResult<String> keyDigestFromMap(Map<String, Object?> key) {
    final decoded = decodeKey(key);
    return decoded.fold<ZorphyBoundaryResult<String>>(
      (value) => BoundaryOk<String>(
        _keySegment('userId', value.userId) +
            _keySegment('roleId', value.roleId),
      ),
      (error) => BoundaryErr<String>(
        targetType: error.targetType,
        violations: error.violations,
      ),
    );
  }

  ZorphyDescriptorField<UserRole, Object?>? fieldByPath(String jsonPointer) {
    return _descriptorByPointer(jsonPointer);
  }

  Set<String> conflictingPaths(
    ZorphyPatch<UserRole> a,
    ZorphyPatch<UserRole> b,
  ) {
    return a.conflictingPaths(b);
  }

  ZorphyPatch<UserRole> composePatches(
    ZorphyPatch<UserRole> base,
    ZorphyPatch<UserRole> next,
  ) {
    return base.compose(next);
  }

  static ZorphyDescriptorField<UserRole, Object?>? _descriptorByPointer(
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
