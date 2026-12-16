// Registry lifecycle regressions for the platform permission port
// (arrrrny/zuraffa_core#362, issue #25).
//
// `permissionPlatformPorts` is process-wide, so every case resets it; the
// terminal dispose case runs last and closes it for this isolate.
import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';

/// A platform stand-in that counts the releases the registry performs.
class _PlatformPort extends InMemoryPermissionAdapter {
  int disposeCalls = 0;

  @override
  Future<void> dispose() async {
    disposeCalls++;
  }
}

void main() {
  final context = ZfaContext.root();

  tearDown(() async {
    try {
      await clearPlatformPermissionPort();
    } on StateError {
      // The last case closed the registry for this isolate.
    }
  });

  group('permissionPlatformPorts', () {
    test('defaults to a fresh in-memory adapter per read', () {
      final first = defaultPermissionPort();

      expect(first, isA<InMemoryPermissionAdapter>());
      expect(
        identical(defaultPermissionPort(), first),
        isFalse,
        reason: 'the stateful in-memory fallback is never shared',
      );
    });

    test('a registered platform adapter wins over the default', () {
      final adapter = _PlatformPort();
      registerPlatformPermissionPort(() => adapter);

      expect(identical(defaultPermissionPort(), adapter), isTrue);
    });

    test('a reset disposes the registered port and forgets it', () async {
      final adapter = _PlatformPort();
      registerPlatformPermissionPort(() => adapter);

      await resetPlatformPermissionPort();

      expect(adapter.disposeCalls, greaterThanOrEqualTo(1));
      expect(registeredPlatformPort, isNull);
    });

    test('a reset rebuilds the registered platform port', () async {
      registerPlatformPermissionPort(_PlatformPort.new);
      final first = permissionPlatformPorts.port;
      expect(first, isA<_PlatformPort>());

      await resetPlatformPermissionPort();

      // The registry forgot the cached port, but the registered factory
      // survives: the next read rebuilds the platform port instead of
      // silently downgrading to the in-memory default.
      expect(permissionPlatformPorts.port, isA<_PlatformPort>());
      expect(permissionPlatformPorts.port, isNot(same(first)));
    });

    test('re-registering releases the port it replaces', () async {
      registerPlatformPermissionPort(_PlatformPort.new);
      final first = permissionPlatformPorts.port as _PlatformPort;

      registerPlatformPermissionPort(_PlatformPort.new);

      expect(first.disposeCalls, 1);
      expect(permissionPlatformPorts.port, isNot(same(first)));
    });

    test('dispose closes a registry for good', () async {
      final registry = ZfaPlatformPortRegistry<PermissionPort>(
        InMemoryPermissionAdapter.new,
      );
      await registry.dispose();

      expect(() => registry.port, throwsStateError);
    });
  });

  group('PermissionsModule lifecycle', () {
    test('stop releases the platform port and rebuilds it later', () async {
      registerPlatformPermissionPort(_PlatformPort.new);
      final module = PermissionsModule();
      await module.start(context);
      final before = module.service.port;
      expect(before, isA<_PlatformPort>());

      await module.stop();

      expect(registeredPlatformPort, isNull);
      expect(permissionPlatformPorts.port, isA<_PlatformPort>());
      // The service is rebuilt over the restored port, never left holding
      // the disposed one.
      expect(module.service.port, isNot(same(before)));
      expect(module.service.port, isA<_PlatformPort>());
    });

    test('stop never throws after the registry was disposed', () async {
      final module = PermissionsModule();
      await module.start(context);
      await permissionPlatformPorts.dispose();

      await expectLater(module.stop(), completes);
      await expectLater(module.stop(), completes);
    });
  });
}
