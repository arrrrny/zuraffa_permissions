// Behavioral suite for the method-channel port bridge (spec
// 001-method-channel-port). Written test-first against the shipped stack:
// every behavior is validated red via a deliberate mutant before it is
// counted green (see tdd/cycle-log.md for the per-cycle evidence).
//
// Style follows the repo's TDD profile: group names carry the FR tag,
// plain `expect`/matchers only, hand-rolled in-memory fakes (no mocking
// library and no Flutter import — the adapter is pure Dart, and the kernel
// taxonomy classifies errors by runtime type name).
library;

import 'dart:async';

import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';
import 'package:zuraffa_permissions_platform_interface/zuraffa_permissions_platform_interface.dart';

// Named scope ids — no bare string literals at assertion sites.
const kCameraScope = 'camera';
const kPhotosScope = 'photos';
const kMicrophoneScope = 'microphone';

/// Error shapes carrying the exact runtime type names the kernel taxonomy
/// classifies (the mapper matches by type name, so a pure-Dart double of the
/// Flutter exception is the same input to it).
class PlatformException {
  const PlatformException({required this.code, this.message});
  final String code;
  final String? message;

  @override
  String toString() => message ?? 'PlatformException($code)';
}

class MissingPluginException {
  const MissingPluginException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Hand-rolled in-memory fake (the repo's only double pattern): a
/// platform implementation with scripted replies, registered through the
/// real token-verified seam.
class _ScriptedPermissionsPlatform extends ZuraffaPermissionsPlatform {
  _ScriptedPermissionsPlatform({
    this.checkReply = const {},
    this.requestReply = const {},
    this.settingsLaunched = false,
    this.checkError,
    this.requestError,
    this.settingsError,
    this.checkGate,
  });

  final Map<String, String> checkReply;
  final Map<String, String> requestReply;
  final bool settingsLaunched;

  /// When set, `checkPermissions` waits for it before answering — the
  /// in-flight window a cancellation test needs.
  final Completer<void>? checkGate;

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
    final gate = checkGate;
    if (gate != null) await gate.future;
    if (checkError != null) throw checkError!;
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

void main() {
  final context = ZfaContext.root();

  tearDown(() {
    // Restore the shipped default instance so instance-mutating tests
    // never leak into their siblings.
    ZuraffaPermissionsPlatform.instance = DefaultZuraffaPermissionsPlatform();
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
      'U18: a channel error becomes a typed Err carrying the taxonomy code',
      () async {
        final adapter = MethodChannelPermissionAdapter(
          platform: _ScriptedPermissionsPlatform(
            checkError: const PlatformException(
              code: 'timeout',
              message: 'the dialog timed out',
            ),
          ),
        );

        final result = await adapter.check(kCameraScope, context);

        expect(result.errorOrNull?.kind, 'unexpected');
        expect(result.errorOrNull?.code, zfaPlatformChannelErrorCode);
        expect(result.errorOrNull?.message, 'the dialog timed out');
      },
    );

    test('U19: any channel error code classifies the same way', () async {
      final adapter = MethodChannelPermissionAdapter(
        platform: _ScriptedPermissionsPlatform(
          requestError: const PlatformException(
            code: 'brandNewNativeCode',
            message: 'not in the vocabulary',
          ),
        ),
      );

      final result = await adapter.request(kCameraScope, context);

      expect(result.errorOrNull?.kind, 'unexpected');
      expect(result.errorOrNull?.code, zfaPlatformChannelErrorCode);
    });

    test('U20: a missing plugin is mapped, never thrown raw', () async {
      final adapter = MethodChannelPermissionAdapter(
        platform: _ScriptedPermissionsPlatform(
          settingsError: const MissingPluginException('no handler registered'),
        ),
      );

      final result = await adapter.openSettings(context);

      expect(result.errorOrNull?.kind, 'not_found');
      expect(result.errorOrNull?.code, zfaPlatformMissingPluginCode);
      expect(result.errorOrNull?.message, 'no handler registered');
    });

    test(
      'U21: any other error is classified by the canonical taxonomy',
      () async {
        final adapter = MethodChannelPermissionAdapter(
          platform: _ScriptedPermissionsPlatform(
            checkError: const FormatException('malformed channel reply'),
          ),
        );

        final result = await adapter.check(kCameraScope, context);

        expect(result.errorOrNull?.kind, 'unexpected');
        expect(result.errorOrNull?.code, zfaPlatformNativeErrorCode);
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
      expect(platform.invocations, 0);
    });

    test(
      'U24: openSettings returns Err(cancelled) instead of throwing',
      () async {
        final platform = _ScriptedPermissionsPlatform();
        final adapter = MethodChannelPermissionAdapter(platform: platform);

        final result = await adapter.openSettings(cancelledContext());

        expect(result.errorOrNull, isA<CancelledFailure>());
        expect(result.errorOrNull?.message, 'caller cancelled');
        expect(platform.invocations, 0);
      },
    );

    test('U25: a value arriving after cancellation is discarded', () async {
      final gate = Completer<void>();
      final platform = _ScriptedPermissionsPlatform(checkGate: gate);
      final adapter = MethodChannelPermissionAdapter(platform: platform);
      final token = CancellationToken();
      final context = ZfaContext.root(cancellation: token);

      final pending = adapter.check(kCameraScope, context);
      token.cancel('cancelled mid-flight');
      gate.complete();

      final result = await pending;

      // Post-flight: the platform DID answer, but after the cancel, so the
      // abort failure wins over the late value.
      expect(platform.invocations, 1);
      expect(result.errorOrNull, isA<CancelledFailure>());
      expect(result.errorOrNull?.message, 'cancelled mid-flight');
    });
  });
}
