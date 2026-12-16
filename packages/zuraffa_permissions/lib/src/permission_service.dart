import 'package:zuraffa_core/zuraffa_core.dart';

import 'data/permission/in_memory_permission_adapter.dart';
import 'domain/entities/enums/permission_status.dart';
import 'domain/entities/permission_request_result/permission_request_result.dart';
import 'domain/entities/permission_scope/permission_scope.dart';
import 'domain/entities/scopes/built_in_permission_scopes.dart';
import 'domain/permission/permission_port.dart';

export 'domain/permission/permission_port.dart';

/// Registry of known permission scopes: the eleven built-ins plus any custom
/// scopes applications register (FR-004) — the SessionPresetRegistry
/// pattern applied to permissions.
class PermissionScopeRegistry {
  final Map<String, PermissionScope> _scopes = {};

  PermissionScopeRegistry({Iterable<PermissionScope> additional = const []}) {
    for (final scope in BuiltInPermissionScopes.all) {
      _scopes[scope.id] = scope;
    }
    for (final scope in additional) {
      register(scope);
    }
  }

  /// A registry with only the built-in scopes.
  factory PermissionScopeRegistry.withBuiltIns() => PermissionScopeRegistry();

  /// Registers a custom scope; duplicate ids are rejected with a typed
  /// [AppFailure] so one domain cannot silently shadow another's scope.
  ///
  /// This is a synchronous wiring-time API: it throws (fail-fast) instead of
  /// returning an [Err] because a constructor has no caller to hand a
  /// `Result` back to, and a silently ignored `Err` would resurrect the
  /// shadowing this check exists to prevent.
  void register(PermissionScope scope) {
    if (_scopes.containsKey(scope.id)) {
      throw AppFailure.unexpected(
        message: 'A permission scope "${scope.id}" is already registered.',
        code: 'duplicate_scope',
      );
    }
    _scopes[scope.id] = scope;
  }

  /// Looks up a scope by id, or `null` when unknown.
  PermissionScope? lookup(String id) => _scopes[id];

  /// Whether [id] is a registered scope.
  bool contains(String id) => _scopes.containsKey(id);

  /// All registered scopes.
  Iterable<PermissionScope> get all => List.unmodifiable(_scopes.values);
}

/// The app-facing permission service: the port plus scope discovery.
///
/// ```dart
/// final permissions = PermissionService(
///   port: InMemoryPermissionAdapter(),
/// );
/// final result = await permissions.request('camera', context);
/// ```
class PermissionService {
  /// The platform adapter (or the in-memory default in tests).
  final PermissionPort port;

  /// Registry consulted for scope metadata.
  final PermissionScopeRegistry registry;

  PermissionService({PermissionPort? port, PermissionScopeRegistry? registry})
    : port = port ?? _defaultPermissionPort(),
      registry = registry ?? PermissionScopeRegistry.withBuiltIns();

  /// Current status of [scopeId] without prompting.
  Future<Result<PermissionStatus, AppFailure>> check(
    String scopeId,
    ZfaContext context,
  ) => port.check(scopeId, context);

  /// Requests [scopeId]; an unknown scope is a typed error (a typo in
  /// your own scope wiring should fail fast, not silently "succeed").
  Future<Result<PermissionRequestResult, AppFailure>> request(
    String scopeId,
    ZfaContext context,
  ) {
    if (!registry.contains(scopeId)) {
      return Future.value(
        Err(
          AppFailure.unexpected(
            message: 'No permission scope registered under "$scopeId".',
            code: 'unknown_scope',
          ),
        ),
      );
    }
    return port.request(scopeId, context);
  }

  /// Opens OS settings; returns whether it could be launched.
  Future<Result<bool, AppFailure>> openSettings(ZfaContext context) =>
      port.openSettings(context);

  /// All registered scopes (built-ins + customs).
  Iterable<PermissionScope> get scopes => registry.all;

  /// Releases the [port] this service was built on.
  ///
  /// The service is a thin view over its port, so releasing it means releasing
  /// the port. The platform registry keeps its slot: call
  /// [ZfaPlatformPortRegistry.resetForTesting] to forget the released port.
  Future<void> dispose() => port.dispose();
}

/// The single typed slot for the platform [PermissionPort]
/// (`zuraffa_core#362`).
///
/// `zuraffa_permissions_android` / `_ios` / `_macos` register their real
/// adapter here from `registerWith()` (which Flutter runs when the app
/// starts). Until one does, the slot creates [InMemoryPermissionAdapter] —
/// so the package stays pure Dart and tests without a platform (FR-006) —
/// and consumers can still inject a custom [PermissionPort].
///
/// The registry owns the lifecycle: [ZfaPlatformPortRegistry.resetForTesting]
/// releases and forgets the current port between tests, and
/// [ZfaPlatformPortRegistry.dispose] closes it for good.
final ZfaPlatformPortRegistry<PermissionPort> permissionPorts =
    ZfaPlatformPortRegistry<PermissionPort>(InMemoryPermissionAdapter.new);

/// Called by a platform package at registration time to supply the real
/// [PermissionPort] (bridged onto its native [ZuraffaPermissionsPlatform]).
void setPlatformPermissionPortFactory(PermissionPort Function() factory) {
  permissionPorts.register(factory());
}

/// The default [PermissionPort] when the caller injects none: the registered
/// platform adapter if one registered, otherwise the in-memory default.
PermissionPort _defaultPermissionPort() => permissionPorts.port;
