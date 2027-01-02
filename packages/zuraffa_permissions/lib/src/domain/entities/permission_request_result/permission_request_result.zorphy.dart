// dart format width=80
part of 'permission_request_result.dart';

// ignore_for_file: type=lint
final class PermissionRequestResult
    implements ZorphyValueBase, ZorphyBoundedWireEncodable {
  const PermissionRequestResult.fromTrusted({
    required this.scope,
    required this.status,
    required this.requestedAt,
  });

  final String scope;

  final PermissionStatus status;

  final int requestedAt;

  static const PermissionRequestResultLenses lenses =
      PermissionRequestResultLenses();

  static const ZorphyValueDescriptor<PermissionRequestResult> descriptor =
      _PermissionRequestResultDescriptor._();

  static const String scopePointer = '/scope';

  static const String statusPointer = '/status';

  static const String requestedAtPointer = '/requestedAt';

  PermissionRequestResultCopyWith get copyWith =>
      _PermissionRequestResultCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PermissionRequestResult &&
        this.scope == other.scope &&
        this.status == other.status &&
        this.requestedAt == other.requestedAt;
  }

  @override
  int get hashCode => Object.hashAll([scope, status, requestedAt]);

  @override
  String toString() =>
      'PermissionRequestResult(scope: ${scope}, status: ${status}, requestedAt: ${requestedAt})';

  static ZorphyBoundaryResult<PermissionRequestResult> fromWire(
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
      return BoundaryErr<PermissionRequestResult>(
        targetType: 'PermissionRequestResult',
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
        if (!<String>{'scope', 'status', 'requestedAt'}.contains(key)) {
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
    final Object? raw_scope = rawMap['scope'];
    final String? _scope = _boundaryAs<String>(
      raw_scope,
      scopePointer,
      violations,
    );
    final Object? raw_status = rawMap['status'];
    final PermissionStatus? _status =
        ZorphyPatchWire.enumByName<PermissionStatus>(
          PermissionStatus.values,
          raw_status,
          statusPointer,
          violations,
        );
    final Object? raw_requestedAt = rawMap['requestedAt'];
    final int? _requestedAt = _boundaryAs<int>(
      raw_requestedAt,
      requestedAtPointer,
      violations,
    );
    if (violations.isNotEmpty) {
      return BoundaryErr<PermissionRequestResult>(
        targetType: 'PermissionRequestResult',
        violations: violations,
      );
    }
    return BoundaryOk<PermissionRequestResult>(
      PermissionRequestResult.fromTrusted(
        scope: _scope!,
        status: _status!,
        requestedAt: _requestedAt!,
      ),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding PermissionRequestResult',
      );
    }
    final map = <String, Object?>{};
    map['scope'] = this.scope;
    map['status'] = EnumName(this.status).name;
    map['requestedAt'] = this.requestedAt;
    return map;
  }

  static ZorphyBoundaryResult<PermissionRequestResult> fromJson(
    Map<String, dynamic> json,
  ) {
    return PermissionRequestResult.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [PermissionRequestResult].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<PermissionRequestResult, Object?>? resolvePath(
    String pointer,
  ) {
    return switch (pointer) {
      scopePointer => ZorphyLens<PermissionRequestResult, Object?>(
        path: scopePointer,
        get: (root) => root.scope,
        set: (root, value) => root.copyWith(scope: value as String),
      ),
      statusPointer => ZorphyLens<PermissionRequestResult, Object?>(
        path: statusPointer,
        get: (root) => root.status,
        set: (root, value) => root.copyWith(status: value as PermissionStatus),
      ),
      requestedAtPointer => ZorphyLens<PermissionRequestResult, Object?>(
        path: requestedAtPointer,
        get: (root) => root.requestedAt,
        set: (root, value) => root.copyWith(requestedAt: value as int),
      ),
      _ => null,
    };
  }
}

abstract interface class PermissionRequestResultCopyWith {
  PermissionRequestResult call({
    String? scope,
    PermissionStatus? status,
    int? requestedAt,
  });
}

final class _PermissionRequestResultCopyWith
    implements PermissionRequestResultCopyWith {
  const _PermissionRequestResultCopyWith(this._value);

  final PermissionRequestResult _value;

  @override
  PermissionRequestResult call({
    Object? scope,
    Object? status,
    Object? requestedAt,
  }) {
    _value;
    return PermissionRequestResult.fromTrusted(
      scope: scope == null ? _value.scope : scope as String,
      status: status == null ? _value.status : status as PermissionStatus,
      requestedAt: requestedAt == null
          ? _value.requestedAt
          : requestedAt as int,
    );
  }
}

class PermissionRequestResultMockData {
  PermissionRequestResultMockData._();

  static PermissionRequestResult single({int seed = 0, int depth = 0}) {
    return PermissionRequestResult.fromTrusted(
      scope: 'scope-${seed}',
      status: PermissionStatus.values[seed % PermissionStatus.values.length],
      requestedAt: seed % 97 + 609,
    );
  }

  static PermissionRequestResult? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<PermissionRequestResult> list({int count = 10}) {
    return List<PermissionRequestResult>.generate(
      count,
      (index) => single(seed: index),
    );
  }
}

class PermissionRequestResultWireFixtures {
  PermissionRequestResultWireFixtures._();

  static Map<String, Object?> validMap({int seed = 0}) {
    return PermissionRequestResultMockData.single(seed: seed).toWire();
  }

  static List<Map<String, Object?>> corruptMaps() {
    final base = validMap();
    final maps = <Map<String, Object?>>[];
    maps.add(Map<String, Object?>.of(base)..remove('scope'));
    maps.add(Map<String, Object?>.of(base)..['scope'] = 12345);
    maps.add(Map<String, Object?>.of(base)..remove('status'));
    maps.add(Map<String, Object?>.of(base)..remove('requestedAt'));
    maps.add(Map<String, Object?>.of(base)..['requestedAt'] = 'not-an-int');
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

/// Typed lenses over [PermissionRequestResult] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `PermissionRequestResult.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class PermissionRequestResultLenses {
  const PermissionRequestResultLenses();

  ZorphyLens<PermissionRequestResult, String> get scope =>
      const ZorphyLens<PermissionRequestResult, String>(
        path: PermissionRequestResult.scopePointer,
        get: _getScope,
        set: _setScope,
      );

  static String _getScope(PermissionRequestResult root) => root.scope;

  static PermissionRequestResult _setScope(
    PermissionRequestResult root,
    String value,
  ) => root.copyWith(scope: value);

  ZorphyLens<PermissionRequestResult, PermissionStatus> get status =>
      const ZorphyLens<PermissionRequestResult, PermissionStatus>(
        path: PermissionRequestResult.statusPointer,
        get: _getStatus,
        set: _setStatus,
      );

  static PermissionStatus _getStatus(PermissionRequestResult root) =>
      root.status;

  static PermissionRequestResult _setStatus(
    PermissionRequestResult root,
    PermissionStatus value,
  ) => root.copyWith(status: value);

  ZorphyLens<PermissionRequestResult, int> get requestedAt =>
      const ZorphyLens<PermissionRequestResult, int>(
        path: PermissionRequestResult.requestedAtPointer,
        get: _getRequestedAt,
        set: _setRequestedAt,
      );

  static int _getRequestedAt(PermissionRequestResult root) => root.requestedAt;

  static PermissionRequestResult _setRequestedAt(
    PermissionRequestResult root,
    int value,
  ) => root.copyWith(requestedAt: value);
}

/// Typed field descriptors over [PermissionRequestResult] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `PermissionRequestResultFields.all`.
abstract final class PermissionRequestResultFields {
  static const ZorphyField<PermissionRequestResult, String> scope =
      ZorphyField<PermissionRequestResult, String>(
        name: 'scope',
        jsonKey: 'scope',
        pointer: PermissionRequestResult.scopePointer,
        get: _getScope,
        set: _setScope,
      );

  static const ZorphyField<PermissionRequestResult, PermissionStatus> status =
      ZorphyField<PermissionRequestResult, PermissionStatus>(
        name: 'status',
        jsonKey: 'status',
        pointer: PermissionRequestResult.statusPointer,
        get: _getStatus,
        set: _setStatus,
      );

  static const ZorphyField<PermissionRequestResult, int> requestedAt =
      ZorphyField<PermissionRequestResult, int>(
        name: 'requestedAt',
        jsonKey: 'requestedAt',
        pointer: PermissionRequestResult.requestedAtPointer,
        get: _getRequestedAt,
        set: _setRequestedAt,
      );

  static final List<ZorphyField<PermissionRequestResult, Object?>> all =
      List.unmodifiable([
        scope.asObject,
        status.asObject,
        requestedAt.asObject,
      ]);

  static String _getScope(PermissionRequestResult root) => root.scope;

  static PermissionRequestResult _setScope(
    PermissionRequestResult root,
    String value,
  ) => root.copyWith(scope: value);

  static PermissionStatus _getStatus(PermissionRequestResult root) =>
      root.status;

  static PermissionRequestResult _setStatus(
    PermissionRequestResult root,
    PermissionStatus value,
  ) => root.copyWith(status: value);

  static int _getRequestedAt(PermissionRequestResult root) => root.requestedAt;

  static PermissionRequestResult _setRequestedAt(
    PermissionRequestResult root,
    int value,
  ) => root.copyWith(requestedAt: value);
}

/// The reflection-free value descriptor for [PermissionRequestResult] (arrrrny/zorphy#1167).
final class _PermissionRequestResultDescriptor
    implements ZorphyValueDescriptor<PermissionRequestResult> {
  const _PermissionRequestResultDescriptor._();

  static final List<ZorphyDescriptorField<PermissionRequestResult, Object?>>
  _descriptorAllFields = [
    (ZorphyDescriptorField<PermissionRequestResult, Object?>(
      'scope',
      (entity) => entity.scope,
      (entity, value) => entity.copyWith(scope: value as String),
    )),
    (ZorphyDescriptorField<PermissionRequestResult, Object?>(
      'status',
      (entity) => entity.status,
      (entity, value) => entity.copyWith(status: value as PermissionStatus),
    )),
    (ZorphyDescriptorField<PermissionRequestResult, Object?>(
      'requestedAt',
      (entity) => entity.requestedAt,
      (entity, value) => entity.copyWith(requestedAt: value as int),
    )),
  ];

  static final List<String> _descriptorPointers = [
    PermissionRequestResult.scopePointer,
    PermissionRequestResult.statusPointer,
    PermissionRequestResult.requestedAtPointer,
  ];

  static final List<String> _descriptorWirePointers = [
    PermissionRequestResult.scopePointer,
    PermissionRequestResult.statusPointer,
    PermissionRequestResult.requestedAtPointer,
  ];

  String get typeName {
    return 'PermissionRequestResult';
  }

  List<ZorphyDescriptorField<PermissionRequestResult, Object?>> get fields {
    return [
      ZorphyDescriptorField<PermissionRequestResult, Object?>(
        'scope',
        (entity) => entity.scope,
        (entity, value) => entity.copyWith(scope: value as String),
      ),
      ZorphyDescriptorField<PermissionRequestResult, Object?>(
        'status',
        (entity) => entity.status,
        (entity, value) => entity.copyWith(status: value as PermissionStatus),
      ),
      ZorphyDescriptorField<PermissionRequestResult, Object?>(
        'requestedAt',
        (entity) => entity.requestedAt,
        (entity, value) => entity.copyWith(requestedAt: value as int),
      ),
    ];
  }

  Map<String, Object?> toWire(PermissionRequestResult entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<PermissionRequestResult> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return PermissionRequestResult.fromWire(raw, mode: mode);
  }

  ZorphyDescriptorField<PermissionRequestResult, Object?>? fieldByPath(
    String jsonPointer,
  ) {
    return _descriptorByPointer(jsonPointer);
  }

  static ZorphyDescriptorField<PermissionRequestResult, Object?>?
  _descriptorByPointer(String pointer) {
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
