import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart' as core;
import 'package:zuraffa_permissions/zuraffa_permissions.dart';

/// Issue #60 — composite keys in the in-memory RBAC store must be injective.
///
/// Before the fix the keyed datasources built keys as `'${a}::${b}'`, so the
/// distinct pairs `('a::b', 'c')` and `('a', 'b::c')` both encoded to the
/// same string and one grant shadowed, fetched or deleted another. `create`
/// also accepted empty key fields, storing a row that `get`/`delete` could
/// not address. These tests pin the fixed behaviour: JSON-encoded (injective)
/// keys and empty-field rejection with `invalid_query`.
void main() {
  final ctx = core.ZfaContext.root();

  group('composite-key injectivity (issue #60)', () {
    test(
      'UserPermission: (a::b, c) and (a, b::c) are distinct grants',
      () async {
        final store = InMemoryPermissionStore();
        final ds = InMemoryUserPermissionDataSource(store);

        final first = UserPermission.fromTrusted(
          userId: 'a::b',
          permissionId: 'c',
          grantedAt: 1,
        );
        final second = UserPermission.fromTrusted(
          userId: 'a',
          permissionId: 'b::c',
          grantedAt: 2,
        );

        expect((await ds.create(first, ctx)).isOk, isTrue);
        expect((await ds.create(second, ctx)).isOk, isTrue);
        expect(store.userPermissions, hasLength(2));

        expect(
          (await ds.get(
            const core.EntityQuery(
              params: {'userId': 'a::b', 'permissionId': 'c'},
            ),
            ctx,
          )).valueOrNull,
          first,
        );
        expect(
          (await ds.get(
            const core.EntityQuery(
              params: {'userId': 'a', 'permissionId': 'b::c'},
            ),
            ctx,
          )).valueOrNull,
          second,
        );

        expect(
          (await ds.delete(
            const core.EntityQuery(
              params: {'userId': 'a::b', 'permissionId': 'c'},
            ),
            ctx,
          )).isOk,
          isTrue,
        );
        expect(store.userPermissions, hasLength(1));
        expect(
          (await ds.get(
            const core.EntityQuery(
              params: {'userId': 'a', 'permissionId': 'b::c'},
            ),
            ctx,
          )).valueOrNull,
          second,
          reason: 'deleting one grant must not remove its colliding twin',
        );
        expect(
          (await ds.get(
            const core.EntityQuery(
              params: {'userId': 'a::b', 'permissionId': 'c'},
            ),
            ctx,
          )).errorOrNull?.code,
          'not_found',
        );
      },
    );

    test(
      'UserRole: (a::b, c) and (a, b::c) are distinct assignments',
      () async {
        final store = InMemoryPermissionStore();
        final ds = InMemoryUserRoleDataSource(store);

        final first = UserRole.fromTrusted(
          userId: 'a::b',
          roleId: 'c',
          assignedAt: 1,
        );
        final second = UserRole.fromTrusted(
          userId: 'a',
          roleId: 'b::c',
          assignedAt: 2,
        );

        expect((await ds.create(first, ctx)).isOk, isTrue);
        expect((await ds.create(second, ctx)).isOk, isTrue);
        expect(store.userRoles, hasLength(2));

        expect(
          (await ds.get(
            const core.EntityQuery(params: {'userId': 'a::b', 'roleId': 'c'}),
            ctx,
          )).valueOrNull,
          first,
        );
        expect(
          (await ds.get(
            const core.EntityQuery(params: {'userId': 'a', 'roleId': 'b::c'}),
            ctx,
          )).valueOrNull,
          second,
        );

        expect(
          (await ds.delete(
            const core.EntityQuery(params: {'userId': 'a::b', 'roleId': 'c'}),
            ctx,
          )).isOk,
          isTrue,
        );
        expect(store.userRoles, hasLength(1));
        expect(
          (await ds.get(
            const core.EntityQuery(params: {'userId': 'a', 'roleId': 'b::c'}),
            ctx,
          )).valueOrNull,
          second,
        );
      },
    );

    test(
      'RolePermission: (a::b, c) and (a, b::c) are distinct memberships',
      () async {
        final store = InMemoryPermissionStore();
        final ds = InMemoryRolePermissionDataSource(store);

        final first = RolePermission.fromTrusted(
          roleId: 'a::b',
          permissionId: 'c',
        );
        final second = RolePermission.fromTrusted(
          roleId: 'a',
          permissionId: 'b::c',
        );

        expect((await ds.create(first, ctx)).isOk, isTrue);
        expect((await ds.create(second, ctx)).isOk, isTrue);
        expect(store.rolePermissions, hasLength(2));

        expect(
          (await ds.get(
            const core.EntityQuery(
              params: {'roleId': 'a::b', 'permissionId': 'c'},
            ),
            ctx,
          )).valueOrNull,
          first,
        );
        expect(
          (await ds.get(
            const core.EntityQuery(
              params: {'roleId': 'a', 'permissionId': 'b::c'},
            ),
            ctx,
          )).valueOrNull,
          second,
        );

        expect(
          (await ds.delete(
            const core.EntityQuery(
              params: {'roleId': 'a::b', 'permissionId': 'c'},
            ),
            ctx,
          )).isOk,
          isTrue,
        );
        expect(store.rolePermissions, hasLength(1));
        expect(
          (await ds.get(
            const core.EntityQuery(
              params: {'roleId': 'a', 'permissionId': 'b::c'},
            ),
            ctx,
          )).valueOrNull,
          second,
        );
      },
    );
  });

  group('empty-field rejection (issue #60)', () {
    test('Permission.create rejects an empty id and stores nothing', () async {
      final store = InMemoryPermissionStore();
      final ds = InMemoryPermissionDataSource(store);
      final result = await ds.create(
        Permission.fromTrusted(
          id: '',
          name: 'x',
          description: 'y',
          scopeId: 's',
        ),
        ctx,
      );
      expect(result.errorOrNull?.code, 'invalid_query');
      expect(store.permissions, isEmpty);
    });

    test('Role.create rejects an empty id and stores nothing', () async {
      final store = InMemoryPermissionStore();
      final ds = InMemoryRoleDataSource(store);
      final result = await ds.create(
        Role.fromTrusted(id: '', name: 'x', description: 'y'),
        ctx,
      );
      expect(result.errorOrNull?.code, 'invalid_query');
      expect(store.roles, isEmpty);
    });

    test(
      'UserPermission.create rejects an empty key part and stores nothing',
      () async {
        final store = InMemoryPermissionStore();
        final ds = InMemoryUserPermissionDataSource(store);
        expect(
          (await ds.create(
            UserPermission.fromTrusted(
              userId: '',
              permissionId: 'p',
              grantedAt: 1,
            ),
            ctx,
          )).errorOrNull?.code,
          'invalid_query',
        );
        expect(
          (await ds.create(
            UserPermission.fromTrusted(
              userId: 'u',
              permissionId: '',
              grantedAt: 1,
            ),
            ctx,
          )).errorOrNull?.code,
          'invalid_query',
        );
        expect(store.userPermissions, isEmpty);
      },
    );

    test(
      'UserRole.create rejects an empty key part and stores nothing',
      () async {
        final store = InMemoryPermissionStore();
        final ds = InMemoryUserRoleDataSource(store);
        expect(
          (await ds.create(
            UserRole.fromTrusted(userId: '', roleId: 'r', assignedAt: 1),
            ctx,
          )).errorOrNull?.code,
          'invalid_query',
        );
        expect(
          (await ds.create(
            UserRole.fromTrusted(userId: 'u', roleId: '', assignedAt: 1),
            ctx,
          )).errorOrNull?.code,
          'invalid_query',
        );
        expect(store.userRoles, isEmpty);
      },
    );

    test(
      'RolePermission.create rejects an empty key part and stores nothing',
      () async {
        final store = InMemoryPermissionStore();
        final ds = InMemoryRolePermissionDataSource(store);
        expect(
          (await ds.create(
            RolePermission.fromTrusted(roleId: '', permissionId: 'p'),
            ctx,
          )).errorOrNull?.code,
          'invalid_query',
        );
        expect(
          (await ds.create(
            RolePermission.fromTrusted(roleId: 'r', permissionId: ''),
            ctx,
          )).errorOrNull?.code,
          'invalid_query',
        );
        expect(store.rolePermissions, isEmpty);
      },
    );
  });
}
