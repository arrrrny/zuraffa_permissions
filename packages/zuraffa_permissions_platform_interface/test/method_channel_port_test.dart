// Behavioral suite for the method-channel port bridge (spec
// 001-method-channel-port). Written test-first against the shipped stack:
// every behavior is validated red via a deliberate mutant before it is
// counted green (see tdd/cycle-log.md for the per-cycle evidence).
//
// Style follows the repo's TDD profile: group names carry the FR tag,
// plain `expect`/matchers only, hand-rolled in-memory fakes (no mocking
// library — the channel is mocked through flutter_test's canonical
// TestDefaultBinaryMessengerBinding seam instead).
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';
import 'package:zuraffa_permissions_platform_interface/zuraffa_permissions_platform_interface.dart';

// Named scope ids — no bare string literals at assertion sites.
const kCameraScope = 'camera';
const kPhotosScope = 'photos';
const kMicrophoneScope = 'microphone';

/// Hand-rolled in-memory fake (the repo's only double pattern): a
/// platform implementation with scripted replies, registered through the
/// real token-verified seam.
class _ScriptedPermissionsPlatform extends ZuraffaPermissionsPlatform {
  _ScriptedPermissionsPlatform({
    this.checkReply = const {},
    this.requestReply = const {},
    this.settingsLaunched = false,
    this.checkPending,
    this.checkError,
    this.requestError,
    this.settingsError,
  });

  final Map<String, String> checkReply;
  final Map<String, String> requestReply;
  final bool settingsLaunched;

  /// When set, [checkPermissions] answers this future instead of [checkReply]
  /// (the in-flight probe the cancellation tests complete by hand).
  final Future<Map<String, String>>? checkPending;

  /// When set, the corresponding call throws it instead of answering.
  final Object? checkError;
  final Object? requestError;
  final Object? settingsError;

  /// Every platform call made through this fake. An aborted call must
  /// never reach the platform, so the cancellation tests assert it stays 0.
  int invocations = 0;

  @override
  Future<Map<String, String>> checkPermissions(List<String> scopes) async {
    invocations++;
    if (checkError != null) throw checkError!;
    if (checkPending != null) return checkPending!;
    return {
      for (final scope in scopes) scope: checkReply[scope] ?? 'undetermined',
    };
  }

  @override
  Future<Map<String, String>> requestPermissions(List<String> scopes) async {
    invocations++;
    if (requestError != null) throw requestError!;
    return {
      for (final scope in scopes) scope: requestReply[scope] ?? 'undetermined',
    };
  }

  @override
  Future<bool> openSettings() async {
    invocations++;
    if (settingsError != null) throw settingsError!;
    return settingsLaunched;
  }
}

/// A scripted platform that records its release: the [ZfaPlatformPort]
/// lifecycle [ZfaPlatformPortRegistry] drives, modeled idempotently.
class _DisposablePermissionsPlatform extends _ScriptedPermissionsPlatform {
  int disposeCount = 0;
  bool _disposed = false;

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    disposeCount++;
    await super.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final context = ZfaContext.root();

  tearDown(() async {
    // Restore the shipped default instance so instance-mutating tests
    // never leak into their siblings.
    ZuraffaPermissionsPlatform.instance = DefaultZuraffaPermissionsPlatform();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          MethodChannelZuraffaPermissions.channel,
          null,
        );
  });

  group('wire vocabulary (FR-001)', () {
    test(
      'U1: PermissionWireStatus exposes exactly the six stable wire strings',
      () {
        final wires = <String>{
          PermissionWireStatus.granted,
          PermissionWireStatus.denied,
          PermissionWireStatus.permanentlyDenied,
          PermissionWireStatus.undetermined,
          PermissionWireStatus.restricted,
          PermissionWireStatus.limited,
        };
        expect(
          wires,
          hasLength(6),
          reason: 'the vocabulary is exactly six strings',
        );
        expect(
          wires,
          equals(<String>{
            'granted',
            'denied',
            'permanentlyDenied',
            'undetermined',
            'restricted',
            'limited',
          }),
          reason: 'every wire string matches the documented channel vocabulary',
        );
      },
    );
  });

  group('platform instance registry (FR-002)', () {
    test(
      'U2: instance defaults to the safe fallback before any registration',
      () async {
        // No assignment here: this test reads the shipped default directly
        // (in the isolated single-test run the static is pristine, so a
        // default that stops initializing is observed as a read failure).
        expect(
          ZuraffaPermissionsPlatform.instance,
          isA<DefaultZuraffaPermissionsPlatform>(),
          reason: 'no platform package registered — the safe fallback is live',
        );
        expect(
          await ZuraffaPermissionsPlatform.instance.checkPermissions([
            kCameraScope,
          ]),
          {kCameraScope: 'undetermined'},
          reason: 'the default answers with the fallback semantics',
        );
      },
    );

    test(
      'U3: assigning instance registers a custom implementation that reads observe',
      () {
        final scripted = _ScriptedPermissionsPlatform(
          checkReply: {kCameraScope: 'granted'},
        );
        ZuraffaPermissionsPlatform.instance = scripted;
        expect(
          identical(ZuraffaPermissionsPlatform.instance, scripted),
          isTrue,
          reason: 'the registered implementation is the one reads observe',
        );
      },
    );

    test(
      'U3b: resetForTesting disposes the registered instance and restores the default',
      () async {
        final platform = _DisposablePermissionsPlatform();
        ZuraffaPermissionsPlatform.instance = platform;

        await ZuraffaPermissionsPlatform.resetForTesting();

        expect(
          platform.disposeCount,
          1,
          reason: 'the registry owns the registered instance lifecycle',
        );
        expect(
          ZuraffaPermissionsPlatform.instance,
          isA<DefaultZuraffaPermissionsPlatform>(),
          reason: 'the slot re-arms to the safe fallback',
        );
      },
    );
  });

  group('default fallback semantics (FR-003)', () {
    test(
      'U4: checkPermissions reports every requested scope as undetermined',
      () async {
        final fallback = DefaultZuraffaPermissionsPlatform();
        final statuses = await fallback.checkPermissions([
          kCameraScope,
          kPhotosScope,
          kMicrophoneScope,
        ]);
        expect(
          statuses,
          {
            kCameraScope: 'undetermined',
            kPhotosScope: 'undetermined',
            kMicrophoneScope: 'undetermined',
          },
          reason:
              'the fallback cannot know real statuses — everything is undetermined',
        );
      },
    );

    test(
      'U5: requestPermissions reports every requested scope as undetermined',
      () async {
        final fallback = DefaultZuraffaPermissionsPlatform();
        final statuses = await fallback.requestPermissions([kCameraScope]);
        expect(
          statuses,
          {kCameraScope: 'undetermined'},
          reason: 'the fallback never prompts — requests resolve undetermined',
        );
      },
    );

    test(
      'U6: openSettings returns false — the fallback cannot launch settings',
      () async {
        final fallback = DefaultZuraffaPermissionsPlatform();
        expect(
          await fallback.openSettings(),
          isFalse,
          reason: 'no platform package loaded — settings cannot be launched',
        );
      },
    );
  });

  group('method-channel client (FR-004)', () {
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

        expect(invocations, hasLength(1), reason: 'exactly one channel call');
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

        final statuses = await client.checkPermissions([kCameraScope]);

        expect(
          statuses,
          isEmpty,
          reason:
              'a null reply means no scopes reported — degrade, never throw',
        );
      },
    );

    test(
      'U10: non-string keys and values are stringified onto Map<String, String>',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(MethodChannelZuraffaPermissions.channel, (
              call,
            ) async {
              return <Object?, Object?>{1: true};
            });
        final client = MethodChannelZuraffaPermissions();

        final statuses = await client.checkPermissions([kCameraScope]);

        expect(
          statuses,
          {'1': 'true'},
          reason:
              'the standard codec reply is Map<Object?, Object?> — normalization stringifies',
        );
        expect(
          statuses[kCameraScope],
          isNull,
          reason: 'int key 1 is not the camera scope',
        );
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
        expect(
          await client.openSettings(),
          isFalse,
          reason: 'a null verdict means settings were not launched',
        );
      },
    );
  });

  group('adapter wire-to-enum bridge (FR-005, FR-006, FR-007)', () {
    test(
      'U12: check maps every known wire status onto the typed enum',
      () async {
        final scripted = _ScriptedPermissionsPlatform(
          checkReply: {
            kCameraScope: 'granted',
            kPhotosScope: 'denied',
            kMicrophoneScope: 'permanentlyDenied',
          },
        );
        final adapter = MethodChannelPermissionAdapter(platform: scripted);

        expect(
          (await adapter.check(kCameraScope, context)).valueOrNull,
          PermissionStatus.granted,
        );
        expect(
          (await adapter.check(kPhotosScope, context)).valueOrNull,
          PermissionStatus.denied,
        );
        expect(
          (await adapter.check(kMicrophoneScope, context)).valueOrNull,
          PermissionStatus.permanentlyDenied,
        );
      },
    );

    test(
      'U13: check degrades unknown and missing wire values to undetermined',
      () async {
        final scripted = _ScriptedPermissionsPlatform(
          checkReply: {kCameraScope: 'brandNewFutureStatus'},
        );
        final adapter = MethodChannelPermissionAdapter(platform: scripted);

        expect(
          (await adapter.check(kCameraScope, context)).valueOrNull,
          PermissionStatus.undetermined,
          reason:
              'an unknown wire value from a newer native SDK never crashes older apps',
        );
        expect(
          (await adapter.check(kPhotosScope, context)).valueOrNull,
          PermissionStatus.undetermined,
          reason: 'a scope the reply omits has no verdict — undetermined',
        );
      },
    );

    test(
      'U14: request returns a result carrying scope, mapped status, and a real requestedAt',
      () async {
        final scripted = _ScriptedPermissionsPlatform(
          requestReply: {kCameraScope: 'granted'},
        );
        final adapter = MethodChannelPermissionAdapter(platform: scripted);
        final before = DateTime.now().millisecondsSinceEpoch;

        final result = (await adapter.request(
          kCameraScope,
          context,
        )).valueOrNull!;

        expect(result.scope, kCameraScope);
        expect(result.status, PermissionStatus.granted);
        expect(
          result.requestedAt,
          greaterThanOrEqualTo(before),
          reason:
              'requestedAt is a real epoch-milliseconds timestamp, not zero',
        );
        expect(
          result.requestedAt,
          lessThanOrEqualTo(DateTime.now().millisecondsSinceEpoch + 5),
        );
      },
    );

    test(
      'U15: openSettings delegates to the platform and returns its verdict',
      () async {
        final launched = MethodChannelPermissionAdapter(
          platform: _ScriptedPermissionsPlatform(settingsLaunched: true),
        );
        final refused = MethodChannelPermissionAdapter(
          platform: _ScriptedPermissionsPlatform(settingsLaunched: false),
        );
        expect((await launched.openSettings(context)).valueOrNull, isTrue);
        expect((await refused.openSettings(context)).valueOrNull, isFalse);
      },
    );

    test(
      'U16: a constructor-supplied platform overrides the registered instance',
      () async {
        // The registered instance would answer undetermined; the injected
        // one answers granted — the injected seam must win.
        final adapter = MethodChannelPermissionAdapter(
          platform: _ScriptedPermissionsPlatform(
            checkReply: {kCameraScope: 'granted'},
          ),
        );
        expect(
          (await adapter.check(kCameraScope, context)).valueOrNull,
          PermissionStatus.granted,
          reason: 'the injected platform is the one consulted',
        );
      },
    );

    test(
      'U17: without an override the adapter routes through the registered instance',
      () async {
        ZuraffaPermissionsPlatform.instance = _ScriptedPermissionsPlatform(
          checkReply: {kCameraScope: 'limited'},
        );
        final adapter = MethodChannelPermissionAdapter();

        expect(
          (await adapter.check(kCameraScope, context)).valueOrNull,
          PermissionStatus.limited,
          reason: 'no injection — the registered instance is consulted',
        );
      },
    );
  });

  group('adapter failure mapping (platform boundary)', () {
    test(
      'U18: a PlatformException becomes a typed Err carrying the native code',
      () async {
        final adapter = MethodChannelPermissionAdapter(
          platform: _ScriptedPermissionsPlatform(
            checkError: PlatformException(
              code: 'timeout',
              message: 'the dialog timed out',
            ),
          ),
        );

        final result = await adapter.check(kCameraScope, context);

        expect(result.errorOrNull?.kind, 'timeout');
        expect(result.errorOrNull?.code, 'timeout');
        expect(result.errorOrNull?.message, 'the dialog timed out');
      },
    );

    test(
      'U19: an unknown PlatformException code degrades to unexpected',
      () async {
        final adapter = MethodChannelPermissionAdapter(
          platform: _ScriptedPermissionsPlatform(
            requestError: PlatformException(
              code: 'brandNewNativeCode',
              message: 'not in the vocabulary',
            ),
          ),
        );

        final result = await adapter.request(kCameraScope, context);

        expect(result.errorOrNull?.kind, 'unexpected');
        expect(result.errorOrNull?.code, 'brandNewNativeCode');
      },
    );

    test('U20: a MissingPluginException is mapped, never thrown raw', () async {
      final adapter = MethodChannelPermissionAdapter(
        platform: _ScriptedPermissionsPlatform(
          settingsError: MissingPluginException('no handler registered'),
        ),
      );

      final result = await adapter.openSettings(context);

      expect(result.errorOrNull?.kind, 'unexpected');
      expect(result.errorOrNull?.code, 'missing_plugin');
      expect(result.errorOrNull?.message, 'no handler registered');
    });

    test(
      'U21: any other channel Exception is mapped as channel_error',
      () async {
        final adapter = MethodChannelPermissionAdapter(
          platform: _ScriptedPermissionsPlatform(
            checkError: const FormatException('malformed channel reply'),
          ),
        );

        final result = await adapter.check(kCameraScope, context);

        expect(result.errorOrNull?.kind, 'unexpected');
        expect(result.errorOrNull?.code, 'channel_error');
      },
    );
  });

  group('cancellation at the port boundary (issue #25)', () {
    ZfaContext cancelledContext() {
      final token = CancellationToken()..cancel('caller cancelled');
      return ZfaContext.root(cancellation: token);
    }

    test('U22: check returns Err(cancelled) instead of throwing', () async {
      final platform = _ScriptedPermissionsPlatform();
      final adapter = MethodChannelPermissionAdapter(platform: platform);

      final result = await adapter.check(kCameraScope, cancelledContext());

      expect(result.errorOrNull, isA<CancelledFailure>());
      expect(result.errorOrNull?.message, 'caller cancelled');
      expect(
        platform.invocations,
        0,
        reason: 'a cancelled call never reaches the platform',
      );
    });

    test('U23: request returns Err(cancelled) instead of throwing', () async {
      final platform = _ScriptedPermissionsPlatform();
      final adapter = MethodChannelPermissionAdapter(platform: platform);

      final result = await adapter.request(kCameraScope, cancelledContext());

      expect(result.errorOrNull, isA<CancelledFailure>());
      expect(result.errorOrNull?.message, 'caller cancelled');
      expect(
        platform.invocations,
        0,
        reason: 'a cancelled call never reaches the platform',
      );
    });

    test(
      'U24: openSettings returns Err(cancelled) instead of throwing',
      () async {
        final platform = _ScriptedPermissionsPlatform();
        final adapter = MethodChannelPermissionAdapter(platform: platform);

        final result = await adapter.openSettings(cancelledContext());

        expect(result.errorOrNull, isA<CancelledFailure>());
        expect(result.errorOrNull?.message, 'caller cancelled');
        expect(
          platform.invocations,
          0,
          reason: 'a cancelled call never reaches the platform',
        );
      },
    );

    test(
      'U25: a value arriving after cancellation is discarded for the abort failure',
      () async {
        final pending = Completer<Map<String, String>>();
        final platform = _ScriptedPermissionsPlatform(
          checkPending: pending.future,
        );
        final adapter = MethodChannelPermissionAdapter(platform: platform);
        final token = CancellationToken();
        final context = ZfaContext.root(cancellation: token);

        final result = adapter.check(kCameraScope, context);
        token.cancel('cancelled mid-flight');
        pending.complete({kCameraScope: 'granted'});

        expect(
          (await result).errorOrNull,
          isA<CancelledFailure>(),
          reason: 'the guard discards a post-cancel value',
        );
        expect((await result).errorOrNull?.message, 'cancelled mid-flight');
        expect(
          platform.invocations,
          1,
          reason: 'the call had already reached the platform before the cancel',
        );
      },
    );
  });
}
