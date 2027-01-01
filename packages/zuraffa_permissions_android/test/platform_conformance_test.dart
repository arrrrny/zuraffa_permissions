import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_core/testing.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';
import 'package:zuraffa_permissions_android/zuraffa_permissions_android.dart';
import 'package:zuraffa_permissions_android/src/method_channel_zuraffa_permissions.dart';
import 'package:zuraffa_permissions_platform_interface/testing.dart';

/// The Android implementation runs the family's canonical platform
/// conformance checklist: `registerWith()` must bind the real port, a
/// cancelled context must answer a typed failure, every platform error must
/// map into the taxonomy, and `ZfaModule.stop()` must release everything.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The conformance checklist drives the real MethodChannel adapter. In a
  // unit test the channel is answered at the messenger seam (the same seam
  // method_channel_client_test.dart uses) so a live invoke can answer Ok;
  // the stop()/leak assertions below remain genuine.
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
    MethodChannelZuraffaPermissions.channel,
    (call) async => switch (call.method) {
      'checkPermissions' || 'requestPermissions' => {'camera': 'granted'},
      'openSettings' => true,
      _ => null,
    },
  );
  tearDownAll(() {
    messenger.setMockMethodCallHandler(
      MethodChannelZuraffaPermissions.channel,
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
