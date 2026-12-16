import 'package:flutter/services.dart';
import 'package:zuraffa_core/testing.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';

import '../method_channel_permission_adapter.dart';

/// The reusable [ZfaPlatformConformanceSubject] for an OS implementation of
/// zuraffa_permissions (arrrrny/zuraffa_core#362).
///
/// An `_android` / `_ios` / `_macos` package supplies only its `registerWith`
/// entrypoint and its name; the rest of the contract (which port the
/// registration must bind, which errors the taxonomy must classify, what
/// counts as a live resource) is the family's, so it lives here once:
///
/// ```dart
/// ZfaPlatformConformanceSuite(
///   harness: harness,
///   subject: PermissionPlatformConformanceSubject(
///     name: 'zuraffa_permissions_android',
///     register: ZuraffaPermissionsAndroid.registerWith,
///   ),
/// ).run();
/// ```
class PermissionPlatformConformanceSubject
    implements ZfaPlatformConformanceSubject {
  PermissionPlatformConformanceSubject({
    required this.name,
    required void Function() register,
    ZfaModule? module,
  }) : _register = register,
       _module = module ?? PermissionsModule();

  @override
  final String name;

  final void Function() _register;
  final ZfaModule _module;

  @override
  ZfaModule get module => _module;

  @override
  ZfaContext liveContext() => ZfaContext.root();

  @override
  ZfaContext cancelledContext() =>
      ZfaContext.root(cancellation: CancellationToken()..cancel('conformance'));

  @override
  Future<Result<Object?, AppFailure>> invoke(ZfaContext context) async {
    final adapter = MethodChannelPermissionAdapter();
    return (await adapter.check(
      'camera',
      context,
    )).map<Object?>((status) => status);
  }

  @override
  Map<Object, String> get platformErrors => <Object, String>{
    PlatformException(code: 'channel-error'): zfaPlatformChannelErrorCode,
    MissingPluginException('no implementation'): zfaPlatformMissingPluginCode,
  };

  @override
  ZfaPlatformPort? registerWith() {
    _register();
    return permissionPlatformPorts.port;
  }

  /// The registered platform port is the family's one live resource: the
  /// registry drops it on release (`PermissionsModule.stop()`), and this
  /// probe reads that state without creating a port.
  @override
  int get liveResourceCount => registeredPlatformPort == null ? 0 : 1;
}
