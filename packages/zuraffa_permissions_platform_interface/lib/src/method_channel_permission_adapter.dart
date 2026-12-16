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
/// unknown wire value degrades to `undetermined` (forward-compatible:
/// a newer native SDK introducing a status never crashes older apps).
/// A channel failure is mapped at this boundary into a typed [AppFailure] —
/// a `PlatformException`, a `MissingPluginException` (no native handler
/// registered) or any other thrown error never escapes as a raw exception,
/// and a cancelled context answers its typed failure instead of throwing.
class MethodChannelPermissionAdapter implements PermissionPort {
  /// The platform instance backing this adapter (defaults to
  /// [ZuraffaPermissionsPlatform.instance]).
  final ZuraffaPermissionsPlatform platform;

  MethodChannelPermissionAdapter({ZuraffaPermissionsPlatform? platform})
    : platform = platform ?? ZuraffaPermissionsPlatform.instance;

  /// One stateless guard for every boundary call: it checks the context
  /// before and after the await, bounds the call by the context's deadline and
  /// maps anything thrown into a typed failure, so these methods never
  /// complete with an error (arrrrny/zuraffa_core#362).
  static const ZfaPlatformCallGuard _guard = ZfaPlatformCallGuard();

  @override
  Future<Result<PermissionStatus, AppFailure>> check(
    String scope,
    ZfaContext context,
  ) => _guard.run(() async {
    final statuses = await _call(() => platform.checkPermissions([scope]));
    return _toStatus(statuses[scope]);
  }, context: context);

  @override
  Future<Result<PermissionRequestResult, AppFailure>> request(
    String scope,
    ZfaContext context,
  ) => _guard.run(() async {
    final statuses = await _call(() => platform.requestPermissions([scope]));
    return PermissionRequestResult.fromTrusted(
      scope: scope,
      status: _toStatus(statuses[scope]),
      requestedAt: DateTime.now().millisecondsSinceEpoch,
    );
  }, context: context);

  @override
  Future<Result<bool, AppFailure>> openSettings(ZfaContext context) =>
      _guard.run(() => _call(platform.openSettings), context: context);

  @override
  Future<void> dispose() => platform.dispose();

  /// Runs [call] and lifts a channel error into the typed [AppFailure]
  /// vocabulary.
  ///
  /// The thrown failure is what [ZfaPlatformCallGuard]'s mapper returns
  /// unchanged, so the permission-specific classification below survives the
  /// migration to the canonical guard.
  static Future<T> _call<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on PlatformException catch (error) {
      throw mapPlatformException(error);
    } on MissingPluginException catch (error) {
      throw mapMissingPluginException(error);
    }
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
