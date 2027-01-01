import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_core/testing.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';
import 'package:zuraffa_permissions_android/zuraffa_permissions_android.dart';
import 'package:zuraffa_permissions_platform_interface/testing.dart';

/// The Android implementation runs the family's canonical platform
/// conformance checklist: `registerWith()` must bind the real port, a
/// cancelled context must answer a typed failure, every platform error must
/// map into the taxonomy, and `ZfaModule.stop()` must release everything.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The suite's invoke-before-teardown contract drives the real
  // MethodChannelPermissionAdapter path, which speaks the shared
  // `zuraffa_permissions` channel. In a unit test the native side is faked at
  // the channel seam — the same seam method_channel_client_test uses — so the
  // invoke answers through the real Dart adapter and guard.
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('zuraffa_permissions'), (
          MethodCall call,
        ) async {
          switch (call.method) {
            case 'checkPermissions':
            case 'requestPermissions':
              return <String, String>{'camera': 'granted'};
            case 'openSettings':
              return true;
            default:
              return null;
          }
        });
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('zuraffa_permissions'),
          null,
        );
  });

  const harness = ZfaConformanceHarness(
    group: group,
    test: test,
    expectEqual: expect,
    fail: fail,
    addTearDown: addTearDown,
  );

  ZfaPlatformConformanceSuite(
    harness: harness,
    subject: PermissionPlatformConformanceSubject(
      name: 'zuraffa_permissions_android',
      module: PermissionsModule(),
      register: ZuraffaPermissionsAndroid.registerWith,
      boundPort: () => permissionPlatformPorts.port,
      invoke: (context) async => (await MethodChannelPermissionAdapter().check(
        'camera',
        context,
      )).map<Object?>((status) => status),
      platformErrors: <Object, String>{
        PlatformException(code: 'channel-error'): zfaPlatformChannelErrorCode,
        MissingPluginException('no implementation'):
            zfaPlatformMissingPluginCode,
      },
      liveResourceCount: () => registeredPlatformPort == null ? 0 : 1,
    ),
  ).run();
}
