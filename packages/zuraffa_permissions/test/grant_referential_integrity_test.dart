import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';

/// #65: the grant use cases must validate the referenced `Permission`/`Role`
/// ids before writing, so a grant can never reference an entity that does not
/// exist in the store. Before the fix, `GrantPermissionToUserUseCase` stored a
/// dangling grant, `CheckPermissionUseCase` reported `Ok(true)` for the missing
/// permission, and `ListUserPermissionsUseCase` failed the whole listing.
void main() {
  final context = ZfaContext.root();

  late InMemoryPermissionStore store;
  late InMemoryPermissionDataSource permissionRepo;
  late InMemoryRoleDataSource roleRepo;
  late InMemoryUserPermissionDataSource userPermissionRepo;
  late InMemoryUserRoleDataSource userRoleRepo;
  late InMemoryRolePermissionDataSource rolePermissionRepo;
  late GrantPermissionToUserUseCase grantPermissionToUser;
  late GrantPermissionToRoleUseCase grantPermissionToRole;
  late AssignRoleToUserUseCase assignRoleToUser;
  late CheckPermissionUseCase checkPermission;

  setUp(() {
    store = InMemoryPermissionStore();
    permissionRepo = InMemoryPermissionDataSource(store);
    roleRepo = InMemoryRoleDataSource(store);
    userPermissionRepo = InMemoryUserPermissionDataSource(store);
    userRoleRepo = InMemoryUserRoleDataSource(store);
    rolePermissionRepo = InMemoryRolePermissionDataSource(store);

    grantPermissionToUser = GrantPermissionToUserUseCase(
      userPermissionRepo,
      permissionRepo,
    );
    grantPermissionToRole = GrantPermissionToRoleUseCase(
      rolePermissionRepo,
      roleRepo,
      permissionRepo,
    );
    assignRoleToUser = AssignRoleToUserUseCase(userRoleRepo, roleRepo);
    checkPermission = CheckPermissionUseCase(
      userPermissionRepo,
      userRoleRepo,
      rolePermissionRepo,
    );
  });

  group('GrantPermissionToUserUseCase validates the permission', () {
    test('rejects a grant to a missing permission with not_found and stores '
        'nothing', () async {
      final result = await grantPermissionToUser.execute(
        UserPermission.fromTrusted(
          userId: 'u1',
          permissionId: 'perm.missing',
          grantedAt: 1700000000000,
        ),
        context,
      );

      expect(result.isErr, isTrue);
      final failure = result.errorOrNull!;
      expect(failure.code, 'not_found');
      expect(failure.message, contains('permission'));
      expect(store.userPermissions, isEmpty);
    });

    test(
      'grants once the permission exists and CheckPermission confirms it',
      () async {
        await permissionRepo.create(
          Permission.fromTrusted(
            id: 'perm.real',
            name: 'Real',
            description: '',
            scopeId: 's',
          ),
          context,
        );

        final result = await grantPermissionToUser.execute(
          UserPermission.fromTrusted(
            userId: 'u1',
            permissionId: 'perm.real',
            grantedAt: 1700000000000,
          ),
          context,
        );
        expect(result.isOk, isTrue);

        final check = await checkPermission.execute(
          const CheckPermissionParams(userId: 'u1', permissionId: 'perm.real'),
          context,
        );
        expect(check.valueOrNull, isTrue);
      },
    );
  });

  group('GrantPermissionToRoleUseCase validates role and permission', () {
    test('rejects a grant whose role is missing with not_found and stores '
        'nothing', () async {
      final result = await grantPermissionToRole.execute(
        RolePermission.fromTrusted(
          roleId: 'role.missing',
          permissionId: 'perm.real',
        ),
        context,
      );

      expect(result.isErr, isTrue);
      expect(result.errorOrNull!.code, 'not_found');
      expect(result.errorOrNull!.message, contains('role'));
      expect(store.rolePermissions, isEmpty);
    });

    test('rejects a grant whose permission is missing with not_found and '
        'stores nothing', () async {
      await roleRepo.create(
        Role.fromTrusted(id: 'role.real', name: 'Real', description: ''),
        context,
      );

      final result = await grantPermissionToRole.execute(
        RolePermission.fromTrusted(
          roleId: 'role.real',
          permissionId: 'perm.missing',
        ),
        context,
      );

      expect(result.isErr, isTrue);
      expect(result.errorOrNull!.code, 'not_found');
      expect(result.errorOrNull!.message, contains('permission'));
      expect(store.rolePermissions, isEmpty);
    });

    test(
      'grants once both references exist and the role grants its permissions',
      () async {
        await permissionRepo.create(
          Permission.fromTrusted(
            id: 'perm.real',
            name: 'Real',
            description: '',
            scopeId: 's',
          ),
          context,
        );
        await roleRepo.create(
          Role.fromTrusted(id: 'role.real', name: 'Real', description: ''),
          context,
        );

        final granted = await grantPermissionToRole.execute(
          RolePermission.fromTrusted(
            roleId: 'role.real',
            permissionId: 'perm.real',
          ),
          context,
        );
        expect(granted.isOk, isTrue);

        final assigned = await assignRoleToUser.execute(
          UserRole.fromTrusted(
            userId: 'u1',
            roleId: 'role.real',
            assignedAt: 1700000000000,
          ),
          context,
        );
        expect(assigned.isOk, isTrue);

        final check = await checkPermission.execute(
          const CheckPermissionParams(userId: 'u1', permissionId: 'perm.real'),
          context,
        );
        expect(check.valueOrNull, isTrue);
      },
    );
  });

  group('AssignRoleToUserUseCase validates the role', () {
    test('rejects an assignment to a missing role with not_found and stores '
        'nothing', () async {
      final result = await assignRoleToUser.execute(
        UserRole.fromTrusted(
          userId: 'u1',
          roleId: 'role.missing',
          assignedAt: 1700000000000,
        ),
        context,
      );

      expect(result.isErr, isTrue);
      expect(result.errorOrNull!.code, 'not_found');
      expect(result.errorOrNull!.message, contains('role'));
      expect(store.userRoles, isEmpty);
    });

    test(
      'assigns once the role exists and the role grants its permissions',
      () async {
        await permissionRepo.create(
          Permission.fromTrusted(
            id: 'perm.real',
            name: 'Real',
            description: '',
            scopeId: 's',
          ),
          context,
        );
        await roleRepo.create(
          Role.fromTrusted(id: 'role.real', name: 'Real', description: ''),
          context,
        );
        await grantPermissionToRole.execute(
          RolePermission.fromTrusted(
            roleId: 'role.real',
            permissionId: 'perm.real',
          ),
          context,
        );

        final assigned = await assignRoleToUser.execute(
          UserRole.fromTrusted(
            userId: 'u1',
            roleId: 'role.real',
            assignedAt: 1700000000000,
          ),
          context,
        );
        expect(assigned.isOk, isTrue);

        final check = await checkPermission.execute(
          const CheckPermissionParams(userId: 'u1', permissionId: 'perm.real'),
          context,
        );
        expect(check.valueOrNull, isTrue);
      },
    );
  });

  group('PermissionsModule wires the validation through its getters', () {
    test('rejects missing references and succeeds once entities exist via '
        'module.createPermission / module.createRole', () async {
      final module = PermissionsModule();
      final started = await module.start(context);
      expect(started.isOk, isTrue);
      addTearDown(module.stop);

      final badGrant = await module.grantPermissionToUser.execute(
        UserPermission.fromTrusted(
          userId: 'u1',
          permissionId: 'perm.missing',
          grantedAt: 1700000000000,
        ),
        context,
      );
      expect(badGrant.isErr, isTrue);
      expect(badGrant.errorOrNull!.code, 'not_found');

      final badAssign = await module.assignRoleToUser.execute(
        UserRole.fromTrusted(
          userId: 'u1',
          roleId: 'role.missing',
          assignedAt: 1700000000000,
        ),
        context,
      );
      expect(badAssign.isErr, isTrue);
      expect(badAssign.errorOrNull!.code, 'not_found');

      await module.createPermission.execute(
        Permission.fromTrusted(
          id: 'perm.real',
          name: 'Real',
          description: '',
          scopeId: 's',
        ),
        context,
      );
      await module.createRole.execute(
        Role.fromTrusted(id: 'role.real', name: 'Real', description: ''),
        context,
      );

      final okRoleGrant = await module.grantPermissionToRole.execute(
        RolePermission.fromTrusted(
          roleId: 'role.real',
          permissionId: 'perm.real',
        ),
        context,
      );
      expect(okRoleGrant.isOk, isTrue);

      final okGrant = await module.grantPermissionToUser.execute(
        UserPermission.fromTrusted(
          userId: 'u1',
          permissionId: 'perm.real',
          grantedAt: 1700000000000,
        ),
        context,
      );
      expect(okGrant.isOk, isTrue);

      final okAssign = await module.assignRoleToUser.execute(
        UserRole.fromTrusted(
          userId: 'u2',
          roleId: 'role.real',
          assignedAt: 1700000000000,
        ),
        context,
      );
      expect(okAssign.isOk, isTrue);

      final check = await module.checkPermission.execute(
        const CheckPermissionParams(userId: 'u2', permissionId: 'perm.real'),
        context,
      );
      expect(check.valueOrNull, isTrue);
    });
  });
}
