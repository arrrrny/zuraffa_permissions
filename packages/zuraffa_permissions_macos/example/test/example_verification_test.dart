import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';
import 'package:zuraffa_permissions_macos/zuraffa_permissions_macos.dart';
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
    'REQ-06: ZuraffaPermissionsMacOS offline registration & desktop scope expectations',
    () async {
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, (call) async {
            calls.add(call);
            if (call.method == 'openSettings') return true;
            final scopes = (call.arguments as List<Object?>).cast<String>();
            // Mirror macOS desktop behavior: notifications use UNUserNotificationCenter,
            // while camera, location, and unknown scopes report denied without prompting.
            return {
              for (final scope in scopes)
                scope: scope == 'notifications'
                    ? PermissionWireStatus.granted
                    : PermissionWireStatus.denied,
            };
          });

      ZuraffaPermissionsMacOS.registerWith();
      expect(registeredPlatformPort, isA<MethodChannelPermissionAdapter>());

      final adapter = defaultPermissionPort();
      expect(
        (await adapter.check('notifications', ctx)).valueOrNull,
        PermissionStatus.granted,
      );
      expect(
        (await adapter.request('notifications', ctx)).valueOrNull?.status,
        PermissionStatus.granted,
      );
      for (final unsupported in [
        'camera',
        'locationWhenInUse',
        'unknown_scope',
      ]) {
        expect(
          (await adapter.check(unsupported, ctx)).valueOrNull,
          PermissionStatus.denied,
        );
        expect(
          (await adapter.request(unsupported, ctx)).valueOrNull?.status,
          PermissionStatus.denied,
        );
      }
      expect((await adapter.openSettings(ctx)).valueOrNull, isTrue);

      expect(calls.first.method, 'checkPermissions');
      expect(calls.first.arguments, ['notifications']);
      expect(calls.last.method, 'openSettings');

      // Null channel replies degrade safely without cast crashes.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, (call) async => null);
      expect(
        (await adapter.check('notifications', ctx)).valueOrNull,
        PermissionStatus.undetermined,
      );
      expect((await adapter.openSettings(ctx)).valueOrNull, isFalse);

      // Channel errors map into typed AppFailure values.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            _channel,
            (call) async => throw PlatformException(code: 'channel-error'),
          );
      final err = await adapter.check('notifications', ctx);
      expect(err.isErr, isTrue);
      expect(err.errorOrNull?.code, zfaPlatformChannelErrorCode);

      // Repeated registration after resetPlatformPermissionPort works cleanly.
      await resetPlatformPermissionPort();
      expect(registeredPlatformPort, isNull);
      ZuraffaPermissionsMacOS.registerWith();
      expect(registeredPlatformPort, isA<MethodChannelPermissionAdapter>());

      // ignore: avoid_print
      print('[PASS] REQ-06 (macos): ZuraffaPermissionsMacOS offline');
      // ignore: avoid_print
      print('ALL CHECKS PASSED');
    },
  );
}
