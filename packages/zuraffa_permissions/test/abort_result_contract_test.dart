import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';

/// Issue #63 — abort-result contract.
///
/// A cancelled (or expired / over-budget) [ZfaContext] must make every
/// `Future<Result<...>>` method return `Err(<typed failure>)`. A
/// `ZfaContextAbortedException` must never escape: `Result` carries only typed
/// [AppFailure] (zuraffa_core `result.dart`), and `abortFailure` is the same
/// ordered probe `throwIfCancelled` uses, as a value. This file pins the
/// contract on all 18 in-memory datasource methods, both access-control use
/// cases and [PermissionsModule.start], with a negative control proving a live
/// context still answers its normal typed results/errors.
void main() {
  late InMemoryPermissionStore store;
  late InMemoryPermissionDataSource permissions;
  late InMemoryRoleDataSource roles;
  late InMemoryUserPermissionDataSource userPermissions;
  late InMemoryUserRoleDataSource userRoles;
  late InMemoryRolePermissionDataSource rolePermissions;
  late CheckPermissionUseCase checkPermission;
  late ListUserPermissionsUseCase listUserPermissions;

  final permission = Permission.fromTrusted(
    id: 'perm.camera.read',
    name: 'Read camera',
    description: 'Allows reading from the camera.',
    scopeId: 'camera',
  );
  final role = Role.fromTrusted(
    id: 'role.editor',
    name: 'Editor',
    description: 'Can edit content.',
  );
  final grant = UserPermission.fromTrusted(
    userId: 'user-1',
    permissionId: 'perm.camera.read',
    grantedAt: 0,
  );
  final assignment = UserRole.fromTrusted(
    userId: 'user-1',
    roleId: 'role.editor',
    assignedAt: 0,
  );
  final membership = RolePermission.fromTrusted(
    roleId: 'role.editor',
    permissionId: 'perm.camera.read',
  );

  setUp(() {
    store = InMemoryPermissionStore();
    permissions = InMemoryPermissionDataSource(store);
    roles = InMemoryRoleDataSource(store);
    userPermissions = InMemoryUserPermissionDataSource(store);
    userRoles = InMemoryUserRoleDataSource(store);
    rolePermissions = InMemoryRolePermissionDataSource(store);
    checkPermission = CheckPermissionUseCase(
      userPermissions,
      userRoles,
      rolePermissions,
    );
    listUserPermissions = ListUserPermissionsUseCase(
      userPermissions,
      userRoles,
      rolePermissions,
      permissions,
    );
  });

  /// The issue's cancelled context: a token cancelled before any call.
  ZfaContext cancelled() => ZfaContext.root(
    cancellation: CancellationToken()..cancel('caller cancelled'),
  );

  /// A call on a cancelled context must complete with
  /// Err(CancelledFailure('caller cancelled')) and never throw.
  Future<void> expectAbortedAsErr(
    Future<Result<dynamic, AppFailure>> future,
  ) async {
    final result = await future; // a throw fails the test right here
    expect(result.isErr, isTrue, reason: 'expected Err, got Ok');
    final failure = result.errorOrNull;
    expect(failure, isA<CancelledFailure>());
    expect(failure!.message, 'caller cancelled');
  }

  group('in-memory datasources: cancelled context returns Err', () {
    test('InMemoryPermissionDataSource: get/getList/create', () async {
      final ctx = cancelled();
      await expectAbortedAsErr(
        permissions.get(EntityQuery(params: {'id': permission.id}), ctx),
      );
      await expectAbortedAsErr(
        permissions.getList(EntityQuery(params: {}), ctx),
      );
      await expectAbortedAsErr(permissions.create(permission, ctx));
    });

    test('InMemoryRoleDataSource: get/getList/create', () async {
      final ctx = cancelled();
      await expectAbortedAsErr(
        roles.get(EntityQuery(params: {'id': role.id}), ctx),
      );
      await expectAbortedAsErr(roles.getList(EntityQuery(params: {}), ctx));
      await expectAbortedAsErr(roles.create(role, ctx));
    });

    test(
      'InMemoryUserPermissionDataSource: get/getList/create/delete',
      () async {
        final ctx = cancelled();
        await expectAbortedAsErr(
          userPermissions.get(
            EntityQuery(
              params: {
                'userId': grant.userId,
                'permissionId': grant.permissionId,
              },
            ),
            ctx,
          ),
        );
        await expectAbortedAsErr(
          userPermissions.getList(EntityQuery(params: {}), ctx),
        );
        await expectAbortedAsErr(userPermissions.create(grant, ctx));
        await expectAbortedAsErr(
          userPermissions.delete(
            EntityQuery(
              params: {
                'userId': grant.userId,
                'permissionId': grant.permissionId,
              },
            ),
            ctx,
          ),
        );
      },
    );

    test('InMemoryUserRoleDataSource: get/getList/create/delete', () async {
      final ctx = cancelled();
      await expectAbortedAsErr(
        userRoles.get(
          EntityQuery(
            params: {'userId': assignment.userId, 'roleId': assignment.roleId},
          ),
          ctx,
        ),
      );
      await expectAbortedAsErr(userRoles.getList(EntityQuery(params: {}), ctx));
      await expectAbortedAsErr(userRoles.create(assignment, ctx));
      await expectAbortedAsErr(
        userRoles.delete(
          EntityQuery(
            params: {'userId': assignment.userId, 'roleId': assignment.roleId},
          ),
          ctx,
        ),
      );
    });

    test(
      'InMemoryRolePermissionDataSource: get/getList/create/delete',
      () async {
        final ctx = cancelled();
        await expectAbortedAsErr(
          rolePermissions.get(
            EntityQuery(
              params: {
                'roleId': membership.roleId,
                'permissionId': membership.permissionId,
              },
            ),
            ctx,
          ),
        );
        await expectAbortedAsErr(
          rolePermissions.getList(EntityQuery(params: {}), ctx),
        );
        await expectAbortedAsErr(rolePermissions.create(membership, ctx));
        await expectAbortedAsErr(
          rolePermissions.delete(
            EntityQuery(
              params: {
                'roleId': membership.roleId,
                'permissionId': membership.permissionId,
              },
            ),
            ctx,
          ),
        );
      },
    );
  });

  group('access control use cases: cancelled context returns Err', () {
    test('CheckPermissionUseCase.execute', () async {
      final result = await checkPermission.execute(
        const CheckPermissionParams(
          userId: 'user-1',
          permissionId: 'perm.camera.read',
        ),
        cancelled(),
      );
      expect(result.isErr, isTrue);
      expect(result.errorOrNull, isA<CancelledFailure>());
      expect(result.errorOrNull!.message, 'caller cancelled');
    });

    test('ListUserPermissionsUseCase.execute', () async {
      final result = await listUserPermissions.execute(
        const ListUserPermissionsParams(userId: 'user-1'),
        cancelled(),
      );
      expect(result.isErr, isTrue);
      expect(result.errorOrNull, isA<CancelledFailure>());
      expect(result.errorOrNull!.message, 'caller cancelled');
    });
  });

  group('PermissionsModule.start: cancelled context returns Err', () {
    test('start on a cancelled context', () async {
      final result = await PermissionsModule().start(cancelled());
      expect(result.isErr, isTrue);
      expect(result.errorOrNull, isA<CancelledFailure>());
      expect(result.errorOrNull!.message, 'caller cancelled');
    });
  });

  group('negative control: live context answers normally, never cancelled', () {
    test(
      'InMemoryPermissionDataSource: not_found / Ok / duplicate_id',
      () async {
        final ctx = ZfaContext.root();
        expect(
          (await permissions.get(
            EntityQuery(params: {'id': 'missing'}),
            ctx,
          )).errorOrNull!.code,
          'not_found',
        );
        expect(
          (await permissions.getList(EntityQuery(params: {}), ctx)).valueOrNull,
          isEmpty,
        );
        expect((await permissions.create(permission, ctx)).isOk, isTrue);
        expect(
          (await permissions.create(permission, ctx)).errorOrNull!.code,
          'duplicate_id',
        );
      },
    );

    test('InMemoryRoleDataSource: not_found / Ok / duplicate_id', () async {
      final ctx = ZfaContext.root();
      expect(
        (await roles.get(
          EntityQuery(params: {'id': 'missing'}),
          ctx,
        )).errorOrNull!.code,
        'not_found',
      );
      expect(
        (await roles.getList(EntityQuery(params: {}), ctx)).valueOrNull,
        isEmpty,
      );
      expect((await roles.create(role, ctx)).isOk, isTrue);
      expect((await roles.create(role, ctx)).errorOrNull!.code, 'duplicate_id');
    });

    test(
      'InMemoryUserPermissionDataSource: not_found / Ok / duplicate_grant',
      () async {
        final ctx = ZfaContext.root();
        expect(
          (await userPermissions.get(
            EntityQuery(
              params: {
                'userId': grant.userId,
                'permissionId': grant.permissionId,
              },
            ),
            ctx,
          )).errorOrNull!.code,
          'not_found',
        );
        expect(
          (await userPermissions.getList(
            EntityQuery(params: {}),
            ctx,
          )).valueOrNull,
          isEmpty,
        );
        expect((await userPermissions.create(grant, ctx)).isOk, isTrue);
        expect(
          (await userPermissions.create(grant, ctx)).errorOrNull!.code,
          'duplicate_grant',
        );
      },
    );

    test(
      'InMemoryUserRoleDataSource: not_found / Ok / duplicate_assignment',
      () async {
        final ctx = ZfaContext.root();
        expect(
          (await userRoles.get(
            EntityQuery(
              params: {
                'userId': assignment.userId,
                'roleId': assignment.roleId,
              },
            ),
            ctx,
          )).errorOrNull!.code,
          'not_found',
        );
        expect(
          (await userRoles.getList(EntityQuery(params: {}), ctx)).valueOrNull,
          isEmpty,
        );
        expect((await userRoles.create(assignment, ctx)).isOk, isTrue);
        expect(
          (await userRoles.create(assignment, ctx)).errorOrNull!.code,
          'duplicate_assignment',
        );
      },
    );

    test(
      'InMemoryRolePermissionDataSource: not_found / Ok / duplicate_membership',
      () async {
        final ctx = ZfaContext.root();
        expect(
          (await rolePermissions.get(
            EntityQuery(
              params: {
                'roleId': membership.roleId,
                'permissionId': membership.permissionId,
              },
            ),
            ctx,
          )).errorOrNull!.code,
          'not_found',
        );
        expect(
          (await rolePermissions.getList(
            EntityQuery(params: {}),
            ctx,
          )).valueOrNull,
          isEmpty,
        );
        expect((await rolePermissions.create(membership, ctx)).isOk, isTrue);
        expect(
          (await rolePermissions.create(membership, ctx)).errorOrNull!.code,
          'duplicate_membership',
        );
      },
    );

    test(
      'access control use cases: normal results on a live context',
      () async {
        final ctx = ZfaContext.root();
        final check = await checkPermission.execute(
          const CheckPermissionParams(
            userId: 'user-1',
            permissionId: 'perm.camera.read',
          ),
          ctx,
        );
        expect(check.isOk, isTrue);
        expect(
          check.valueOrNull,
          isFalse,
        ); // empty store: denied, not cancelled

        final listed = await listUserPermissions.execute(
          const ListUserPermissionsParams(userId: 'user-1'),
          ctx,
        );
        expect(listed.isOk, isTrue);
        expect(listed.valueOrNull, isEmpty);

        final started = await PermissionsModule().start(ctx);
        expect(started.isOk, isTrue);
      },
    );
  });
}
