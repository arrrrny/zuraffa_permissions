// Behavioral suite for the pure-Dart platform interface contract
// (spec 001-method-channel-port, prove.v2 federated blueprint).
//
// Style follows the repo's TDD profile: group names carry the FR tag,
// plain `expect`/matchers only, hand-rolled in-memory fakes (no mocking
// library and no Flutter import — the contract package is kernel-only).
library;

import 'dart:async';

import 'package:test/test.dart';
import 'package:zuraffa_core/testing.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions_platform_interface/zuraffa_permissions_platform_interface.dart';
import 'package:zuraffa_permissions_platform_interface/testing.dart';

// Named scope ids — no bare string literals at assertion sites.
const kCameraScope = 'camera';
const kPhotosScope = 'photos';
const kMicrophoneScope = 'microphone';

/// Error shapes with the exact runtime type names the kernel taxonomy
/// classifies (the mapper matches by type name, so a pure-Dart double of the
/// Flutter exception is the same input to it).
class PlatformException {
  const PlatformException({required this.code, this.message});
  final String code;
  final String? message;
}

class MissingPluginException {
  const MissingPluginException(this.message);
  final String message;
}

/// Hand-rolled in-memory fake (the repo's only double pattern).
class _ScriptedPermissionsPlatform extends ZuraffaPermissionsPlatform {
  _ScriptedPermissionsPlatform({this.checkReply = const {}});

  final Map<String, String> checkReply;

  @override
  Future<Map<String, String>> checkPermissions(List<String> scopes) async => {
    for (final scope in scopes) scope: checkReply[scope] ?? 'undetermined',
  };

  @override
  Future<Map<String, String>> requestPermissions(List<String> scopes) async => {
    for (final scope in scopes) scope: checkReply[scope] ?? 'undetermined',
  };

  @override
  Future<bool> openSettings() async => false;
}

/// The live port a registration binds; the module's teardown releases it.
_FakePort? _livePort;

class _FakePort extends ZuraffaPermissionsPlatform {
  bool disposed = false;

  @override
  Future<Map<String, String>> checkPermissions(List<String> scopes) async => {
    for (final scope in scopes) scope: PermissionWireStatus.undetermined,
  };

  @override
  Future<Map<String, String>> requestPermissions(List<String> scopes) async => {
    for (final scope in scopes) scope: PermissionWireStatus.undetermined,
  };

  @override
  Future<bool> openSettings() async => false;

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

/// The family module in miniature: its stop() releases the bound port.
class _TestModule extends ZfaModule {
  const _TestModule();

  @override
  String get id => 'test_module';

  @override
  Future<void> stop() async {
    final port = _livePort;
    _livePort = null;
    await port?.dispose();
  }
}

void main() {
  final context = ZfaContext.root();

  tearDown(() {
    ZuraffaPermissionsPlatform.instance = DefaultZuraffaPermissionsPlatform();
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
        expect(wires, hasLength(6), reason: 'the vocabulary is six strings');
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
          reason: 'every wire string matches the documented vocabulary',
        );
      },
    );
  });

  group('platform instance registry (FR-002)', () {
    test('U2: instance defaults to the safe fallback before registration', () {
      expect(
        ZuraffaPermissionsPlatform.instance,
        isA<DefaultZuraffaPermissionsPlatform>(),
      );
    });

    test('U3: assigning instance registers a custom implementation', () {
      final scripted = _ScriptedPermissionsPlatform(
        checkReply: {kCameraScope: PermissionWireStatus.granted},
      );
      ZuraffaPermissionsPlatform.instance = scripted;
      expect(identical(ZuraffaPermissionsPlatform.instance, scripted), isTrue);
    });

    test('U3b: a subclass passes verifyToken, a foreign object does not', () {
      ZuraffaPermissionsPlatform.verifyToken(_ScriptedPermissionsPlatform());
      expect(
        () => ZuraffaPermissionsPlatform.verifyToken(Object()),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('default fallback semantics (FR-003)', () {
    test('U4: checkPermissions reports every scope undetermined', () async {
      final fallback = DefaultZuraffaPermissionsPlatform();
      expect(
        await fallback.checkPermissions([
          kCameraScope,
          kPhotosScope,
          kMicrophoneScope,
        ]),
        {
          kCameraScope: PermissionWireStatus.undetermined,
          kPhotosScope: PermissionWireStatus.undetermined,
          kMicrophoneScope: PermissionWireStatus.undetermined,
        },
      );
    });

    test('U5: requestPermissions reports every scope undetermined', () async {
      final fallback = DefaultZuraffaPermissionsPlatform();
      expect(await fallback.requestPermissions([kCameraScope]), {
        kCameraScope: PermissionWireStatus.undetermined,
      });
    });

    test('U6: openSettings returns false', () async {
      expect(await DefaultZuraffaPermissionsPlatform().openSettings(), isFalse);
    });
  });

  group('family conformance subject (zuraffa_core#362)', () {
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
        name: 'platform_interface_contract',
        module: const _TestModule(),
        register: () => _livePort = _FakePort(),
        boundPort: () => _livePort,
        invoke: (context) async {
          final abort = context.abortFailure;
          return abort == null
              ? const Ok<Object?, AppFailure>(null)
              : Err(abort);
        },
        platformErrors: <Object, String>{
          const PlatformException(code: 'channel-error'):
              zfaPlatformChannelErrorCode,
          const MissingPluginException('no implementation'):
              zfaPlatformMissingPluginCode,
        },
        liveResourceCount: () => _livePort == null ? 0 : 1,
      ),
    ).run();

    test('the bound port is disposed by the module teardown', () async {
      final port = _FakePort();
      _livePort = port;
      await const _TestModule().stop();
      expect(port.disposed, isTrue);
      expect(_livePort, isNull);
    });
  });

  test('a live context is the root context', () {
    expect(
      PermissionPlatformConformanceSubject(
        name: 'context_probe',
        module: const _TestModule(),
        register: () {},
        boundPort: () => null,
        invoke: (context) async => const Ok<Object?, AppFailure>(null),
        platformErrors: const {},
        liveResourceCount: () => 0,
      ).liveContext().abortFailure,
      isNull,
    );
    expect(context.abortFailure, isNull);
  });
}
