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
/// A `PlatformException` from the channel is mapped at this boundary into
/// a typed [AppFailure] — it never escapes as a raw exception.
class MethodChannelPermissionAdapter implements PermissionPort {
  /// The platform instance backing this adapter (defaults to
  /// [ZuraffaPermissionsPlatform.instance]).
  final ZuraffaPermissionsPlatform platform;

  MethodChannelPermissionAdapter({ZuraffaPermissionsPlatform? platform})
    : platform = platform ?? ZuraffaPermissionsPlatform.instance;

  @override
  Future<Result<PermissionStatus, AppFailure>> check(
    String scope,
    ZfaContext context,
  ) async {
    context.throwIfCancelled();
    try {
      final statuses = await platform.checkPermissions([scope]);
      return Ok(_toStatus(statuses[scope]));
    } on PlatformException catch (error) {
      return Err(mapPlatformException(error));
    }
  }

  @override
  Future<Result<PermissionRequestResult, AppFailure>> request(
    String scope,
    ZfaContext context,
  ) async {
    context.throwIfCancelled();
    try {
      final statuses = await platform.requestPermissions([scope]);
      return Ok(
        PermissionRequestResult.fromTrusted(
          scope: scope,
          status: _toStatus(statuses[scope]),
          requestedAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    } on PlatformException catch (error) {
      return Err(mapPlatformException(error));
    }
  }

  @override
  Future<Result<bool, AppFailure>> openSettings(ZfaContext context) async {
    context.throwIfCancelled();
    try {
      return Ok(await platform.openSettings());
    } on PlatformException catch (error) {
      return Err(mapPlatformException(error));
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
      case 'unavailable':
        return AppFailure.unexpected(message: message, code: error.code);
      default:
        return AppFailure.unexpected(message: message, code: error.code);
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
