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
/// registered) or any other thrown `Exception` never escapes as a raw
/// exception.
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
  ) {
    final aborted = _abort<PermissionStatus>(context);
    if (aborted != null) return Future.value(aborted);
    return _guard(() async {
      final statuses = await platform.checkPermissions([scope]);
      return _toStatus(statuses[scope]);
    });
  }

  @override
  Future<Result<PermissionRequestResult, AppFailure>> request(
    String scope,
    ZfaContext context,
  ) {
    final aborted = _abort<PermissionRequestResult>(context);
    if (aborted != null) return Future.value(aborted);
    return _guard(() async {
      final statuses = await platform.requestPermissions([scope]);
      return PermissionRequestResult.fromTrusted(
        scope: scope,
        status: _toStatus(statuses[scope]),
        requestedAt: DateTime.now().millisecondsSinceEpoch,
      );
    });
  }

  @override
  Future<Result<bool, AppFailure>> openSettings(ZfaContext context) {
    final aborted = _abort<bool>(context);
    if (aborted != null) return Future.value(aborted);
    return _guard(platform.openSettings);
  }

  /// The context's abort (cancelled, deadline exceeded, budget exhausted) as
  /// a typed [Err], or `null` when the context is live.
  ///
  /// These methods answer `Future<Result<…, AppFailure>>`, so an abort is a
  /// failure value, never a [ZfaContextAbortedException] thrown across the
  /// boundary (issue #25). [ZfaContext.abortFailure] is the same ordered
  /// probe [ZfaContext.throwIfCancelled] uses, as a value. The canonical
  /// guard (`ZfaPlatformCallGuard`, arrrrny/zuraffa_core#362) replaces this
  /// probe once it ships.
  static Err<T, AppFailure>? _abort<T>(ZfaContext context) {
    final failure = context.abortFailure;
    return failure == null ? null : Err<T, AppFailure>(failure);
  }

  /// Runs [body] and converts every channel failure into a typed [Err] so
  /// the [PermissionPort] contract ("a platform failure is an
  /// `Err(AppFailure)`, never a thrown raw exception") holds at this
  /// boundary.
  static Future<Result<T, AppFailure>> _guard<T>(
    Future<T> Function() body,
  ) async {
    try {
      return Ok(await body());
    } on PlatformException catch (error) {
      return Err(mapPlatformException(error));
    } on MissingPluginException catch (error) {
      return Err(mapMissingPluginException(error));
    } on Exception catch (error) {
      return Err(
        AppFailure.unexpected(
          message: 'Permission channel failed: $error',
          code: 'channel_error',
        ),
      );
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
