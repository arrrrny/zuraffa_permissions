// Registry lifecycle regressions for the platform permission port
// (arrrrny/zuraffa_core#362, issue #25).
//
// `permissionPlatformPorts` is process-wide and read-only for callers: the
// facade exposes only `.port`; registration/reset go through
// registerPlatformPermissionPort / resetPlatformPermissionPort /
// clearPlatformPermissionPort. The module resets (does not close) the
// process-wide registry on stop. Closed-registry behavior is covered by the
// local-registry case below (a fresh ZfaPlatformPortRegistry, not the
// process-wide one).
import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';
import 'package:zuraffa_permissions_platform_interface/zuraffa_permissions_platform_interface.dart';

/// A platform stand-in that counts the releases the registry performs.
class _PlatformPort extends InMemoryPermissionAdapter {
  int disposeCalls = 0;

  @override
  Future<void> dispose() async {
    disposeCalls++;
  }
}

/// A platform port whose [dispose] throws, violating the
/// [ZfaPlatformPort.dispose] contract ("must not throw"). The bug under test:
/// such a port used to make [PermissionsModule.stop] throw and skip the
/// registry reset.
class _ThrowingPlatformPort extends InMemoryPermissionAdapter {
  @override
  Future<void> dispose() async {
    throw Exception('native port dispose failed');
  }
}

/// A native platform whose [dispose] throws, violating the
/// [ZuraffaPermissionsPlatform.dispose] contract.
class _ThrowingPlatform extends DefaultZuraffaPermissionsPlatform {
  int disposeCalls = 0;

  @override
  Future<void> dispose() async {
    disposeCalls++;
    throw Exception('native dispose failed');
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
    test(
      'stop completes and resets when the platform port dispose throws',
      () async {
        // The bug: a platform port whose dispose() violates the contract
        // (ZfaPlatformPort.dispose must not throw) used to make stop() throw
        // and skip the registry reset, leaving a disposed port cached.
        registerPlatformPermissionPort(_ThrowingPlatformPort.new);
        final throwing = permissionPlatformPorts.port;
        expect(throwing, isA<_ThrowingPlatformPort>());

        final module = PermissionsModule();
        await module.start(context);

        await expectLater(module.stop(), completes);

        // The reset ran despite the throwing dispose: the probe is cleared and
        // the registry forgot the throwing port, so the next read rebuilds a
        // fresh port instead of returning the disposed one.
        expect(registeredPlatformPort, isNull);
        final rebuilt = permissionPlatformPorts.port;
        expect(rebuilt, isNot(same(throwing)));
        expect(rebuilt, isA<_ThrowingPlatformPort>());

        // Leave the process-wide registry clean: the rebuilt port throws too,
        // so clear it guardedly (the file tearDown must not see a throwing
        // cached port).
        try {
          await clearPlatformPermissionPort();
        } on Object {
          // The rebuilt port's dispose throws by design; the registry is
          // already reset and forgotten.
        }
      },
    );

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
  });

  test('the public facade exposes only the read-only port view', () {
    // Compile-time: `permissionPlatformPorts` must be a PermissionPlatformPorts
    // (the raw registry has no such type), and it must still hand out the
    // live port. The registry's mutators are not reachable through it, so a
    // caller cannot desync the registration bookkeeping directly.
    final PermissionPlatformPorts view = permissionPlatformPorts;
    expect(view.port, isA<PermissionPort>());
  });

  test('MethodChannelPermissionAdapter.dispose swallows a throwing '
      'platform.dispose', () async {
    // The bug: the adapter propagated any throw from platform.dispose()
    // instead of honouring the never-throw contract.
    final platform = _ThrowingPlatform();
    final adapter = MethodChannelPermissionAdapter(platform: platform);

    await expectLater(adapter.dispose(), completes);

    expect(platform.disposeCalls, 1);
  });
}
