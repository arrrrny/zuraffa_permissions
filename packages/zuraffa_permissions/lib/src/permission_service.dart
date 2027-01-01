import 'dart:async';

import 'package:zuraffa_core/zuraffa_core.dart';

import 'data/permission/in_memory_permission_adapter.dart';
import 'data/scopes/built_in_permission_scopes.dart';
import 'domain/entities/enums/permission_status.dart';
import 'domain/entities/permission_request_result/permission_request_result.dart';
import 'domain/entities/permission_scope/permission_scope.dart';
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
    : port = port ?? defaultPermissionPort(),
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
  Result<List<PermissionScope>, AppFailure> scopes(ZfaContext context) {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    return Ok(registry.all.toList());
  }
}

/// The process-wide platform port slot for the real OS adapter
/// (`ZfaPlatformPortRegistry`, arrrrny/zuraffa_core#362).
///
/// A federated platform package registers its adapter here from
/// `registerWith()` (Flutter runs it at app start):
///
/// ```dart
/// registerPlatformPermissionPort(MethodChannelPermissionAdapter.new);
/// ```
///
/// Until one does, the registry holds [_UnregisteredPermissionPort] and
/// [defaultPermissionPort] answers a fresh [InMemoryPermissionAdapter] per
/// read. The registry (rather than the mutable factory variable it replaces)
/// makes that state resettable: `resetPlatformPermissionPort()` disposes the
/// registered port and the next read starts clean.
///
/// The registry itself is private. Callers get the read-only
/// [PermissionPlatformPorts] facade, so a direct `register` /
/// `resetForTesting` / `dispose` cannot desync the module's
/// `_registeredPlatformPort` / `_platformPortFactory` bookkeeping behind its
/// back; every mutation goes through the functions below, which keep the two
/// in step.
final ZfaPlatformPortRegistry<PermissionPort> _permissionPlatformPorts =
    ZfaPlatformPortRegistry<PermissionPort>(_createPermissionPort);

/// Read-only view of the process-wide permission platform port.
///
/// Exposes only [port]; the registry's mutators (`register`,
/// `resetForTesting`, `dispose`) are not reachable through it, so a caller
/// cannot desync [registeredPlatformPort] or the registration bookkeeping by
/// calling them directly.
final class PermissionPlatformPorts {
  /// The registered platform port, created on first read and cached.
  PermissionPort get port => _permissionPlatformPorts.port;
}

/// The process-wide permission platform port, as a read-only view.
final PermissionPlatformPorts permissionPlatformPorts =
    PermissionPlatformPorts();

/// The platform package's registered factory, kept beside the registry.
///
/// A registry's lazy factory is fixed at construction, so a reset (which
/// forgets the cached port) would fall back to the in-memory adapter and
/// silently lose the OS permission adapter for every later consumer.
/// Re-reading this factory on every create makes the platform port come back
/// after a reset.
PermissionPort Function()? _platformPortFactory;

PermissionPort _createPermissionPort() {
  final created = _platformPortFactory?.call() ?? _UnregisteredPermissionPort();
  if (created is! _UnregisteredPermissionPort) {
    // A lazy rebuild is a live platform port too: record it so a later
    // register/release names it instead of leaking it.
    _registeredPlatformPort = created;
  }
  return created;
}

/// The registry's placeholder for "no platform adapter registered": it is
/// swapped for a fresh [InMemoryPermissionAdapter] on every read, because the
/// in-memory adapter carries mutable state and must never be shared
/// process-wide.
final class _UnregisteredPermissionPort extends InMemoryPermissionAdapter {}

/// The registry's live platform port, kept in step with its cache.
///
/// [_createPermissionPort] records every platform port it builds (the
/// [_UnregisteredPermissionPort] placeholder excluded), so the field never
/// drifts behind a lazy rebuild, and every release clears it before awaiting
/// the dispose.
PermissionPort? _registeredPlatformPort;

/// Called by a platform package at registration time to supply the real
/// [PermissionPort] (bridged onto its native [ZuraffaPermissionsPlatform]).
///
/// Re-registering replaces the port and releases the one it replaced:
/// `ZfaPlatformPortRegistry.register` deliberately does not dispose. The
/// process-wide state is mutated only after the registry accepted [next], so
/// a register against a closed registry releases [next] and changes nothing.
void registerPlatformPermissionPort(PermissionPort Function() factory) {
  final next = factory();
  try {
    _permissionPlatformPorts.register(next);
  } catch (_) {
    unawaited(next.dispose());
    rethrow;
  }
  final previous = _registeredPlatformPort;
  _platformPortFactory = factory;
  _registeredPlatformPort = next;
  if (previous != null && !identical(previous, next)) {
    unawaited(previous.dispose());
  }
}

/// Releases the registered platform port and forgets it.
///
/// The registry stays open and [_platformPortFactory] survives, so the next
/// read rebuilds the platform adapter instead of silently downgrading to the
/// in-memory default. The probe is cleared before the await: even when the
/// registry is already closed (the reset throws), it never reports a port the
/// registry just released.
Future<void> resetPlatformPermissionPort() async {
  _registeredPlatformPort = null;
  await _permissionPlatformPorts.resetForTesting();
}

/// The registered platform port while one is live, `null` after a release.
PermissionPort? get registeredPlatformPort => _registeredPlatformPort;

/// Forgets the platform registration entirely (test teardown / profile
/// switch): unlike a reset, the next read answers the in-memory default
/// because no factory is left to rebuild the OS adapter.
Future<void> clearPlatformPermissionPort() async {
  try {
    await resetPlatformPermissionPort();
  } finally {
    _platformPortFactory = null;
  }
}

/// The default [PermissionPort] when the caller injects none: the platform
/// package's real adapter if one registered, otherwise a fresh in-memory
/// default.
PermissionPort defaultPermissionPort() {
  final port = _permissionPlatformPorts.port;
  return port is _UnregisteredPermissionPort
      ? InMemoryPermissionAdapter()
      : port;
}
