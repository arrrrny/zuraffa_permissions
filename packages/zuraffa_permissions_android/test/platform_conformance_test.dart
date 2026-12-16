// The kernel's platform conformance checklist (zuraffa_core#362) driven
// against the Android registration path: registerWith() must bind a port, a
// cancelled context must answer a typed failure, every native error shape must
// land in the taxonomy, and the module teardown must release what it started.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_core/testing.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';
import 'package:zuraffa_permissions_android/zuraffa_permissions_android.dart';
import 'package:zuraffa_permissions_platform_interface/zuraffa_permissions_platform_interface.dart';

/// The implementation-specific wiring the kernel suite drives.
class _AndroidPermissionsSubject implements ZfaPlatformConformanceSubject {
  @override
  String get name => 'zuraffa_permissions_android';

  final PermissionsModule _module = PermissionsModule();

  @override
  ZfaModule get module => _module;

  @override
  ZfaContext liveContext() => ZfaContext.root();

  @override
  ZfaContext cancelledContext() {
    final token = CancellationToken()..cancel('conformance cancel');
    return ZfaContext.root(cancellation: token);
  }

  @override
  Future<Result<Object?, AppFailure>> invoke(ZfaContext context) {
    // The real path an app takes: the default adapter over the registered
    // platform instance. On a cancelled context the guard answers before the
    // channel is touched, so no native handler is needed.
    return MethodChannelPermissionAdapter().check('camera', context);
  }

  @override
  Map<Object, String> get platformErrors => <Object, String>{
    PlatformException(code: 'permission_denied', message: 'denied'):
        zfaPlatformChannelErrorCode,
    MissingPluginException('no handler'): zfaPlatformMissingPluginCode,
    StateError('native state'): zfaPlatformNativeErrorCode,
  };

  @override
  ZfaPlatformPort? registerWith() {
    ZuraffaPermissionsAndroid.registerWith();
    return ZuraffaPermissionsPlatform.instance;
  }

  @override
  int get liveResourceCount => 0;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final harness = ZfaConformanceHarness(
    group: group,
    test: test,
    expectEqual: expect,
    fail: fail,
    addTearDown: addTearDown,
  );

  ZfaPlatformConformanceSuite(
    harness: harness,
    subject: _AndroidPermissionsSubject(),
  ).run();

  tearDown(() async {
    await ZuraffaPermissionsPlatform.resetForTesting();
    await permissionPorts.resetForTesting();
  });
}
