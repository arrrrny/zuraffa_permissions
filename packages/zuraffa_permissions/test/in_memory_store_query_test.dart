import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';

/// Issue 61: every field declared on an entity must be honoured by
/// [InMemoryPermissionStore]'s getList projections. [InMemoryStoreOps.filter]
/// compares each [EntityQuery.params] entry against the projection map, so a
/// field missing from a projection yields null and silently drops every row.
void main() {
  final context = ZfaContext.root();

  late InMemoryPermissionStore store;
  late InMemoryPermissionDataSource permissions;
  late InMemoryRoleDataSource roles;
  late InMemoryUserPermissionDataSource userPermissions;
  late InMemoryUserRoleDataSource userRoles;
  late InMemoryRolePermissionDataSource rolePermissions;

  late Permission permissionA;
  late Permission permissionB;
  late Role roleA;
  late Role roleB;
  late UserPermission grantA;
  late UserPermission grantB;
  late UserRole assignmentA;
  late UserRole assignmentB;
  late RolePermission membershipA;
  late RolePermission membershipB;

  /// The three extra rows used by the limit/offset-after-filtering test.
  late Permission bulkA;
  late Permission bulkB;
  late Permission bulkC;

  Future<void> expectQuery<T>(
    String label,
    Future<Result<List<T>, AppFailure>> Function(EntityQuery, ZfaContext)
    getList,
    Map<String, Object?> params,
    List<T> expected,
  ) async {
    final result = await getList(EntityQuery(params: params), context);
    final list = result.valueOrNull;
    expect(list, isNotNull, reason: '$label params=$params must not be an Err');
    expect(list, expected, reason: '$label params=$params');
  }

  setUp(() async {
    store = InMemoryPermissionStore();
    permissions = InMemoryPermissionDataSource(store);
    roles = InMemoryRoleDataSource(store);
    userPermissions = InMemoryUserPermissionDataSource(store);
    userRoles = InMemoryUserRoleDataSource(store);
    rolePermissions = InMemoryRolePermissionDataSource(store);

    permissionA = Permission.fromTrusted(
      id: 'perm-a',
      name: 'read-a',
      description: 'description-a',
      scopeId: 'scope-a',
    );
    permissionB = Permission.fromTrusted(
      id: 'perm-b',
      name: 'read-b',
      description: 'description-b',
      scopeId: 'scope-b',
    );
    roleA = Role.fromTrusted(
      id: 'role-a',
      name: 'role-a-name',
      description: 'role-description-a',
    );
    roleB = Role.fromTrusted(
      id: 'role-b',
      name: 'role-b-name',
      description: 'role-description-b',
    );
    grantA = UserPermission.fromTrusted(
      userId: 'user-a',
      permissionId: 'perm-a',
      grantedAt: 1000,
    );
    grantB = UserPermission.fromTrusted(
      userId: 'user-b',
      permissionId: 'perm-b',
      grantedAt: 2000,
    );
    assignmentA = UserRole.fromTrusted(
      userId: 'user-a',
      roleId: 'role-a',
      assignedAt: 3000,
    );
    assignmentB = UserRole.fromTrusted(
      userId: 'user-b',
      roleId: 'role-b',
      assignedAt: 4000,
    );
    membershipA = RolePermission.fromTrusted(
      roleId: 'role-a',
      permissionId: 'perm-a',
    );
    membershipB = RolePermission.fromTrusted(
      roleId: 'role-b',
      permissionId: 'perm-b',
    );
    bulkA = Permission.fromTrusted(
      id: 'perm-bulk-1',
      name: 'bulk',
      description: 'bulk-1',
      scopeId: 'scope-bulk',
    );
    bulkB = Permission.fromTrusted(
      id: 'perm-bulk-2',
      name: 'bulk',
      description: 'bulk-2',
      scopeId: 'scope-bulk',
    );
    bulkC = Permission.fromTrusted(
      id: 'perm-bulk-3',
      name: 'bulk',
      description: 'bulk-3',
      scopeId: 'scope-bulk',
    );

    expect(
      (await permissions.create(permissionA, context)).valueOrNull,
      permissionA,
      reason: 'seed permissionA',
    );
    expect(
      (await permissions.create(permissionB, context)).valueOrNull,
      permissionB,
      reason: 'seed permissionB',
    );
    expect(
      (await roles.create(roleA, context)).valueOrNull,
      roleA,
      reason: 'seed roleA',
    );
    expect(
      (await roles.create(roleB, context)).valueOrNull,
      roleB,
      reason: 'seed roleB',
    );
    expect(
      (await userPermissions.create(grantA, context)).valueOrNull,
      grantA,
      reason: 'seed grantA',
    );
    expect(
      (await userPermissions.create(grantB, context)).valueOrNull,
      grantB,
      reason: 'seed grantB',
    );
    expect(
      (await userRoles.create(assignmentA, context)).valueOrNull,
      assignmentA,
      reason: 'seed assignmentA',
    );
    expect(
      (await userRoles.create(assignmentB, context)).valueOrNull,
      assignmentB,
      reason: 'seed assignmentB',
    );
    expect(
      (await rolePermissions.create(membershipA, context)).valueOrNull,
      membershipA,
      reason: 'seed membershipA',
    );
    expect(
      (await rolePermissions.create(membershipB, context)).valueOrNull,
      membershipB,
      reason: 'seed membershipB',
    );
    expect(
      (await permissions.create(bulkA, context)).valueOrNull,
      bulkA,
      reason: 'seed bulkA',
    );
    expect(
      (await permissions.create(bulkB, context)).valueOrNull,
      bulkB,
      reason: 'seed bulkB',
    );
    expect(
      (await permissions.create(bulkC, context)).valueOrNull,
      bulkC,
      reason: 'seed bulkC',
    );
  });

  group('Permission.getList queries every declared field', () {
    test(
      'id, name, description and scopeId each select the matching row',
      () async {
        final cases = <String, (Map<String, Object?>, Map<String, Object?>)>{
          'id': ({'id': permissionA.id}, {'id': permissionB.id}),
          'name': ({'name': permissionA.name}, {'name': permissionB.name}),
          'description': (
            {'description': permissionA.description},
            {'description': permissionB.description},
          ),
          'scopeId': (
            {'scopeId': permissionA.scopeId},
            {'scopeId': permissionB.scopeId},
          ),
        };
        for (final entry in cases.entries) {
          final (paramsA, paramsB) = entry.value;
          await expectQuery(
            'Permission.${entry.key}',
            permissions.getList,
            paramsA,
            [permissionA],
          );
          await expectQuery(
            'Permission.${entry.key} (B)',
            permissions.getList,
            paramsB,
            [permissionB],
          );
        }
      },
    );
  });

  group('Role.getList queries every declared field', () {
    test('id, name and description each select the matching row', () async {
      final cases = <String, (Map<String, Object?>, Map<String, Object?>)>{
        'id': ({'id': roleA.id}, {'id': roleB.id}),
        'name': ({'name': roleA.name}, {'name': roleB.name}),
        'description': (
          {'description': roleA.description},
          {'description': roleB.description},
        ),
      };
      for (final entry in cases.entries) {
        final (paramsA, paramsB) = entry.value;
        await expectQuery('Role.${entry.key}', roles.getList, paramsA, [roleA]);
        await expectQuery('Role.${entry.key} (B)', roles.getList, paramsB, [
          roleB,
        ]);
      }
    });
  });

  group('UserPermission.getList queries every declared field', () {
    test(
      'userId, permissionId and grantedAt each select the matching row',
      () async {
        final cases = <String, (Map<String, Object?>, Map<String, Object?>)>{
          'userId': ({'userId': grantA.userId}, {'userId': grantB.userId}),
          'permissionId': (
            {'permissionId': grantA.permissionId},
            {'permissionId': grantB.permissionId},
          ),
          'grantedAt': (
            {'grantedAt': grantA.grantedAt},
            {'grantedAt': grantB.grantedAt},
          ),
        };
        for (final entry in cases.entries) {
          final (paramsA, paramsB) = entry.value;
          await expectQuery(
            'UserPermission.${entry.key}',
            userPermissions.getList,
            paramsA,
            [grantA],
          );
          await expectQuery(
            'UserPermission.${entry.key} (B)',
            userPermissions.getList,
            paramsB,
            [grantB],
          );
        }
      },
    );
  });

  group('UserRole.getList queries every declared field', () {
    test(
      'userId, roleId and assignedAt each select the matching row',
      () async {
        final cases = <String, (Map<String, Object?>, Map<String, Object?>)>{
          'userId': (
            {'userId': assignmentA.userId},
            {'userId': assignmentB.userId},
          ),
          'roleId': (
            {'roleId': assignmentA.roleId},
            {'roleId': assignmentB.roleId},
          ),
          'assignedAt': (
            {'assignedAt': assignmentA.assignedAt},
            {'assignedAt': assignmentB.assignedAt},
          ),
        };
        for (final entry in cases.entries) {
          final (paramsA, paramsB) = entry.value;
          await expectQuery(
            'UserRole.${entry.key}',
            userRoles.getList,
            paramsA,
            [assignmentA],
          );
          await expectQuery(
            'UserRole.${entry.key} (B)',
            userRoles.getList,
            paramsB,
            [assignmentB],
          );
        }
      },
    );
  });

  group('RolePermission.getList queries every declared field', () {
    test('roleId and permissionId each select the matching row', () async {
      final cases = <String, (Map<String, Object?>, Map<String, Object?>)>{
        'roleId': (
          {'roleId': membershipA.roleId},
          {'roleId': membershipB.roleId},
        ),
        'permissionId': (
          {'permissionId': membershipA.permissionId},
          {'permissionId': membershipB.permissionId},
        ),
      };
      for (final entry in cases.entries) {
        final (paramsA, paramsB) = entry.value;
        await expectQuery(
          'RolePermission.${entry.key}',
          rolePermissions.getList,
          paramsA,
          [membershipA],
        );
        await expectQuery(
          'RolePermission.${entry.key} (B)',
          rolePermissions.getList,
          paramsB,
          [membershipB],
        );
      }
    });
  });

  group('negative control', () {
    test('a value that matches nothing returns Ok([])', () async {
      await expectQuery('Permission.description', permissions.getList, {
        'description': 'no-such-description',
      }, const <Permission>[]);
      await expectQuery('Role.description', roles.getList, {
        'description': 'no-such-description',
      }, const <Role>[]);
      await expectQuery('UserPermission.grantedAt', userPermissions.getList, {
        'grantedAt': 999999,
      }, const <UserPermission>[]);
      await expectQuery('UserRole.assignedAt', userRoles.getList, {
        'assignedAt': 999999,
      }, const <UserRole>[]);
    });
  });

  group('limit/offset apply after filtering', () {
    test('limit and offset slice the filtered list', () async {
      // Filtered by the projected 'name' (3 matches), then sliced.
      await expectQuery(
        'Permission.name=bulk limit 2',
        permissions.getList,
        {'name': 'bulk'},
        [bulkA, bulkB, bulkC],
      );
      final limited = await permissions.getList(
        EntityQuery(params: {'name': 'bulk'}, limit: 2),
        context,
      );
      expect(limited.valueOrNull, [bulkA, bulkB]);
      final offset = await permissions.getList(
        EntityQuery(params: {'name': 'bulk'}, offset: 2, limit: 1),
        context,
      );
      expect(offset.valueOrNull, [bulkC]);

      // Filtered by the fixed 'description' projection, then limited.
      final filteredLimited = await permissions.getList(
        EntityQuery(params: {'description': 'bulk-2'}, limit: 1),
        context,
      );
      expect(filteredLimited.valueOrNull, [bulkB]);
      final descriptionOffset = await permissions.getList(
        EntityQuery(params: {'description': 'bulk-1'}, offset: 1, limit: 1),
        context,
      );
      expect(descriptionOffset.valueOrNull, <Permission>[]);
    });
  });
}
