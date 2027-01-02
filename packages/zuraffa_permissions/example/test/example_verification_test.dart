import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_core/zuraffa_core.dart' as core;
import 'package:zuraffa_permissions/zuraffa_permissions.dart';
import 'package:zuraffa_permissions_platform_interface/zuraffa_permissions_platform_interface.dart';

/// Fake [PermissionPort] for verifying platform port registry lifecycle.
final class _FakePermissionPort implements PermissionPort {
  _FakePermissionPort(this.label);

  final String label;
  int disposeCount = 0;

  @override
  Future<core.Result<PermissionStatus, core.AppFailure>> check(
    String scope,
    core.ZfaContext context,
  ) async => const core.Ok(PermissionStatus.granted);

  @override
  Future<core.Result<PermissionRequestResult, core.AppFailure>> request(
    String scope,
    core.ZfaContext context,
  ) async => core.Ok(
    PermissionRequestResult.fromTrusted(
      scope: scope,
      status: PermissionStatus.granted,
      requestedAt: 1700000000000,
    ),
  );

  @override
  Future<core.Result<bool, core.AppFailure>> openSettings(
    core.ZfaContext context,
  ) async => const core.Ok(true);

  @override
  Future<void> dispose() async {
    disposeCount += 1;
  }
}

/// Scriptable [ZuraffaPermissionsPlatform] fake for offline adapter testing.
final class _ScriptedPermissionsPlatform extends ZuraffaPermissionsPlatform {
  Map<String, String> checkResponses = const {};
  Map<String, String> requestResponses = const {};
  bool openSettingsResponse = true;
  Object? nextError;
  int disposeCount = 0;
  final List<String> calls = [];

  @override
  Future<Map<String, String>> checkPermissions(List<String> scopes) async {
    calls.add('checkPermissions:${scopes.join(',')}');
    if (nextError != null) throw nextError!;
    return checkResponses;
  }

  @override
  Future<Map<String, String>> requestPermissions(List<String> scopes) async {
    calls.add('requestPermissions:${scopes.join(',')}');
    if (nextError != null) throw nextError!;
    return requestResponses;
  }

  @override
  Future<bool> openSettings() async {
    calls.add('openSettings');
    if (nextError != null) throw nextError!;
    return openSettingsResponse;
  }

  @override
  Future<void> dispose() async {
    disposeCount += 1;
  }
}

void main() {
  final ctx = core.ZfaContext.root();

  tearDown(() async {
    await clearPlatformPermissionPort();
  });

  group('REQ-01: built-in scopes & core permission lifecycle', () {
    test(
      'all 11 built-in scopes transition check -> request -> openSettings',
      () async {
        final expectedIds = [
          'camera',
          'photos',
          'notifications',
          'locationWhenInUse',
          'locationAlways',
          'microphone',
          'storage',
          'biometrics',
          'contacts',
          'calendar',
          'tracking',
        ];
        expect(BuiltInPermissionScopes.all, hasLength(11));
        expect(
          BuiltInPermissionScopes.all.map((s) => s.id).toList(),
          expectedIds,
        );

        final adapter = InMemoryPermissionAdapter();
        final service = PermissionService(port: adapter);
        final scopesResult = service.scopes(ctx);
        expect(scopesResult.isOk, isTrue);
        expect(scopesResult.valueOrNull, hasLength(11));

        for (final scope in BuiltInPermissionScopes.all) {
          final initial = await service.check(scope.id, ctx);
          expect(initial.valueOrNull, PermissionStatus.undetermined);

          adapter.setPromptOutcome(scope.id, PermissionStatus.granted);
          final req = await service.request(scope.id, ctx);
          expect(req.isOk, isTrue);
          final value = req.valueOrNull!;
          expect(value.scope, scope.id);
          expect(value.status, PermissionStatus.granted);

          final roundTrip = PermissionRequestResult.fromWire(value.toWire());
          expect(roundTrip.isOk, isTrue);
          expect(roundTrip.valueOrNull?.scope, scope.id);
          expect(roundTrip.valueOrNull?.status, PermissionStatus.granted);

          adapter.permanentlyDeny(scope.id);
          final deniedReq = await service.request(scope.id, ctx);
          expect(
            deniedReq.valueOrNull?.status,
            PermissionStatus.permanentlyDenied,
          );
        }

        final settings = await service.openSettings(ctx);
        expect(settings.valueOrNull, isTrue);

        adapter.settingsLaunchable = false;
        final unavailable = await service.openSettings(ctx);
        expect(unavailable.valueOrNull, isFalse);

        final cancelled = core.ZfaContext.root(
          cancellation: core.CancellationToken()..cancel('cancelled'),
        );
        expect(service.scopes(cancelled).isErr, isTrue);

        // ignore: avoid_print
        print('[PASS] REQ-01: built-in scopes & core permission lifecycle');
      },
    );
  });

  group('REQ-02: custom scope registry & platform port registry', () {
    test('custom scope registration, duplicate guard & unknown scope error', () async {
      final custom = PermissionScope.fromTrusted(
        id: 'bluetooth',
        name: 'bluetooth',
        description: 'Connect to nearby Bluetooth devices.',
        platformGroup: 'connectivity',
      );
      final registry = PermissionScopeRegistry(additional: [custom]);
      expect(registry.contains('bluetooth'), isTrue);
      expect(registry.lookup('bluetooth'), custom);
      expect(registry.lookup('missing'), isNull);
      expect(registry.all, hasLength(12));

      expect(
        () => registry.register(custom),
        throwsA(
          isA<core.AppFailure>().having(
            (f) => f.code,
            'code',
            'duplicate_scope',
          ),
        ),
      );

      final service = PermissionService(
        port: InMemoryPermissionAdapter(),
        registry: registry,
      );
      final customReq = await service.request('bluetooth', ctx);
      expect(customReq.isOk, isTrue);
      expect(customReq.valueOrNull?.status, PermissionStatus.granted);

      final unknownReq = await service.request('nonexistent_scope', ctx);
      expect(unknownReq.isErr, isTrue);
      expect(unknownReq.errorOrNull?.code, 'unknown_scope');

      // Unknown scope check on InMemoryPermissionAdapter reports undetermined.
      final unknownCheck = await service.check('nonexistent_scope', ctx);
      expect(unknownCheck.valueOrNull, PermissionStatus.undetermined);
    });

    test('register/reset/clear platform port lifecycle', () async {
      expect(registeredPlatformPort, isNull);
      final fallback1 = defaultPermissionPort();
      final fallback2 = defaultPermissionPort();
      expect(fallback1, isA<InMemoryPermissionAdapter>());
      expect(fallback2, isA<InMemoryPermissionAdapter>());
      expect(identical(fallback1, fallback2), isFalse);

      final created = <_FakePermissionPort>[];
      registerPlatformPermissionPort(() {
        final p = _FakePermissionPort('first-${created.length}');
        created.add(p);
        return p;
      });
      expect(permissionPlatformPorts.port, same(created.first));
      expect(defaultPermissionPort(), same(created.first));
      expect(registeredPlatformPort, same(created.first));

      // Re-registering replaces and disposes the previous port.
      final second = _FakePermissionPort('second');
      registerPlatformPermissionPort(() => second);
      await Future<void>.delayed(Duration.zero);
      expect(created.first.disposeCount, greaterThanOrEqualTo(1));
      expect(defaultPermissionPort(), same(second));

      // resetPlatformPermissionPort disposes live port while preserving factory.
      await resetPlatformPermissionPort();
      expect(registeredPlatformPort, isNull);
      expect(second.disposeCount, greaterThanOrEqualTo(1));

      // clearPlatformPermissionPort forgets the factory entirely.
      await clearPlatformPermissionPort();
      expect(registeredPlatformPort, isNull);
      expect(defaultPermissionPort(), isA<InMemoryPermissionAdapter>());

      // Verify factory-rebuilt behavior after reset.
      var builds = 0;
      registerPlatformPermissionPort(
        () => _FakePermissionPort('rebuilt-${++builds}'),
      );
      expect(builds, 1);
      await resetPlatformPermissionPort();
      final rebuilt = defaultPermissionPort();
      expect(rebuilt, isA<_FakePermissionPort>());
      expect((rebuilt as _FakePermissionPort).label, 'rebuilt-2');

      // ignore: avoid_print
      print('[PASS] REQ-02: custom scope registry & platform port registry');
    });
  });

  group('REQ-03: MethodChannelPermissionAdapter offline', () {
    test(
      'maps all wire statuses, unknown status, openSettings & errors',
      () async {
        final platform = _ScriptedPermissionsPlatform();
        final adapter = MethodChannelPermissionAdapter(platform: platform);
        expect(adapter.platform, same(platform));

        const statusPairs = <String, PermissionStatus>{
          PermissionWireStatus.granted: PermissionStatus.granted,
          PermissionWireStatus.denied: PermissionStatus.denied,
          PermissionWireStatus.permanentlyDenied:
              PermissionStatus.permanentlyDenied,
          PermissionWireStatus.restricted: PermissionStatus.restricted,
          PermissionWireStatus.limited: PermissionStatus.limited,
          PermissionWireStatus.undetermined: PermissionStatus.undetermined,
          // Forward-compatible unknown wire value degrades to undetermined.
          'provisional': PermissionStatus.undetermined,
        };

        for (final entry in statusPairs.entries) {
          platform.checkResponses = {'camera': entry.key};
          platform.requestResponses = {'camera': entry.key};
          final checked = await adapter.check('camera', ctx);
          final requested = await adapter.request('camera', ctx);
          expect(checked.isOk, isTrue);
          expect(
            checked.valueOrNull,
            entry.value,
            reason: 'check ${entry.key}',
          );
          expect(requested.isOk, isTrue);
          expect(
            requested.valueOrNull?.status,
            entry.value,
            reason: 'request ${entry.key}',
          );
        }

        // Absent scope degrades safely to undetermined.
        platform.checkResponses = const {};
        expect(
          (await adapter.check('missing', ctx)).valueOrNull,
          PermissionStatus.undetermined,
        );

        platform.openSettingsResponse = true;
        expect((await adapter.openSettings(ctx)).valueOrNull, isTrue);
        platform.openSettingsResponse = false;
        expect((await adapter.openSettings(ctx)).valueOrNull, isFalse);

        // PlatformException maps to canonical channel error code.
        platform.nextError = PlatformException(code: 'boom', message: 'failed');
        final platformErr = await adapter.check('camera', ctx);
        expect(platformErr.isErr, isTrue);
        expect(platformErr.errorOrNull?.code, core.zfaPlatformChannelErrorCode);

        // MissingPluginException maps to canonical missing plugin code.
        platform.nextError = MissingPluginException('not registered');
        final missingErr = await adapter.request('camera', ctx);
        expect(missingErr.isErr, isTrue);
        expect(missingErr.errorOrNull?.code, core.zfaPlatformMissingPluginCode);

        platform.nextError = null;
        final cancelled = core.ZfaContext.root(
          cancellation: core.CancellationToken()..cancel('stop'),
        );
        final cancelledRes = await adapter.openSettings(cancelled);
        expect(cancelledRes.isErr, isTrue);

        await adapter.dispose();
        expect(platform.disposeCount, 1);

        // ignore: avoid_print
        print('[PASS] REQ-03: MethodChannelPermissionAdapter offline');
      },
    );
  });

  group('REQ-07: Zorphy v3 RBAC entities, composite keys & companions', () {
    test('exercises all 7 Zorphy parents, 3 composite keys & companions', () {
      // 1. Permission + companions
      final perm = Permission.fromTrusted(
        id: 'perm.camera.capture',
        name: 'Camera Capture',
        description: 'Allows taking photos.',
        scopeId: 'camera',
      );
      expect(perm.principalKey, 'perm.camera.capture');
      expect(Permission.idPointer, '/id');
      expect(Permission.namePointer, '/name');
      expect(Permission.descriptionPointer, '/description');
      expect(Permission.scopeIdPointer, '/scopeId');
      expect(Permission.descriptor, isNotNull);
      expect(Permission.lenses.name.get(perm), 'Camera Capture');
      expect(Permission.resolvePath('/scopeId')?.get(perm), 'camera');
      expect(PermissionFields.all, hasLength(4));
      expect(Permission.fromJson(perm.toJson()).valueOrNull, perm);
      expect(Permission.fromWire(perm.toWire()).valueOrNull, perm);
      final permCopy = perm.copyWith(name: 'Updated');
      final permPatch = PermissionPatch.diff(perm, permCopy);
      expect(permPatch.isNotEmpty, isTrue);
      expect(permPatch.apply(perm), permCopy);
      expect(permPatch.invert(perm).apply(permCopy), perm);
      expect(
        PermissionPatch.fromWire(permPatch.toWire()).valueOrNull?.apply(perm),
        permCopy,
      );
      expect(permPatch.toEnvelope(principalKey: perm.principalKey), isNotEmpty);
      expect(
        PermissionPatch().withDescription('New').apply(perm).description,
        'New',
      );
      expect(PermissionMockData.list(count: 2), hasLength(2));
      expect(PermissionMockData.samplePatch(), isA<PermissionPatch>());
      expect(
        Permission.fromWire(PermissionWireFixtures.validMap()).isOk,
        isTrue,
      );
      expect(PermissionWireFixtures.corruptMaps(), isNotEmpty);

      // 2. Role + companions
      final role = Role.fromTrusted(
        id: 'role.editor',
        name: 'Editor',
        description: 'Can edit content.',
      );
      expect(role.principalKey, 'role.editor');
      expect(Role.fromJson(role.toJson()).valueOrNull, role);
      expect(Role.fromWire(role.toWire()).valueOrNull, role);
      expect(RoleFields.all, hasLength(3));
      expect(Role.lenses.id.get(role), 'role.editor');
      final rolePatch = RolePatch.diff(role, role.copyWith(name: 'Admin'));
      expect(rolePatch.apply(role).name, 'Admin');
      expect(RoleMockData.single(), isA<Role>());
      expect(Role.fromWire(RoleWireFixtures.validMap()).isOk, isTrue);

      // 3. PermissionScope + companions
      final scope = BuiltInPermissionScopes.camera;
      expect(scope.principalKey, 'camera');
      expect(PermissionScope.fromJson(scope.toJson()).valueOrNull, scope);
      expect(PermissionScope.fromWire(scope.toWire()).valueOrNull, scope);
      expect(PermissionScopeFields.all, hasLength(4));
      expect(PermissionScope.lenses.platformGroup.get(scope), 'media');
      expect(
        PermissionScopePatch()
            .withPlatformGroup('video')
            .apply(scope)
            .platformGroup,
        'video',
      );
      expect(PermissionScopeMockData.single(), isA<PermissionScope>());
      expect(
        PermissionScope.fromWire(PermissionScopeWireFixtures.validMap()).isOk,
        isTrue,
      );

      // 4. PermissionRequestResult + companions
      final result = PermissionRequestResult.fromTrusted(
        scope: 'camera',
        status: PermissionStatus.granted,
        requestedAt: 1700000000000,
      );
      expect(
        PermissionRequestResult.fromJson(result.toJson()).valueOrNull,
        result,
      );
      expect(
        PermissionRequestResult.fromWire(result.toWire()).valueOrNull,
        result,
      );
      expect(PermissionRequestResultFields.all, hasLength(3));
      expect(PermissionRequestResult.lenses.scope.get(result), 'camera');
      expect(
        PermissionRequestResultMockData.single(),
        isA<PermissionRequestResult>(),
      );

      // 5. UserPermission + composite key + KeyField + companions
      const UserPermissionKey upKeyA = (
        userId: 'u-1',
        permissionId: 'perm.camera.capture',
      );
      const UserPermissionKey upKeyB = (
        permissionId: 'perm.camera.capture',
        userId: 'u-1',
      );
      expect(upKeyA, equals(upKeyB));
      expect(upKeyA.hashCode, equals(upKeyB.hashCode));
      final up = UserPermission.fromTrusted(
        userId: 'u-1',
        permissionId: 'perm.camera.capture',
        grantedAt: 1700000000000,
      );
      expect(
        up.principalKey,
        equals({'userId': upKeyA.userId, 'permissionId': upKeyA.permissionId}),
      );
      expect(UserPermission.fromJson(up.toJson()).valueOrNull, up);
      expect(UserPermission.fromWire(up.toWire()).valueOrNull, up);
      expect(
        UserPermissionFields.key.equals(
          userId: 'u-1',
          permissionId: 'perm.camera.capture',
        ),
        isNotNull,
      );
      expect(UserPermissionKeyField().asc(), isNotNull);
      expect(UserPermissionKeyField().desc(), isNotNull);
      expect(UserPermissionKeyField().isIn([upKeyA]), isNotNull);
      expect(UserPermissionPatch().withGrantedAt(42).apply(up).grantedAt, 42);
      expect(
        UserPermissionMockData.single(key: upKeyA).principalKey,
        equals({'userId': upKeyA.userId, 'permissionId': upKeyA.permissionId}),
      );
      expect(
        UserPermission.fromWire(UserPermissionWireFixtures.validMap()).isOk,
        isTrue,
      );

      // 6. UserRole + composite key + KeyField + companions
      const UserRoleKey urKey = (userId: 'u-1', roleId: 'role.editor');
      final ur = UserRole.fromTrusted(
        userId: 'u-1',
        roleId: 'role.editor',
        assignedAt: 1700000000000,
      );
      expect(
        ur.principalKey,
        equals({'userId': urKey.userId, 'roleId': urKey.roleId}),
      );
      expect(UserRole.fromJson(ur.toJson()).valueOrNull, ur);
      expect(UserRole.fromWire(ur.toWire()).valueOrNull, ur);
      expect(
        UserRoleFields.key.equals(userId: 'u-1', roleId: 'role.editor'),
        isNotNull,
      );
      expect(UserRoleKeyField().asc(), isNotNull);
      expect(UserRoleKeyField().desc(), isNotNull);
      expect(UserRoleKeyField().isIn([urKey]), isNotNull);
      expect(UserRolePatch().withAssignedAt(99).apply(ur).assignedAt, 99);
      expect(
        UserRoleMockData.single(key: urKey).principalKey,
        equals({'userId': urKey.userId, 'roleId': urKey.roleId}),
      );
      expect(UserRole.fromWire(UserRoleWireFixtures.validMap()).isOk, isTrue);

      // 7. RolePermission + composite key + KeyField + companions
      const RolePermissionKey rpKey = (
        roleId: 'role.editor',
        permissionId: 'perm.camera.capture',
      );
      final rp = RolePermission.fromTrusted(
        roleId: 'role.editor',
        permissionId: 'perm.camera.capture',
      );
      expect(
        rp.principalKey,
        equals({'roleId': rpKey.roleId, 'permissionId': rpKey.permissionId}),
      );
      expect(RolePermission.fromJson(rp.toJson()).valueOrNull, rp);
      expect(RolePermission.fromWire(rp.toWire()).valueOrNull, rp);
      expect(
        RolePermissionFields.key.equals(
          roleId: 'role.editor',
          permissionId: 'perm.camera.capture',
        ),
        isNotNull,
      );
      expect(RolePermissionKeyField().asc(), isNotNull);
      expect(RolePermissionKeyField().desc(), isNotNull);
      expect(RolePermissionKeyField().isIn([rpKey]), isNotNull);
      expect(
        RolePermissionPatch().withRoleId('role.viewer').apply(rp).roleId,
        'role.viewer',
      );
      expect(
        RolePermissionMockData.single(key: rpKey).principalKey,
        equals({'roleId': rpKey.roleId, 'permissionId': rpKey.permissionId}),
      );
      expect(
        RolePermission.fromWire(RolePermissionWireFixtures.validMap()).isOk,
        isTrue,
      );

      // ignore: avoid_print
      print(
        '[PASS] REQ-07: Zorphy v3 RBAC entities, composite keys & companions',
      );
    });
  });

  group('REQ-08: in-memory RBAC store & typed data sources', () {
    test(
      'store isolation, InMemoryStoreOps & CRUD across 5 data sources',
      () async {
        final storeA = InMemoryPermissionStore();
        final storeB = InMemoryPermissionStore();

        final permDsA = InMemoryPermissionDataSource(storeA);
        final permDsB = InMemoryPermissionDataSource(storeB);
        final roleDsA = InMemoryRoleDataSource(storeA);
        final userPermDsA = InMemoryUserPermissionDataSource(storeA);
        final userRoleDsA = InMemoryUserRoleDataSource(storeA);
        final rolePermDsA = InMemoryRolePermissionDataSource(storeA);

        // InMemoryStoreOps contract
        expect(InMemoryStoreOps.notFound('x').code, 'not_found');
        expect(InMemoryStoreOps.duplicate('x').code, 'duplicate_id');
        expect(InMemoryStoreOps.invalidQuery('id').code, 'invalid_query');
        expect(
          InMemoryStoreOps.require(
            const EntityQuery(params: {'id': 'a'}),
            'id',
          ).valueOrNull,
          'a',
        );
        expect(
          InMemoryStoreOps.require(const EntityQuery(), 'id').errorOrNull?.code,
          'invalid_query',
        );
        expect(
          InMemoryStoreOps.keyOf(
            const EntityQuery(params: {'userId': 'u', 'roleId': 'r'}),
            ['userId', 'roleId'],
          ).valueOrNull,
          '["u","r"]',
        );

        final perm = Permission.fromTrusted(
          id: 'p1',
          name: 'Read Camera',
          description: 'Read',
          scopeId: 'camera',
        );
        expect((await permDsA.create(perm, ctx)).isOk, isTrue);
        // Duplicate rejected cleanly.
        expect(
          (await permDsA.create(perm, ctx)).errorOrNull?.code,
          'duplicate_id',
        );
        // Store B is completely isolated.
        expect(
          (await permDsB.get(
            const EntityQuery(params: {'id': 'p1'}),
            ctx,
          )).errorOrNull?.code,
          'not_found',
        );

        final role = Role.fromTrusted(
          id: 'r1',
          name: 'Photographer',
          description: 'Takes photos',
        );
        expect((await roleDsA.create(role, ctx)).isOk, isTrue);

        final up = UserPermission.fromTrusted(
          userId: 'u1',
          permissionId: 'p1',
          grantedAt: 1,
        );
        expect((await userPermDsA.create(up, ctx)).isOk, isTrue);
        expect(
          (await userPermDsA.get(
            const EntityQuery(params: {'userId': 'u1', 'permissionId': 'p1'}),
            ctx,
          )).valueOrNull,
          up,
        );
        expect(
          (await userPermDsA.delete(
            const EntityQuery(params: {'userId': 'u1', 'permissionId': 'p1'}),
            ctx,
          )).isOk,
          isTrue,
        );
        // Missing delete returns typed not_found (never throws StateError).
        expect(
          (await userPermDsA.delete(
            const EntityQuery(params: {'userId': 'u1', 'permissionId': 'p1'}),
            ctx,
          )).errorOrNull?.code,
          'not_found',
        );

        final ur = UserRole.fromTrusted(
          userId: 'u1',
          roleId: 'r1',
          assignedAt: 2,
        );
        expect((await userRoleDsA.create(ur, ctx)).isOk, isTrue);
        expect(
          (await userRoleDsA.delete(
            const EntityQuery(params: {'userId': 'u1', 'roleId': 'r1'}),
            ctx,
          )).isOk,
          isTrue,
        );

        final rp = RolePermission.fromTrusted(roleId: 'r1', permissionId: 'p1');
        expect((await rolePermDsA.create(rp, ctx)).isOk, isTrue);
        expect(
          (await rolePermDsA.delete(
            const EntityQuery(params: {'roleId': 'r1', 'permissionId': 'p1'}),
            ctx,
          )).isOk,
          isTrue,
        );

        storeA.clear();
        expect(storeA.permissions, isEmpty);
        expect(storeA.roles, isEmpty);

        // ignore: avoid_print
        print('[PASS] REQ-08: in-memory RBAC store & typed data sources');
      },
    );
  });

  group('REQ-09: RBAC repositories & EntityQuery contract', () {
    test(
      'typed repository interfaces support filtering, offset & limit',
      () async {
        final store = InMemoryPermissionStore();
        final PermissionRepository permRepo = InMemoryPermissionDataSource(
          store,
        );
        final RoleRepository roleRepo = InMemoryRoleDataSource(store);
        final UserPermissionRepository upRepo =
            InMemoryUserPermissionDataSource(store);
        final UserRoleRepository urRepo = InMemoryUserRoleDataSource(store);
        final RolePermissionRepository rpRepo =
            InMemoryRolePermissionDataSource(store);

        for (var i = 1; i <= 3; i++) {
          await permRepo.create(
            Permission.fromTrusted(
              id: 'p$i',
              name: 'Perm $i',
              description: 'Desc $i',
              scopeId: i == 3 ? 'photos' : 'camera',
            ),
            ctx,
          );
        }

        final cameraPerms = await permRepo.getList(
          const EntityQuery(params: {'scopeId': 'camera'}),
          ctx,
        );
        expect(cameraPerms.valueOrNull, hasLength(2));

        final paged = await permRepo.getList(
          const EntityQuery(offset: 1, limit: 1),
          ctx,
        );
        expect(paged.valueOrNull, hasLength(1));
        expect(paged.valueOrNull?.first.id, 'p2');

        await roleRepo.create(
          Role.fromTrusted(
            id: 'r1',
            name: 'Media',
            description: 'Media access',
          ),
          ctx,
        );
        expect(
          (await roleRepo.getList(
            const EntityQuery(params: {'name': 'Media'}),
            ctx,
          )).valueOrNull,
          hasLength(1),
        );
        await upRepo.create(
          UserPermission.fromTrusted(
            userId: 'u1',
            permissionId: 'p1',
            grantedAt: 1,
          ),
          ctx,
        );
        await urRepo.create(
          UserRole.fromTrusted(userId: 'u1', roleId: 'r1', assignedAt: 1),
          ctx,
        );
        await rpRepo.create(
          RolePermission.fromTrusted(roleId: 'r1', permissionId: 'p2'),
          ctx,
        );
        expect(
          (await upRepo.getList(
            const EntityQuery(params: {'userId': 'u1'}),
            ctx,
          )).valueOrNull,
          hasLength(1),
        );
        expect(
          (await urRepo.getList(
            const EntityQuery(params: {'userId': 'u1'}),
            ctx,
          )).valueOrNull,
          hasLength(1),
        );
        expect(
          (await rpRepo.getList(
            const EntityQuery(params: {'roleId': 'r1'}),
            ctx,
          )).valueOrNull,
          hasLength(1),
        );

        // ignore: avoid_print
        print('[PASS] REQ-09: RBAC repositories & EntityQuery contract');
      },
    );
  });

  group('REQ-10: RBAC use cases, params & PermissionsModule lifecycle', () {
    test('direct + role-inherited grants, deduplication, revocation & module start/stop', () async {
      final module = PermissionsModule();
      expect(module.id, 'zuraffa_permissions');
      expect(module.dependsOn, isEmpty);
      expect(module.isStarted, isFalse);

      final registry = core.ZfaTypeRegistry();
      module.registerDescriptors(registry);
      expect((await module.start(ctx)).isOk, isTrue);
      expect(module.isStarted, isTrue);

      final CreatePermissionUseCase createPerm = module.createPermission;
      final CreateRoleUseCase createRole = module.createRole;
      final GrantPermissionToRoleUseCase grantToRole =
          module.grantPermissionToRole;
      final GrantPermissionToUserUseCase grantToUser =
          module.grantPermissionToUser;
      final RevokePermissionFromUserUseCase revokeFromUser =
          module.revokePermissionFromUser;
      final AssignRoleToUserUseCase assignRole = module.assignRoleToUser;
      final RemoveRoleFromUserUseCase removeRole = module.removeRoleFromUser;
      final CheckPermissionUseCase checkPerm = module.checkPermission;
      final ListUserPermissionsUseCase listPerms = module.listUserPermissions;

      await createPerm.execute(
        Permission.fromTrusted(
          id: 'perm.camera',
          name: 'Camera',
          description: 'Use camera',
          scopeId: 'camera',
        ),
        ctx,
      );
      await createPerm.execute(
        Permission.fromTrusted(
          id: 'perm.photos',
          name: 'Photos',
          description: 'Use photos',
          scopeId: 'photos',
        ),
        ctx,
      );
      await createRole.execute(
        Role.fromTrusted(
          id: 'role.media',
          name: 'Media',
          description: 'Media role',
        ),
        ctx,
      );
      await grantToRole.execute(
        RolePermission.fromTrusted(
          roleId: 'role.media',
          permissionId: 'perm.camera',
        ),
        ctx,
      );
      await assignRole.execute(
        UserRole.fromTrusted(
          userId: 'alice',
          roleId: 'role.media',
          assignedAt: 100,
        ),
        ctx,
      );
      // Grant perm.camera directly as well (duplicate source) + perm.photos.
      await grantToUser.execute(
        UserPermission.fromTrusted(
          userId: 'alice',
          permissionId: 'perm.camera',
          grantedAt: 101,
        ),
        ctx,
      );
      await grantToUser.execute(
        UserPermission.fromTrusted(
          userId: 'alice',
          permissionId: 'perm.photos',
          grantedAt: 102,
        ),
        ctx,
      );

      // Deduplicated effective permissions = 2.
      final effective = await listPerms.execute(
        const ListUserPermissionsParams(userId: 'alice'),
        ctx,
      );
      expect(effective.valueOrNull?.map((p) => p.id).toSet(), {
        'perm.camera',
        'perm.photos',
      });

      // Revoking direct perm.camera keeps effective access granted via role.media.
      expect(
        (await revokeFromUser.execute(
          const RevokePermissionParams(
            userId: 'alice',
            permissionId: 'perm.camera',
          ),
          ctx,
        )).isOk,
        isTrue,
      );
      expect(
        (await checkPerm.execute(
          const CheckPermissionParams(
            userId: 'alice',
            permissionId: 'perm.camera',
          ),
          ctx,
        )).valueOrNull,
        isTrue,
      );

      // Removing role.media revokes inherited perm.camera.
      expect(
        (await removeRole.execute(
          const RemoveRoleParams(userId: 'alice', roleId: 'role.media'),
          ctx,
        )).isOk,
        isTrue,
      );
      expect(
        (await checkPerm.execute(
          const CheckPermissionParams(
            userId: 'alice',
            permissionId: 'perm.camera',
          ),
          ctx,
        )).valueOrNull,
        isFalse,
      );

      // Battle-test probe: empty IDs behave cleanly without throwing.
      expect(
        (await checkPerm.execute(
          const CheckPermissionParams(userId: '', permissionId: ''),
          ctx,
        )).valueOrNull,
        isFalse,
      );
      expect(
        (await listPerms.execute(
          const ListUserPermissionsParams(userId: ''),
          ctx,
        )).valueOrNull,
        isEmpty,
      );
      expect(
        (await revokeFromUser.execute(
          const RevokePermissionParams(userId: '', permissionId: ''),
          ctx,
        )).errorOrNull?.code,
        'invalid_query',
      );
      expect(
        (await removeRole.execute(
          const RemoveRoleParams(userId: '', roleId: ''),
          ctx,
        )).errorOrNull?.code,
        'invalid_query',
      );

      await module.stop();
      expect(module.isStarted, isFalse);

      // ignore: avoid_print
      print(
        '[PASS] REQ-10: RBAC use cases, params & PermissionsModule lifecycle',
      );
      // ignore: avoid_print
      print('ALL CHECKS PASSED');
    });
  });
}
