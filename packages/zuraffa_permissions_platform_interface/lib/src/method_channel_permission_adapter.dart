import 'package:flutter/services.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';

import 'permission_platform_interface.dart';

/// Bridges the [ZuraffaPermissionsPlatform] native implementation onto
/// the package's pure-Dart [PermissionPort], so apps register the
/// real platform stack with the same DI seam as the in-memory tests:
///
/// ```dart
/// final module = PermissionsModule(port: MethodChannelPermissionAdapter());
/// ```
///
/// Wire-status strings map onto the typed [PermissionStatus] enum; an
/// unknown wire value degrades to `undetermined` (forward-compatible: a
/// newer native SDK introducing a status never crashes older apps).
/// Every call runs under [ZfaPlatformCallGuard] (`zuraffa_core#362`): the
/// context is checked before and after the await, a deadline bounds it, and
/// the returned future never completes with an error. A channel failure is
/// mapped at this boundary into a typed [AppFailure] — a `PlatformException`,
/// a `MissingPluginException` (no native handler registered) or any other
/// thrown `Exception` never escapes as a raw exception.
class MethodChannelPermissionAdapter implements PermissionPort {
  /// The platform instance backing this adapter (defaults to
  /// [ZuraffaPermissionsPlatform.instance]).
  final ZuraffaPermissionsPlatform platform;

  /// The guarded-invocation seam every call goes through.
  final ZfaPlatformCallGuard guard;

  MethodChannelPermissionAdapter({
    ZuraffaPermissionsPlatform? platform,
    this.guard = const ZfaPlatformCallGuard(),
  }) : platform = platform ?? ZuraffaPermissionsPlatform.instance;

  @override
  Future<void> dispose() async {
    // The adapter owns no native handle: the platform instance's lifecycle is
    // owned by ZuraffaPermissionsPlatform.ports.
  }

  @override
  Future<Result<PermissionStatus, AppFailure>> check(
    String scope,
    ZfaContext context,
  ) {
    return _run(() async {
      final statuses = await platform.checkPermissions([scope]);
      return _toStatus(statuses[scope]);
    }, context);
  }

  @override
  Future<Result<PermissionRequestResult, AppFailure>> request(
    String scope,
    ZfaContext context,
  ) {
    return _run(() async {
      final statuses = await platform.requestPermissions([scope]);
      return PermissionRequestResult.fromTrusted(
        scope: scope,
        status: _toStatus(statuses[scope]),
        requestedAt: DateTime.now().millisecondsSinceEpoch,
      );
    }, context);
  }

  @override
  Future<Result<bool, AppFailure>> openSettings(ZfaContext context) {
    return _run(platform.openSettings, context);
  }

  /// Runs [body] under [context] through the canonical call guard and
  /// classifies every failure into the permission vocabulary.
  ///
  /// The guard owns the context dimensions (pre-flight abort, deadline,
  /// post-flight discard). This boundary owns the native-code taxonomy: a
  /// mapped [AppFailure] is thrown inside the closure and the guard's
  /// [ZfaPlatformFailureMapper] returns an existing [AppFailure] unchanged
  /// (idempotent), so the native code survives.
  Future<Result<T, AppFailure>> _run<T>(
    Future<T> Function() body,
    ZfaContext context,
  ) {
    return guard.run(() async {
      try {
        return await body();
      } on PlatformException catch (error) {
        throw mapPlatformException(error);
      } on MissingPluginException catch (error) {
        throw mapMissingPluginException(error);
      } on AppFailure {
        rethrow;
      } on ZfaContextAbortedException {
        rethrow;
      } on Exception catch (error) {
        throw AppFailure.unexpected(
          message: 'Permission channel failed: $error',
          code: 'channel_error',
        );
      }
    }, context: context);
  }

  /// Maps a native channel error onto the v8 failure vocabulary.
  ///
  /// The permission port has no dedicated `PermissionDeniedFailure` /
  /// `UnavailableFailure` variants in `zuraffa_core`, so a refusal becomes
  /// [AppFailure.policyDenied], an unresponsive platform becomes
  /// [AppFailure.timeout], and anything else is surfaced as
  /// [AppFailure.unexpected] carrying the native code and message.
  static AppFailure mapPlatformException(PlatformException error) {
    final message = error.message ?? 'Native permission channel failed.';
    switch (error.code) {
      case 'permission_denied':
      case 'permanently_denied':
        return AppFailure.policyDenied(message: message, code: error.code);
      case 'timeout':
        return AppFailure.timeout(message: message, code: error.code);
      default:
        return AppFailure.unexpected(message: message, code: error.code);
    }
  }

  /// Maps a missing native registration onto the v8 failure vocabulary.
  ///
  /// `MethodChannel.invokeMethod` throws [MissingPluginException] when no
  /// handler is registered (desktop/web, or a federated package that never
  /// registered), which is a platform failure like any other.
  static AppFailure mapMissingPluginException(MissingPluginException error) {
    return AppFailure.unexpected(
      message:
          error.message ??
          'No permission platform implementation is registered.',
      code: 'missing_plugin',
    );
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
