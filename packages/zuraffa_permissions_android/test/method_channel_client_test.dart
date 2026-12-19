// Behavioral suite for the MethodChannel client each platform package ships
// (spec 001-method-channel-port). The channel is mocked through flutter_test's
// canonical TestDefaultBinaryMessengerBinding seam.
library;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_permissions_android/src/method_channel_zuraffa_permissions.dart';

// Named scope ids — no bare string literals at assertion sites.
const kCameraScope = 'camera';
const kPhotosScope = 'photos';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          MethodChannelZuraffaPermissions.channel,
          null,
        );
  });

  test(
    'U7: checkPermissions invokes the shared channel with the scope list and returns the statuses',
    () async {
      final invocations = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannelZuraffaPermissions.channel, (
            call,
          ) async {
            invocations.add(call);
            return {kCameraScope: 'granted'};
          });
      final client = MethodChannelZuraffaPermissions();

      final statuses = await client.checkPermissions([
        kCameraScope,
        kPhotosScope,
      ]);

      expect(invocations, hasLength(1), reason: 'exactly one channel call');
      expect(invocations.single.method, 'checkPermissions');
      expect(invocations.single.arguments, [kCameraScope, kPhotosScope]);
      expect(statuses, {kCameraScope: 'granted'});
    },
  );

  test(
    'U8: requestPermissions invokes method requestPermissions and returns the statuses',
    () async {
      final invocations = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannelZuraffaPermissions.channel, (
            call,
          ) async {
            invocations.add(call);
            return {kCameraScope: 'denied'};
          });
      final client = MethodChannelZuraffaPermissions();

      final statuses = await client.requestPermissions([kCameraScope]);

      expect(invocations, hasLength(1));
      expect(invocations.single.method, 'requestPermissions');
      expect(invocations.single.arguments, [kCameraScope]);
      expect(statuses, {kCameraScope: 'denied'});
    },
  );

  test(
    'U9: a null platform reply normalizes to an empty map — no crash',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            MethodChannelZuraffaPermissions.channel,
            (call) async => null,
          );
      final client = MethodChannelZuraffaPermissions();

      expect(await client.checkPermissions([kCameraScope]), isEmpty);
    },
  );

  test(
    'U10: non-string keys and values are stringified onto Map<String, String>',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            MethodChannelZuraffaPermissions.channel,
            (call) async => <Object?, Object?>{1: true},
          );
      final client = MethodChannelZuraffaPermissions();

      final statuses = await client.checkPermissions([kCameraScope]);

      expect(statuses, {'1': 'true'});
      expect(statuses[kCameraScope], isNull);
    },
  );

  test(
    'U11: openSettings returns the channel bool; null degrades to false',
    () async {
      final client = MethodChannelZuraffaPermissions();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            MethodChannelZuraffaPermissions.channel,
            (call) async => call.method == 'openSettings',
          );
      expect(await client.openSettings(), isTrue);

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            MethodChannelZuraffaPermissions.channel,
            (call) async => null,
          );
      expect(await client.openSettings(), isFalse);
    },
  );
}
