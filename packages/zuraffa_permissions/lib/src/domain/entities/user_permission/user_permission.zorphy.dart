// dart format width=80
part of 'user_permission.dart';

// ignore_for_file: type=lint
typedef UserPermissionKey = ({String userId, String permissionId});

final class UserPermission
    implements ZorphyEntityBase<UserPermissionKey>, ZorphyBoundedWireEncodable {
  const UserPermission.fromTrusted({
    required this.userId,
    required this.permissionId,
    required this.grantedAt,
  });

  final String userId;

  final String permissionId;

  final int grantedAt;

  static const UserPermissionLenses lenses = UserPermissionLenses();

  static const ZorphyCompositeKeyDescriptor<UserPermission, UserPermissionKey>
  descriptor = _UserPermissionDescriptor._();

  static const String userIdPointer = '/userId';

  static const String permissionIdPointer = '/permissionId';

  static const String grantedAtPointer = '/grantedAt';

  UserPermissionCopyWith get copyWith => _UserPermissionCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserPermission &&
        this.userId == other.userId &&
        this.permissionId == other.permissionId &&
        this.grantedAt == other.grantedAt;
  }

  @override
  int get hashCode => Object.hashAll([userId, permissionId, grantedAt]);

  @override
  String toString() =>
      'UserPermission(userId: ${userId}, permissionId: ${permissionId}, grantedAt: ${grantedAt})';

  Map<String, Object?> get principalKey => <String, Object?>{
    'userId': userId,
    'permissionId': permissionId,
  };

  static ZorphyBoundaryResult<UserPermission> fromWire(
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
      return BoundaryErr<UserPermission>(
        targetType: 'UserPermission',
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
        if (!<String>{'userId', 'permissionId', 'grantedAt'}.contains(key)) {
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
    final Object? raw_permissionId = rawMap['permissionId'];
    final String? _permissionId = _boundaryAs<String>(
      raw_permissionId,
      permissionIdPointer,
      violations,
    );
    final Object? raw_grantedAt = rawMap['grantedAt'];
    final int? _grantedAt = _boundaryAs<int>(
      raw_grantedAt,
      grantedAtPointer,
      violations,
    );
    if (violations.isNotEmpty) {
      return BoundaryErr<UserPermission>(
        targetType: 'UserPermission',
        violations: violations,
      );
    }
    return BoundaryOk<UserPermission>(
      UserPermission.fromTrusted(
        userId: _userId!,
        permissionId: _permissionId!,
        grantedAt: _grantedAt!,
      ),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding UserPermission',
      );
    }
    final map = <String, Object?>{};
    map['userId'] = this.userId;
    map['permissionId'] = this.permissionId;
    map['grantedAt'] = this.grantedAt;
    return map;
  }

  static ZorphyBoundaryResult<UserPermission> fromJson(
    Map<String, dynamic> json,
  ) {
    return UserPermission.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [UserPermission].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<UserPermission, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      userIdPointer => ZorphyLens<UserPermission, Object?>(
        path: userIdPointer,
        get: (root) => root.userId,
        set: (root, value) => root.copyWith(userId: value as String),
      ),
      permissionIdPointer => ZorphyLens<UserPermission, Object?>(
        path: permissionIdPointer,
        get: (root) => root.permissionId,
        set: (root, value) => root.copyWith(permissionId: value as String),
      ),
      grantedAtPointer => ZorphyLens<UserPermission, Object?>(
        path: grantedAtPointer,
        get: (root) => root.grantedAt,
        set: (root, value) => root.copyWith(grantedAt: value as int),
      ),
      _ => null,
    };
  }
}

abstract interface class UserPermissionCopyWith {
  UserPermission call({String? userId, String? permissionId, int? grantedAt});
}

final class _UserPermissionCopyWith implements UserPermissionCopyWith {
  const _UserPermissionCopyWith(this._value);

  final UserPermission _value;

  @override
  UserPermission call({
    Object? userId,
    Object? permissionId,
    Object? grantedAt,
  }) {
    _value;
    return UserPermission.fromTrusted(
      userId: userId == null ? _value.userId : userId as String,
      permissionId: permissionId == null
          ? _value.permissionId
          : permissionId as String,
      grantedAt: grantedAt == null ? _value.grantedAt : grantedAt as int,
    );
  }
}

final class UserPermissionPatch implements ZorphyPatch<UserPermission> {
  UserPermissionPatch({
    PatchValue<String> userId = const PatchValue.unchanged(),
    PatchValue<String> permissionId = const PatchValue.unchanged(),
    PatchValue<int> grantedAt = const PatchValue.unchanged(),
  }) : userId = userId,
       permissionId = permissionId,
       grantedAt = grantedAt;

  final PatchValue<String> userId;

  final PatchValue<String> permissionId;

  final PatchValue<int> grantedAt;

  UserPermissionPatch withUserId(String value) {
    return UserPermissionPatch(
      userId: PatchValue.set(value),
      permissionId: this.permissionId,
      grantedAt: this.grantedAt,
    );
  }

  UserPermissionPatch withPermissionId(String value) {
    return UserPermissionPatch(
      userId: this.userId,
      permissionId: PatchValue.set(value),
      grantedAt: this.grantedAt,
    );
  }

  UserPermissionPatch withGrantedAt(int value) {
    return UserPermissionPatch(
      userId: this.userId,
      permissionId: this.permissionId,
      grantedAt: PatchValue.set(value),
    );
  }

  @override
  bool get isEmpty {
    return userId.isUnchanged &&
        permissionId.isUnchanged &&
        grantedAt.isUnchanged;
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
            ? UserPermission.userIdPointer
            : '${UserPermission.userIdPointer}$pointer',
      );
    }
    for (final pointer in this.permissionId.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? UserPermission.permissionIdPointer
            : '${UserPermission.permissionIdPointer}$pointer',
      );
    }
    for (final pointer in this.grantedAt.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? UserPermission.grantedAtPointer
            : '${UserPermission.grantedAtPointer}$pointer',
      );
    }
    return paths;
  }

  @override
  UserPermission apply(covariant UserPermission target) {
    if (isEmpty) return target;
    return target.copyWith(
      userId: this.userId.isUnchanged ? target.userId : this.userId.valueOrNull,
      permissionId: this.permissionId.isUnchanged
          ? target.permissionId
          : this.permissionId.valueOrNull,
      grantedAt: this.grantedAt.isUnchanged
          ? target.grantedAt
          : this.grantedAt.valueOrNull,
    );
  }

  @override
  UserPermissionPatch compose(ZorphyPatch<UserPermission> next) {
    if (next.isEmpty) return this;
    if (next is! UserPermissionPatch) {
      throw ArgumentError.value(
        next,
        'next',
        'UserPermissionPatch cannot compose ${next.runtimeType}',
      );
    }
    if (isEmpty) return next;
    return UserPermissionPatch(
      userId: next.userId.isUnchanged ? this.userId : next.userId,
      permissionId: next.permissionId.isUnchanged
          ? this.permissionId
          : next.permissionId,
      grantedAt: next.grantedAt.isUnchanged ? this.grantedAt : next.grantedAt,
    );
  }

  @override
  UserPermissionPatch invert(UserPermission before) {
    return UserPermissionPatch(
      userId: this.userId.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.userId),
      permissionId: this.permissionId.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.permissionId),
      grantedAt: this.grantedAt.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.grantedAt),
    );
  }

  @override
  Map<String, Object?> toWire() {
    final wire = <String, Object?>{};
    if (this.userId.isSet) wire['userId'] = this.userId.valueOrNull;
    if (this.permissionId.isSet)
      wire['permissionId'] = this.permissionId.valueOrNull;
    if (this.grantedAt.isSet) wire['grantedAt'] = this.grantedAt.valueOrNull;
    return wire;
  }

  Map<String, Object?> toEnvelope({Object? principalKey}) {
    return <String, Object?>{
      'entityType': 'UserPermission',
      'patchKind': 'UserPermission',
      'principalKey': principalKey,
      'ops': toWire(),
    };
  }

  static UserPermissionPatch diff(
    UserPermission previous,
    UserPermission next,
  ) {
    if (identical(previous, next)) return UserPermissionPatch();
    final patch_userId = previous.userId != next.userId
        ? PatchValue<String>.set(next.userId)
        : const PatchValue<String>.unchanged();
    final patch_permissionId = previous.permissionId != next.permissionId
        ? PatchValue<String>.set(next.permissionId)
        : const PatchValue<String>.unchanged();
    final patch_grantedAt = previous.grantedAt != next.grantedAt
        ? PatchValue<int>.set(next.grantedAt)
        : const PatchValue<int>.unchanged();
    return UserPermissionPatch(
      userId: patch_userId,
      permissionId: patch_permissionId,
      grantedAt: patch_grantedAt,
    );
  }

  static ZorphyBoundaryResult<UserPermissionPatch> fromWire(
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
    PatchValue<int>? grantedAtValue;
    if (ops != null && ops.containsKey('grantedAt')) {
      final Object? rawValue = ZorphyPatchWire.fieldValue(
        ops['grantedAt'],
        '$prefix/grantedAt',
        violations,
      );
      grantedAtValue = (() {
        final grantedAtDecoded = ZorphyPatchWire.as<int>(
          rawValue,
          '$prefix/grantedAt',
          violations,
        );
        return grantedAtDecoded == null
            ? null
            : PatchValue<int>.set(grantedAtDecoded);
      })();
    }
    if (violations.isNotEmpty) {
      return BoundaryErr<UserPermissionPatch>(
        targetType: 'UserPermissionPatch',
        violations: violations,
      );
    }
    return BoundaryOk<UserPermissionPatch>(
      UserPermissionPatch(
        userId: userIdValue ?? const PatchValue<String>.unchanged(),
        permissionId: permissionIdValue ?? const PatchValue<String>.unchanged(),
        grantedAt: grantedAtValue ?? const PatchValue<int>.unchanged(),
      ),
    );
  }
}

class UserPermissionMockData {
  UserPermissionMockData._();

  static UserPermission single({
    int seed = 0,
    int depth = 0,
    UserPermissionKey? key,
  }) {
    return UserPermission.fromTrusted(
      userId: key != null ? key.userId : 'userid-${seed}',
      permissionId: key != null ? key.permissionId : 'permissionid-${seed}',
      grantedAt: seed % 97 + 302,
    );
  }

  static UserPermission? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<UserPermission> list({int count = 10}) {
    return List<UserPermission>.generate(count, (index) => single(seed: index));
  }

  static UserPermissionPatch samplePatch() {
    var patch = UserPermissionPatch();
    patch = patch.withUserId('userid-${0}');
    patch = patch.withPermissionId('permissionid-${0}');
    patch = patch.withGrantedAt(0 % 97 + 302);
    return patch;
  }
}

class UserPermissionWireFixtures {
  UserPermissionWireFixtures._();

  static Map<String, Object?> validMap({int seed = 0}) {
    return UserPermissionMockData.single(seed: seed).toWire();
  }

  static List<Map<String, Object?>> corruptMaps() {
    final base = validMap();
    final maps = <Map<String, Object?>>[];
    maps.add(Map<String, Object?>.of(base)..remove('userId'));
    maps.add(Map<String, Object?>.of(base)..['userId'] = 12345);
    maps.add(Map<String, Object?>.of(base)..remove('permissionId'));
    maps.add(Map<String, Object?>.of(base)..['permissionId'] = 12345);
    maps.add(Map<String, Object?>.of(base)..remove('grantedAt'));
    maps.add(Map<String, Object?>.of(base)..['grantedAt'] = 'not-an-int');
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

/// Typed lenses over [UserPermission] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `UserPermission.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class UserPermissionLenses {
  const UserPermissionLenses();

  ZorphyLens<UserPermission, String> get userId =>
      const ZorphyLens<UserPermission, String>(
        path: UserPermission.userIdPointer,
        get: _getUserId,
        set: _setUserId,
      );

  static String _getUserId(UserPermission root) => root.userId;

  static UserPermission _setUserId(UserPermission root, String value) =>
      root.copyWith(userId: value);

  ZorphyLens<UserPermission, String> get permissionId =>
      const ZorphyLens<UserPermission, String>(
        path: UserPermission.permissionIdPointer,
        get: _getPermissionId,
        set: _setPermissionId,
      );

  static String _getPermissionId(UserPermission root) => root.permissionId;

  static UserPermission _setPermissionId(UserPermission root, String value) =>
      root.copyWith(permissionId: value);

  ZorphyLens<UserPermission, int> get grantedAt =>
      const ZorphyLens<UserPermission, int>(
        path: UserPermission.grantedAtPointer,
        get: _getGrantedAt,
        set: _setGrantedAt,
      );

  static int _getGrantedAt(UserPermission root) => root.grantedAt;

  static UserPermission _setGrantedAt(UserPermission root, int value) =>
      root.copyWith(grantedAt: value);
}

/// Typed field descriptors over [UserPermission] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `UserPermissionFields.all`.
abstract final class UserPermissionFields {
  static const ZorphyField<UserPermission, String> userId =
      ZorphyField<UserPermission, String>(
        name: 'userId',
        jsonKey: 'userId',
        pointer: UserPermission.userIdPointer,
        get: _getUserId,
        set: _setUserId,
      );

  static const ZorphyField<UserPermission, String> permissionId =
      ZorphyField<UserPermission, String>(
        name: 'permissionId',
        jsonKey: 'permissionId',
        pointer: UserPermission.permissionIdPointer,
        get: _getPermissionId,
        set: _setPermissionId,
      );

  static const ZorphyField<UserPermission, int> grantedAt =
      ZorphyField<UserPermission, int>(
        name: 'grantedAt',
        jsonKey: 'grantedAt',
        pointer: UserPermission.grantedAtPointer,
        get: _getGrantedAt,
        set: _setGrantedAt,
      );

  static final List<ZorphyField<UserPermission, Object?>> all =
      List.unmodifiable([
        userId.asObject,
        permissionId.asObject,
        grantedAt.asObject,
      ]);

  static const UserPermissionKeyField key = UserPermissionKeyField();

  static String _getUserId(UserPermission root) => root.userId;

  static UserPermission _setUserId(UserPermission root, String value) =>
      root.copyWith(userId: value);

  static String _getPermissionId(UserPermission root) => root.permissionId;

  static UserPermission _setPermissionId(UserPermission root, String value) =>
      root.copyWith(permissionId: value);

  static int _getGrantedAt(UserPermission root) => root.grantedAt;

  static UserPermission _setGrantedAt(UserPermission root, int value) =>
      root.copyWith(grantedAt: value);
}

/// The composite principal-key field of [UserPermission]
/// (zorphy#997).
final class UserPermissionKeyField {
  const UserPermissionKeyField();

  ZorphyFilter<UserPermission> equals({
    required String userId,
    required String permissionId,
  }) {
    return ZorphyAnd<UserPermission>(<ZorphyFilter<UserPermission>>[
      UserPermissionFields.userId.equals(userId),
      UserPermissionFields.permissionId.equals(permissionId),
    ]);
  }

  ZorphyFilter<UserPermission> isIn(Iterable<UserPermissionKey> keys) {
    return ZorphyOr<UserPermission>([
      for (final key in keys)
        equals(userId: key.userId, permissionId: key.permissionId),
    ]);
  }

  ZorphyKeySort<UserPermission> asc({bool nullsFirst = false}) {
    return ZorphyKeySort<UserPermission>(
      components: [
        UserPermissionFields.userId.asObject,
        UserPermissionFields.permissionId.asObject,
      ],
      nullsFirst: nullsFirst,
    );
  }

  ZorphyKeySort<UserPermission> desc({bool nullsFirst = false}) {
    return ZorphyKeySort<UserPermission>(
      components: [
        UserPermissionFields.userId.asObject,
        UserPermissionFields.permissionId.asObject,
      ],
      descending: true,
      nullsFirst: nullsFirst,
    );
  }
}

/// The reflection-free descriptor for [UserPermission] (issue #251).
final class _UserPermissionDescriptor
    implements
        ZorphyCompositeKeyDescriptor<UserPermission, UserPermissionKey>,
        ZorphyPatchWireDecodable<UserPermission>,
        ZorphyKeyMapDigestible<UserPermission>,
        ZorphyCompositeKeyDigestible<UserPermission, UserPermissionKey> {
  const _UserPermissionDescriptor._();

  static final List<ZorphyDescriptorField<UserPermission, Object?>>
  _descriptorAllFields = [
    (ZorphyDescriptorField<UserPermission, Object?>(
      'userId',
      (entity) => entity.userId,
      (entity, value) => entity.copyWith(userId: value as String),
    )),
    (ZorphyDescriptorField<UserPermission, Object?>(
      'permissionId',
      (entity) => entity.permissionId,
      (entity, value) => entity.copyWith(permissionId: value as String),
    )),
    (ZorphyDescriptorField<UserPermission, Object?>(
      'grantedAt',
      (entity) => entity.grantedAt,
      (entity, value) => entity.copyWith(grantedAt: value as int),
    )),
  ];

  static final List<String> _descriptorPointers = [
    UserPermission.userIdPointer,
    UserPermission.permissionIdPointer,
    UserPermission.grantedAtPointer,
  ];

  static final List<String> _descriptorWirePointers = [
    UserPermission.userIdPointer,
    UserPermission.permissionIdPointer,
    UserPermission.grantedAtPointer,
  ];

  String get typeName {
    return 'UserPermission';
  }

  int get schemaVersion {
    return 1;
  }

  Map<String, Object?> Function(Map<String, Object?> raw, int fromVersion)?
  get migrateWire {
    return null;
  }

  List<ZorphyDescriptorField<UserPermission, Object?>> get principalKeyFields {
    return [
      ZorphyDescriptorField<UserPermission, Object?>(
        'userId',
        (entity) => entity.userId,
        (entity, value) => entity.copyWith(userId: value as String),
      ),
      ZorphyDescriptorField<UserPermission, Object?>(
        'permissionId',
        (entity) => entity.permissionId,
        (entity, value) => entity.copyWith(permissionId: value as String),
      ),
    ];
  }

  Map<String, Object?> encodeKey(UserPermission entity) {
    return <String, Object?>{
      'userId': entity.userId,
      'permissionId': entity.permissionId,
    };
  }

  ZorphyBoundaryResult<void> validateKey(UserPermission entity) {
    final violations = <FieldViolation>[];
    if (violations.isEmpty) return const BoundaryOk<void>(null);
    return BoundaryErr<void>(
      targetType: 'UserPermission',
      violations: List<FieldViolation>.unmodifiable(violations),
    );
  }

  String keyDigest(UserPermission entity) {
    return _keySegment('userId', entity.userId) +
        _keySegment('permissionId', entity.permissionId);
  }

  static String _keySegment(String field, Object? value) {
    final text = value == null ? '' : value.toString();
    final tag = value == null ? '~' : '=';
    return '${field.length}:$field^@$tag${text.length}:$text|';
  }

  String keyDigestOf(UserPermissionKey key) {
    return _keySegment('userId', key.userId) +
        _keySegment('permissionId', key.permissionId);
  }

  Object? keyComponent(UserPermission entity, String field) {
    switch (field) {
      case 'userId':
        return entity.userId;
      case 'permissionId':
        return entity.permissionId;
    }
    return null;
  }

  ZorphyBoundaryResult<UserPermissionKey> decodeKey(Map<String, Object?> key) {
    final violations = <FieldViolation>[];
    final c0 = key['userId'];
    if (c0 is! String) {
      violations.add(
        FieldViolation(
          path: UserPermission.userIdPointer,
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
          path: UserPermission.permissionIdPointer,
          expected: 'String',
          actual: c1 == null ? 'null' : c1.runtimeType.toString(),
          code: c1 == null ? 'missing_principal_key' : 'invalid_principal_key',
        ),
      );
    }
    if (violations.isNotEmpty) {
      return BoundaryErr(
        targetType: 'UserPermission',
        violations: List<FieldViolation>.unmodifiable(violations),
      );
    }
    return BoundaryOk((userId: c0 as String, permissionId: c1 as String));
  }

  List<ZorphyDescriptorField<UserPermission, Object?>> get fields {
    return [
      ZorphyDescriptorField<UserPermission, Object?>(
        'userId',
        (entity) => entity.userId,
        (entity, value) => entity.copyWith(userId: value as String),
      ),
      ZorphyDescriptorField<UserPermission, Object?>(
        'permissionId',
        (entity) => entity.permissionId,
        (entity, value) => entity.copyWith(permissionId: value as String),
      ),
      ZorphyDescriptorField<UserPermission, Object?>(
        'grantedAt',
        (entity) => entity.grantedAt,
        (entity, value) => entity.copyWith(grantedAt: value as int),
      ),
    ];
  }

  List<ZorphyIndex<UserPermission>> get indexes {
    return const <ZorphyIndex<UserPermission>>[];
  }

  ZorphyPatch<UserPermission> diff(
    UserPermission previous,
    UserPermission next,
  ) {
    return UserPermissionPatch.diff(previous, next);
  }

  UserPermission applyPatch(
    UserPermission entity,
    ZorphyPatch<UserPermission> patch,
  ) {
    return patch.apply(entity);
  }

  Map<String, Object?> toWire(UserPermission entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<UserPermission> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return UserPermission.fromWire(raw, mode: mode);
  }

  ZorphyBoundaryResult<ZorphyPatch<UserPermission>> patchFromWire(
    Map<String, Object?> raw,
  ) {
    return UserPermissionPatch.fromWire(raw)
        .fold<ZorphyBoundaryResult<ZorphyPatch<UserPermission>>>(
          (value) => BoundaryOk<ZorphyPatch<UserPermission>>(value),
          (error) => BoundaryErr<ZorphyPatch<UserPermission>>(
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
            _keySegment('permissionId', value.permissionId),
      ),
      (error) => BoundaryErr<String>(
        targetType: error.targetType,
        violations: error.violations,
      ),
    );
  }

  ZorphyDescriptorField<UserPermission, Object?>? fieldByPath(
    String jsonPointer,
  ) {
    return _descriptorByPointer(jsonPointer);
  }

  Set<String> conflictingPaths(
    ZorphyPatch<UserPermission> a,
    ZorphyPatch<UserPermission> b,
  ) {
    return a.conflictingPaths(b);
  }

  ZorphyPatch<UserPermission> composePatches(
    ZorphyPatch<UserPermission> base,
    ZorphyPatch<UserPermission> next,
  ) {
    return base.compose(next);
  }

  static ZorphyDescriptorField<UserPermission, Object?>? _descriptorByPointer(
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
