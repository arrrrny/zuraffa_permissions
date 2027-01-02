import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions_platform_interface/zuraffa_permissions_platform_interface.dart';

import '../../domain/entities/enums/permission_status.dart';
import '../../domain/entities/permission_request_result/permission_request_result.dart';
import '../../domain/permission/permission_port.dart';

/// Bridges a [ZuraffaPermissionsPlatform] native implementation onto the
/// package's pure-Dart [PermissionPort], so apps register the real platform
/// stack with the same DI seam as the in-memory tests:
///
/// ```dart
/// final module = PermissionsModule(_port: MethodChannelPermissionAdapter());
/// ```
///
/// Wire-status strings map onto the typed [PermissionStatus] enum; an
/// unknown wire value degrades to `undetermined` (forward-compatible: a
/// newer native SDK introducing a status never crashes older apps).
///
/// Every boundary call runs under [ZfaPlatformCallGuard]: a channel error, a
/// missing native registration or any other thrown error is classified by
/// the kernel taxonomy into a typed [AppFailure] (never a raw exception),
/// and a cancelled context answers its typed failure.
///
/// A native `PlatformException` therefore answers one canonical shape
/// (`unexpected` / [zfaPlatformChannelErrorCode]) regardless of its code, and
/// a missing registration answers `not_found` /
/// [zfaPlatformMissingPluginCode]. The permission-specific codes the
/// pre-move adapter used to map (`permission_denied` → `policyDenied`,
/// `timeout` → `timeout`) no longer reshape the failure: this package is
/// pure Dart, so it cannot catch Flutter's exception type to read the code.
/// The move's changelog entry records the change for consumers.
class MethodChannelPermissionAdapter implements PermissionPort {
  /// The platform instance backing this adapter (defaults to
  /// [ZuraffaPermissionsPlatform.instance]).
  final ZuraffaPermissionsPlatform platform;

  MethodChannelPermissionAdapter({ZuraffaPermissionsPlatform? platform})
    : platform = platform ?? ZuraffaPermissionsPlatform.instance;

  /// One stateless guard for every boundary call: it checks the context
  /// before and after the await, bounds the call by the context's deadline
  /// and maps anything thrown into a typed failure
  /// (arrrrny/zuraffa_core#362).
  static const ZfaPlatformCallGuard _guard = ZfaPlatformCallGuard();

  @override
  Future<Result<PermissionStatus, AppFailure>> check(
    String scope,
    ZfaContext context,
  ) => _guard.run(() async {
    final statuses = await platform.checkPermissions([scope]);
    return _toStatus(statuses[scope]);
  }, context: context);

  @override
  Future<Result<PermissionRequestResult, AppFailure>> request(
    String scope,
    ZfaContext context,
  ) => _guard.run(() async {
    final statuses = await platform.requestPermissions([scope]);
    return PermissionRequestResult.fromTrusted(
      scope: scope,
      status: _toStatus(statuses[scope]),
      requestedAt: DateTime.now().millisecondsSinceEpoch,
    );
  }, context: context);

  @override
  Future<Result<bool, AppFailure>> openSettings(ZfaContext context) =>
      _guard.run(platform.openSettings, context: context);

  @override
  Future<void> dispose() async {
    try {
      await platform.dispose();
    } on Object {
      // The ZfaPlatformPort contract is idempotent and never throws; a
      // platform that violates it must not propagate into teardown.
    }
  }

  static PermissionStatus _toStatus(String? wire) {
    switch (wire) {
      case PermissionWireStatus.granted:
        return PermissionStatus.granted;
      case PermissionWireStatus.denied:
        return PermissionStatus.denied;
      case PermissionWireStatus.permanentlyDenied:
        return PermissionStatus.permanentlyDenied;
      case PermissionWireStatus.restricted:
        return PermissionStatus.restricted;
      case PermissionWireStatus.limited:
        return PermissionStatus.limited;
      default:
        return PermissionStatus.undetermined;
    }
  }
}
