import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';
import 'package:zuraffa_permissions_ios/zuraffa_permissions_ios.dart';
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
    'REQ-06: ZuraffaPermissionsIOS offline registration & channel flow',
    () async {
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, (call) async {
            calls.add(call);
            switch (call.method) {
              case 'checkPermissions':
                return {'photos': PermissionWireStatus.limited};
              case 'requestPermissions':
                return {'photos': PermissionWireStatus.granted};
              case 'openSettings':
                return true;
              default:
                return null;
            }
          });

      ZuraffaPermissionsIOS.registerWith();
      expect(registeredPlatformPort, isA<MethodChannelPermissionAdapter>());

      final adapter = defaultPermissionPort();
      expect(
        (await adapter.check('photos', ctx)).valueOrNull,
        PermissionStatus.limited,
      );
      expect(
        (await adapter.request('photos', ctx)).valueOrNull?.status,
        PermissionStatus.granted,
      );
      expect((await adapter.openSettings(ctx)).valueOrNull, isTrue);

      expect(calls.map((c) => c.method).toList(), [
        'checkPermissions',
        'requestPermissions',
        'openSettings',
      ]);
      expect(calls[0].arguments, ['photos']);
      expect(calls[1].arguments, ['photos']);

      // Null channel replies degrade safely without cast crashes.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, (call) async => null);
      expect(
        (await adapter.check('photos', ctx)).valueOrNull,
        PermissionStatus.undetermined,
      );
      expect((await adapter.openSettings(ctx)).valueOrNull, isFalse);

      // Channel errors map into typed AppFailure values.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            _channel,
            (call) async => throw MissingPluginException('missing'),
          );
      final err = await adapter.request('photos', ctx);
      expect(err.isErr, isTrue);
      expect(err.errorOrNull?.code, zfaPlatformMissingPluginCode);

      // Repeated registration after resetPlatformPermissionPort works cleanly.
      await resetPlatformPermissionPort();
      expect(registeredPlatformPort, isNull);
      ZuraffaPermissionsIOS.registerWith();
      expect(registeredPlatformPort, isA<MethodChannelPermissionAdapter>());

      // ignore: avoid_print
      print('[PASS] REQ-06 (ios): ZuraffaPermissionsIOS offline');
      // ignore: avoid_print
      print('ALL CHECKS PASSED');
    },
  );
}
