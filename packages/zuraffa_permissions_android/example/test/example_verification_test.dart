import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';
import 'package:zuraffa_permissions_android/zuraffa_permissions_android.dart';
import 'package:zuraffa_permissions_platform_interface/zuraffa_permissions_platform_interface.dart';

const MethodChannel _channel = MethodChannel('zuraffa_permissions');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final ctx = ZfaContext.root();

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
    await clearPlatformPermissionPort();
    ZuraffaPermissionsPlatform.instance = DefaultZuraffaPermissionsPlatform();
  });

  test(
    'REQ-06: ZuraffaPermissionsAndroid offline registration & channel flow',
    () async {
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, (call) async {
            calls.add(call);
            switch (call.method) {
              case 'checkPermissions':
                return {'camera': PermissionWireStatus.undetermined};
              case 'requestPermissions':
                return {'camera': PermissionWireStatus.granted};
              case 'openSettings':
                return true;
              default:
                return null;
            }
          });

      ZuraffaPermissionsAndroid.registerWith();
      expect(registeredPlatformPort, isA<MethodChannelPermissionAdapter>());

      final adapter = defaultPermissionPort();
      expect(
        (await adapter.check('camera', ctx)).valueOrNull,
        PermissionStatus.undetermined,
      );
      expect(
        (await adapter.request('camera', ctx)).valueOrNull?.status,
        PermissionStatus.granted,
      );
      expect((await adapter.openSettings(ctx)).valueOrNull, isTrue);

      expect(calls.map((c) => c.method).toList(), [
        'checkPermissions',
        'requestPermissions',
        'openSettings',
      ]);
      expect(calls[0].arguments, ['camera']);
      expect(calls[1].arguments, ['camera']);

      // Null channel replies degrade safely without cast crashes.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, (call) async => null);
      expect(
        (await adapter.check('camera', ctx)).valueOrNull,
        PermissionStatus.undetermined,
      );
      expect((await adapter.openSettings(ctx)).valueOrNull, isFalse);

      // Channel errors map into typed AppFailure values.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            _channel,
            (call) async => throw PlatformException(code: 'channel-error'),
          );
      final err = await adapter.check('camera', ctx);
      expect(err.isErr, isTrue);
      expect(err.errorOrNull?.code, zfaPlatformChannelErrorCode);

      // Repeated registration after resetPlatformPermissionPort works cleanly.
      await resetPlatformPermissionPort();
      expect(registeredPlatformPort, isNull);
      ZuraffaPermissionsAndroid.registerWith();
      expect(registeredPlatformPort, isA<MethodChannelPermissionAdapter>());

      // ignore: avoid_print
      print('[PASS] REQ-06 (android): ZuraffaPermissionsAndroid offline');
      // ignore: avoid_print
      print('ALL CHECKS PASSED');
    },
  );
}
