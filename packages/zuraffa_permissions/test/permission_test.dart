import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';

/// Named scope identifiers — the literal ids the registry keys on, reused
/// across tests so a typo fails a compile rather than a silent mismatch.
const kCamera = 'camera';
const kPhotos = 'photos';
const kNotifications = 'notifications';
const kLocationWhenInUse = 'locationWhenInUse';
const kLocationAlways = 'locationAlways';
const kMicrophone = 'microphone';
const kStorage = 'storage';
const kBiometrics = 'biometrics';
const kContacts = 'contacts';
const kCalendar = 'calendar';
const kTracking = 'tracking';

/// An in-memory adapter that records its release, modeling the idempotent
/// [PermissionPort.dispose] the [ZfaPlatformPort] contract requires.
class _DisposablePermissionAdapter extends InMemoryPermissionAdapter {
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

/// Spec `001-permission-port` on the v8 kernel: the port contract, the
/// registry, the service, and the in-memory adapter's state machine (all
/// pure Dart), plus the [PermissionsModule] composition.
void main() {
  final context = ZfaContext.root();

  group('built-in scopes (FR-003)', () {
    test('all eleven built-ins are registered with zero configuration', () {
      final registry = PermissionScopeRegistry.withBuiltIns();
      for (final id in [
        kCamera,
        kPhotos,
        kNotifications,
        kLocationWhenInUse,
        kLocationAlways,
        kMicrophone,
        kStorage,
        kBiometrics,
        kContacts,
        kCalendar,
        kTracking,
      ]) {
        expect(registry.contains(id), isTrue, reason: '$id must ship built-in');
      }
      expect(
        BuiltInPermissionScopes.all,
        hasLength(11),
        reason: 'eleven built-ins ship zero-config',
      );
      expect(
        registry.lookup(kCamera)!.platformGroup,
        'media',
        reason: 'camera maps to the media platform group',
      );
      expect(
        registry.lookup(kNotifications)!.description,
        contains('notification'),
        reason: 'notifications scope carries a notification description',
      );
    });

    test(
      'tracking is the 11th built-in scope, registered zero-config (FR-003)',
      () {
        final registry = PermissionScopeRegistry.withBuiltIns();
        expect(
          registry.contains(kTracking),
          isTrue,
          reason: 'tracking must ship built-in',
        );
        expect(BuiltInPermissionScopes.tracking.id, kTracking);
        expect(
          BuiltInPermissionScopes.tracking.platformGroup,
          'privacy',
          reason: 'tracking maps to the privacy platform group',
        );
        expect(
          BuiltInPermissionScopes.all,
          hasLength(11),
          reason: 'eleven built-ins including tracking',
        );
      },
    );

    test('custom scopes register through the same seam (FR-004)', () {
      final registry = PermissionScopeRegistry.withBuiltIns()
        ..register(
          PermissionScope.fromTrusted(
            id: 'bluetoothScan',
            name: 'bluetoothScan',
            description: 'Scan for nearby Bluetooth devices.',
            platformGroup: 'connectivity',
          ),
        );

      expect(registry.contains('bluetoothScan'), isTrue);
      expect(
        registry.all,
        hasLength(12),
        reason: 'eleven built-ins plus one custom',
      );

      // Duplicate registration is a typed error.
      expect(
        () => registry.register(
          PermissionScope.fromTrusted(
            id: 'bluetoothScan',
            name: 'bluetoothScan',
            description: 'shadow',
            platformGroup: 'x',
          ),
        ),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'duplicate_scope'),
        ),
      );
    });
  });

  group('in-memory adapter state machine (FR-006, FR-005)', () {
    test('every scope starts undetermined', () async {
      final port = InMemoryPermissionAdapter();
      expect(
        (await port.check(kCamera, context)).valueOrNull,
        PermissionStatus.undetermined,
      );
    });

    test('request on an undetermined scope resolves the prepared prompt '
        'outcome and records it', () async {
      final port = InMemoryPermissionAdapter()
        ..setPromptOutcome(kCamera, PermissionStatus.denied);

      expect(
        (await port.request(kCamera, context)).valueOrNull!.status,
        PermissionStatus.denied,
      );
      expect(
        (await port.check(kCamera, context)).valueOrNull,
        PermissionStatus.denied,
        reason: 'the outcome is sticky',
      );
    });

    test('request defaults to granted when no outcome is prepared', () async {
      final port = InMemoryPermissionAdapter();
      expect(
        (await port.request(kPhotos, context)).valueOrNull!.status,
        PermissionStatus.granted,
      );
      expect(
        (await port.check(kPhotos, context)).valueOrNull,
        PermissionStatus.granted,
      );
    });

    test('permanently denied never re-prompts (FR-005)', () async {
      final port = InMemoryPermissionAdapter()
        ..permanentlyDeny(kNotifications)
        ..setPromptOutcome(kNotifications, PermissionStatus.granted);

      expect(
        (await port.request(kNotifications, context)).valueOrNull!.status,
        PermissionStatus.permanentlyDenied,
        reason: 'the prepared prompt outcome must be ignored',
      );
    });

    test('already-decided scopes return their status unchanged '
        '(idempotent requests)', () async {
      final port = InMemoryPermissionAdapter()..grant(kStorage);

      expect(
        (await port.request(kStorage, context)).valueOrNull!.status,
        PermissionStatus.granted,
      );
      // A second request after a deny still reports denied.
      port.deny(kStorage);
      expect(
        (await port.request(kStorage, context)).valueOrNull!.status,
        PermissionStatus.denied,
      );
    });

    test('a scope currently limited is returned unchanged and not re-prompted '
        '(FR-005)', () async {
      final port = InMemoryPermissionAdapter()
        ..setStatus(kCamera, PermissionStatus.limited);
      // Even with a prepared prompt outcome, a decided scope is not re-prompted.
      port.setPromptOutcome(kCamera, PermissionStatus.granted);

      expect(
        (await port.request(kCamera, context)).valueOrNull!.status,
        PermissionStatus.limited,
      );
    });

    test(
      'a scope currently restricted is returned unchanged and not re-prompted '
      '(FR-005)',
      () async {
        final port = InMemoryPermissionAdapter()
          ..setStatus(kCamera, PermissionStatus.restricted);
        port.setPromptOutcome(kCamera, PermissionStatus.granted);

        expect(
          (await port.request(kCamera, context)).valueOrNull!.status,
          PermissionStatus.restricted,
        );
      },
    );

    test(
      'check() returns an explicitly set limited or restricted status (FR-002)',
      () async {
        final port = InMemoryPermissionAdapter();
        port.setStatus(kCamera, PermissionStatus.limited);
        expect(
          (await port.check(kCamera, context)).valueOrNull,
          PermissionStatus.limited,
        );

        port.setStatus(kPhotos, PermissionStatus.restricted);
        expect(
          (await port.check(kPhotos, context)).valueOrNull,
          PermissionStatus.restricted,
        );
      },
    );

    test(
      'request returns a PermissionRequestResult carrying scope, status, and '
      'requestedAt (FR-001)',
      () async {
        final port = InMemoryPermissionAdapter()
          ..setPromptOutcome(kCamera, PermissionStatus.granted);
        final result = (await port.request(kCamera, context)).valueOrNull!;
        expect(
          result.scope,
          kCamera,
          reason: 'result carries the requested scope',
        );
        expect(
          result.status,
          PermissionStatus.granted,
          reason: 'result carries the resolved status',
        );
        expect(
          result.requestedAt,
          greaterThan(0),
          reason: 'result carries a positive timestamp',
        );
      },
    );

    test('openSettings reports launchability', () async {
      final port = InMemoryPermissionAdapter();
      expect((await port.openSettings(context)).valueOrNull, isTrue);
      port.settingsLaunchable = false;
      expect((await port.openSettings(context)).valueOrNull, isFalse);
    });
  });

  group('PermissionService (FR-001/FR-007)', () {
    test('request routes through the port for registered scopes', () async {
      final adapter = InMemoryPermissionAdapter()
        ..setPromptOutcome(kCamera, PermissionStatus.granted);
      final service = PermissionService(port: adapter);

      expect(
        (await service.request(kCamera, context)).valueOrNull!.status,
        PermissionStatus.granted,
      );
      expect(
        (await service.check(kCamera, context)).valueOrNull,
        PermissionStatus.granted,
      );
    });

    test('an unknown scope is a typed, fail-fast error', () async {
      final service = PermissionService();
      final result = await service.request('telepathy', context);
      expect(result.errorOrNull?.code, 'unknown_scope');
    });

    test('scopes surface built-in and custom metadata', () {
      final service = PermissionService(
        registry: PermissionScopeRegistry.withBuiltIns()
          ..register(
            PermissionScope.fromTrusted(
              id: 'nfc',
              name: 'nfc',
              description: 'Read NFC tags.',
              platformGroup: 'connectivity',
            ),
          ),
      );

      expect(service.scopes, hasLength(12));
      expect(
        service.scopes.map((scope) => scope.id),
        containsAll(<String>['nfc', kBiometrics]),
      );
    });

    test(
      'PermissionsModule composes the stack without a service locator',
      () async {
        final module = PermissionsModule();
        final started = await module.start(context);
        expect(started.isOk, isTrue);
        addTearDown(module.stop);

        final service = module.service;
        expect(
          (await service.check(kMicrophone, context)).valueOrNull,
          PermissionStatus.undetermined,
        );
        expect(service.scopes, hasLength(11));
      },
    );

    test('PermissionsModule honors an injected custom adapter', () async {
      final adapter = InMemoryPermissionAdapter()..grant(kCalendar);
      final module = PermissionsModule(port: adapter);
      await module.start(context);
      addTearDown(module.stop);

      expect(
        (await module.service.check(kCalendar, context)).valueOrNull,
        PermissionStatus.granted,
      );
    });

    test('PermissionsModule exposes the permission-scope use cases '
        '(FR-007)', () async {
      final module = PermissionsModule();
      await module.start(context);
      addTearDown(module.stop);

      expect(
        module.getPermissionScopeList,
        isA<GetPermissionScopeListUseCase>(),
      );
      expect(module.getPermissionScope, isA<GetPermissionScopeUseCase>());
      expect(module.createPermissionScope, isA<CreatePermissionScopeUseCase>());
    });

    test('PermissionsModule registers every entity descriptor', () {
      final registry = ZfaTypeRegistry();
      PermissionsModule().registerDescriptors(registry);

      expect(
        registry.typeNames,
        containsAll(<String>[
          'Permission',
          'PermissionScope',
          'Role',
          'RolePermission',
          'UserPermission',
          'UserRole',
        ]),
      );
    });

    test('PermissionsModule stop is idempotent', () async {
      final module = PermissionsModule();
      await module.start(context);
      await module.stop();
      await module.stop();
      expect(module.isStarted, isFalse);
    });
  });

  group('default port selection (FR-001 wiring)', () {
    // A distinguishable instance: granted for camera, so a test can prove which
    // `PermissionPort` the service actually resolved (a default
    // `InMemoryPermissionAdapter` would report `undetermined` for an unset
    // scope).
    late InMemoryPermissionAdapter fake;

    setUp(() {
      fake = InMemoryPermissionAdapter()..grant(kCamera);
      setPlatformPermissionPortFactory(() => fake);
    });

    // Restore the pure-Dart default so the rest of the suite (and any later
    // test) still sees the in-memory adapter when no platform package is
    // registered (FR-006).
    tearDown(
      () => setPlatformPermissionPortFactory(() => InMemoryPermissionAdapter()),
    );

    test('PermissionService uses the factory-supplied port', () async {
      final service = PermissionService();

      // Pin the wiring directly: the resolved port must be the factory
      // instance, not the in-memory default.
      expect(
        identical(service.port, fake),
        isTrue,
        reason: 'the service must resolve the factory-supplied port',
      );
      expect(
        (await service.check(kCamera, context)).valueOrNull,
        PermissionStatus.granted,
        reason: 'factory port reports granted (default would be undetermined)',
      );
    });

    test('an injected port still wins over the factory', () async {
      final injected = InMemoryPermissionAdapter()..grant(kCamera);
      final service = PermissionService(port: injected);

      expect(
        (await service.check(kCamera, context)).valueOrNull,
        PermissionStatus.granted,
      );
    });
  });

  group('permission status enum (FR-002)', () {
    test('enumerates exactly the six required states', () {
      expect(PermissionStatus.values, hasLength(6));
      expect(PermissionStatus.values.map((s) => s.name).toSet(), {
        'granted',
        'denied',
        'permanentlyDenied',
        'undetermined',
        'restricted',
        'limited',
      });
    });
  });

  group('platform port registry (zuraffa_core#362)', () {
    tearDown(() async {
      await permissionPorts.resetForTesting();
    });

    test('module.stop keeps the registry-resolved port registered', () async {
      final port = _DisposablePermissionAdapter();
      setPlatformPermissionPortFactory(() => port);
      final module = PermissionsModule();
      await module.start(context);
      expect(identical(module.service.port, port), isTrue);

      await module.stop();

      expect(
        port.disposeCount,
        0,
        reason:
            'the registry owns its port lifecycle; the module must not '
            'dispose what it did not create',
      );
      expect(
        identical(PermissionService().port, port),
        isTrue,
        reason:
            'a later start must keep the registered platform port instead '
            'of falling back to the in-memory default',
      );
    });

    test('module.stop leaves an injected port untouched', () async {
      final port = _DisposablePermissionAdapter();
      final module = PermissionsModule(port: port);
      await module.start(context);

      await module.stop();

      expect(
        port.disposeCount,
        0,
        reason: 'an injected port is caller-owned configuration',
      );
    });
  });
}
