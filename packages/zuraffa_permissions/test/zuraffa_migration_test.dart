import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';
import 'package:zuraffa_permissions/src/data/repositories/data_permission_repository.dart';
import 'package:zuraffa_permissions/src/data/repositories/data_role_permission_repository.dart';
import 'package:zuraffa_permissions/src/data/repositories/data_role_repository.dart';
import 'package:zuraffa_permissions/src/data/repositories/data_user_permission_repository.dart';
import 'package:zuraffa_permissions/src/data/repositories/data_user_role_repository.dart';

/// The v8 kernel migration (issue #19): permission and role domain objects are
/// Zorphy v3 entities, persistence flows through plain datasources and
/// repositories, every use case takes a trailing [ZfaContext] and answers
/// `Result<T, AppFailure>`, and [PermissionsModule] composes the stack with no
/// service locator.
void main() {
  final context = ZfaContext.root();

  group('FR-001: permission domain objects are Zorphy entities', () {
    test('Permission carries a unique identifier and scope link', () {
      final permission = Permission.fromTrusted(
        id: 'perm.camera.read',
        name: 'Read camera',
        description: 'Allows reading from the camera.',
        scopeId: 'camera',
      );
      expect(permission.id, 'perm.camera.read');
      expect(permission.scopeId, 'camera');
      expect(permission.name, 'Read camera');
    });

    test('Role is an entity with a unique identifier', () {
      final role = Role.fromTrusted(
        id: 'role.content-editor',
        name: 'Content editor',
        description: 'May edit content.',
      );
      expect(role.id, 'role.content-editor');
      expect(role.name, 'Content editor');
    });

    test('UserPermission links a user to a granted permission', () {
      final grant = UserPermission.fromTrusted(
        userId: 'user-1',
        permissionId: 'perm.camera.read',
        grantedAt: 1700000000000,
      );
      expect(grant.userId, 'user-1');
      expect(grant.permissionId, 'perm.camera.read');
    });

    test('UserRole links a user to an assigned role', () {
      final assignment = UserRole.fromTrusted(
        userId: 'user-1',
        roleId: 'role.content-editor',
        assignedAt: 1700000000000,
      );
      expect(assignment.userId, 'user-1');
      expect(assignment.roleId, 'role.content-editor');
    });

    test('RolePermission joins a role to one of its permissions', () {
      final join = RolePermission.fromTrusted(
        roleId: 'role.content-editor',
        permissionId: 'perm.article.publish',
      );
      expect(join.roleId, 'role.content-editor');
      expect(join.permissionId, 'perm.article.publish');
    });

    test('entities round-trip through the Zorphy wire codec', () {
      final role = Role.fromTrusted(
        id: 'role.admin',
        name: 'Admin',
        description: 'Administrator.',
      );
      final restored = Role.fromJson(role.toJson()).getOrThrow();
      expect(restored.id, role.id);
      expect(restored.name, role.name);

      final permission = Permission.fromTrusted(
        id: 'perm.a',
        name: 'A',
        description: 'desc',
        scopeId: 'camera',
      );
      final restoredPermission = Permission.fromJson(
        permission.toJson(),
      ).getOrThrow();
      expect(restoredPermission.id, permission.id);
      expect(restoredPermission.scopeId, permission.scopeId);
    });
  });

  group('FR-003: access control runs through v8 use cases', () {
    late InMemoryPermissionStore store;
    late CheckPermissionUseCase checkPermission;
    late AssignRoleToUserUseCase assignRole;
    late RemoveRoleFromUserUseCase removeRole;
    late GrantPermissionToUserUseCase grantPermission;
    late RevokePermissionFromUserUseCase revokePermission;
    late ListUserPermissionsUseCase listUserPermissions;
    late CreatePermissionUseCase createPermission;
    late CreateRoleUseCase createRole;
    late GrantPermissionToRoleUseCase grantPermissionToRole;

    setUp(() async {
      store = InMemoryPermissionStore();
      final permissionRepo = DataPermissionRepository(
        InMemoryPermissionDataSource(store),
      );
      final roleRepo = DataRoleRepository(InMemoryRoleDataSource(store));
      final userPermissionRepo = DataUserPermissionRepository(
        InMemoryUserPermissionDataSource(store),
      );
      final userRoleRepo = DataUserRoleRepository(
        InMemoryUserRoleDataSource(store),
      );
      final rolePermissionRepo = DataRolePermissionRepository(
        InMemoryRolePermissionDataSource(store),
      );

      createPermission = CreatePermissionUseCase(permissionRepo);
      createRole = CreateRoleUseCase(roleRepo);
      grantPermissionToRole = GrantPermissionToRoleUseCase(rolePermissionRepo);
      checkPermission = CheckPermissionUseCase(
        userPermissionRepo,
        userRoleRepo,
        rolePermissionRepo,
      );
      assignRole = AssignRoleToUserUseCase(userRoleRepo);
      removeRole = RemoveRoleFromUserUseCase(userRoleRepo);
      grantPermission = GrantPermissionToUserUseCase(userPermissionRepo);
      revokePermission = RevokePermissionFromUserUseCase(userPermissionRepo);
      listUserPermissions = ListUserPermissionsUseCase(
        userPermissionRepo,
        userRoleRepo,
        rolePermissionRepo,
        permissionRepo,
      );

      await createPermission.execute(
        Permission.fromTrusted(
          id: 'perm.camera.read',
          name: 'Read camera',
          description: '',
          scopeId: 'camera',
        ),
        context,
      );
      await createPermission.execute(
        Permission.fromTrusted(
          id: 'perm.article.publish',
          name: 'Publish article',
          description: '',
          scopeId: 'storage',
        ),
        context,
      );
      await createRole.execute(
        Role.fromTrusted(
          id: 'role.publisher',
          name: 'Publisher',
          description: '',
        ),
        context,
      );
      await grantPermissionToRole.execute(
        RolePermission.fromTrusted(
          roleId: 'role.publisher',
          permissionId: 'perm.article.publish',
        ),
        context,
      );
    });

    test('a user with no grants holds no permission', () async {
      final allowed = await checkPermission.execute(
        const CheckPermissionParams(
          userId: 'user-1',
          permissionId: 'perm.camera.read',
        ),
        context,
      );
      expect(allowed.valueOrNull, isFalse);
    });

    test('a direct user grant satisfies the check (FR-003)', () async {
      await grantPermission.execute(
        UserPermission.fromTrusted(
          userId: 'user-1',
          permissionId: 'perm.camera.read',
          grantedAt: 1700000000000,
        ),
        context,
      );
      final allowed = await checkPermission.execute(
        const CheckPermissionParams(
          userId: 'user-1',
          permissionId: 'perm.camera.read',
        ),
        context,
      );
      expect(allowed.valueOrNull, isTrue);
    });

    test('a role assignment grants the role permissions (FR-003)', () async {
      await assignRole.execute(
        UserRole.fromTrusted(
          userId: 'user-2',
          roleId: 'role.publisher',
          assignedAt: 1700000000000,
        ),
        context,
      );
      final allowed = await checkPermission.execute(
        const CheckPermissionParams(
          userId: 'user-2',
          permissionId: 'perm.article.publish',
        ),
        context,
      );
      expect(
        allowed.valueOrNull,
        isTrue,
        reason: 'role membership implies its permissions',
      );
    });

    test('revoking a direct grant removes the access', () async {
      await grantPermission.execute(
        UserPermission.fromTrusted(
          userId: 'user-3',
          permissionId: 'perm.camera.read',
          grantedAt: 1700000000000,
        ),
        context,
      );
      await revokePermission.execute(
        const RevokePermissionParams(
          userId: 'user-3',
          permissionId: 'perm.camera.read',
        ),
        context,
      );
      final allowed = await checkPermission.execute(
        const CheckPermissionParams(
          userId: 'user-3',
          permissionId: 'perm.camera.read',
        ),
        context,
      );
      expect(allowed.valueOrNull, isFalse);
    });

    test('removing a role assignment drops role-derived access', () async {
      await assignRole.execute(
        UserRole.fromTrusted(
          userId: 'user-4',
          roleId: 'role.publisher',
          assignedAt: 1700000000000,
        ),
        context,
      );
      await removeRole.execute(
        const RemoveRoleParams(userId: 'user-4', roleId: 'role.publisher'),
        context,
      );
      final allowed = await checkPermission.execute(
        const CheckPermissionParams(
          userId: 'user-4',
          permissionId: 'perm.article.publish',
        ),
        context,
      );
      expect(allowed.valueOrNull, isFalse);
    });

    test(
      'effective permissions merge direct grants and role grants, deduped',
      () async {
        await grantPermission.execute(
          UserPermission.fromTrusted(
            userId: 'user-5',
            permissionId: 'perm.camera.read',
            grantedAt: 1700000000000,
          ),
          context,
        );
        await assignRole.execute(
          UserRole.fromTrusted(
            userId: 'user-5',
            roleId: 'role.publisher',
            assignedAt: 1700000000000,
          ),
          context,
        );
        await grantPermission.execute(
          UserPermission.fromTrusted(
            userId: 'user-5',
            permissionId: 'perm.article.publish',
            grantedAt: 1700000000001,
          ),
          context,
        );
        final permissions = await listUserPermissions.execute(
          const ListUserPermissionsParams(userId: 'user-5'),
          context,
        );
        final ids = permissions.valueOrNull!.map((p) => p.id).toSet();
        expect(ids, {
          'perm.camera.read',
          'perm.article.publish',
        }, reason: 'direct + role-derived grants merge without duplicates');
        expect(permissions.valueOrNull, hasLength(ids.length));
      },
    );
  });

  group('FR-002/FR-004: the module replaces the service locator', () {
    test('PermissionsModule exposes the use cases and repositories', () async {
      final module = PermissionsModule();
      await module.start(context);
      addTearDown(module.stop);

      expect(module.checkPermission, isA<CheckPermissionUseCase>());
      expect(module.assignRoleToUser, isA<AssignRoleToUserUseCase>());
      expect(module.listUserPermissions, isA<ListUserPermissionsUseCase>());
      expect(module.permissions, isA<PermissionRepository>());
      expect(module.roles, isA<RoleRepository>());
    });

    test('the module wires the pure-Dart in-memory store', () async {
      final module = PermissionsModule(store: InMemoryPermissionStore());
      await module.start(context);
      addTearDown(module.stop);

      expect(module.permissions, isNotNull);
      expect(module.checkPermission, isNotNull);
    });

    test(
      'the migration surface is exported from the package root (FR-004)',
      () {
        // FR-004: the public API is fully accessible from a host Zuraffa app
        // with a single package import — every new type resolves here.
        expect(Permission, isNotNull);
        expect(Role, isNotNull);
        expect(UserPermission, isNotNull);
        expect(UserRole, isNotNull);
        expect(RolePermission, isNotNull);
        expect(InMemoryPermissionStore, isNotNull);
        expect(CheckPermissionUseCase, isNotNull);
        expect(CheckPermissionParams, isNotNull);
        expect(AssignRoleToUserUseCase, isNotNull);
        expect(RevokePermissionFromUserUseCase, isNotNull);
        expect(PermissionsModule, isNotNull);
      },
    );
  });
}
