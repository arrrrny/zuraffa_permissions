// Registry lifecycle regressions for the platform permission port
// (arrrrny/zuraffa_core#362, issue #25).
//
// `permissionPlatformPorts` is process-wide, so every case resets it; the
// PermissionsModule dispose case closes it for this isolate, so the cases
// after it run against a closed registry by design.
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

    test('a rebuilt port after a reset is released on re-register', () async {
      registerPlatformPermissionPort(_PlatformPort.new);
      await resetPlatformPermissionPort();

      // A read after the reset rebuilds the platform port: it is live, so
      // the registry-side record must name it.
      final rebuilt = permissionPlatformPorts.port as _PlatformPort;
      expect(registeredPlatformPort, same(rebuilt));

      registerPlatformPermissionPort(_PlatformPort.new);

      // Re-registering replaces the rebuilt port: the one it replaced is
      // released, never leaked.
      expect(rebuilt.disposeCalls, 1);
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
      registerPlatformPermissionPort(_PlatformPort.new);
      final module = PermissionsModule();
      await module.start(context);
      await permissionPlatformPorts.dispose();
      expect(registeredPlatformPort, isNotNull);

      await expectLater(module.stop(), completes);
      await expectLater(module.stop(), completes);

      // The reset threw (the registry is closed) but it forgot the port
      // first: the probe never reports a port the registry already released.
      expect(registeredPlatformPort, isNull);
    });
  });

  // Runs after the case above closed the process-wide registry: a register
  // against a closed registry releases the port it was handed and leaves the
  // process-wide state untouched.
  test('registering on a disposed registry releases the new port', () {
    final port = _PlatformPort();

    expect(() => registerPlatformPermissionPort(() => port), throwsStateError);
    expect(port.disposeCalls, 1);
    expect(registeredPlatformPort, isNull);
  });
}
