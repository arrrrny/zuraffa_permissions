import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions/zuraffa_permissions.dart';

/// Issue #62 — the `PermissionScope` CRUD surface must back a real
/// in-memory datasource. Before the fix the module wires
/// `PermissionScopeRemoteDataSource`, whose every method answers
/// `Err(unimplemented_remote)`, so every assertion below fails on the
/// unfixed tree with that code.
void main() {
  final context = ZfaContext.root();

  late PermissionsModule module;

  setUp(() async {
    module = PermissionsModule();
    final started = await module.start(context);
    expect(started.isOk, isTrue);
    addTearDown(module.stop);
  });

  PermissionScope bluetoothScope() => PermissionScope.fromTrusted(
    id: 'bluetooth',
    name: 'Bluetooth',
    description: 'Bluetooth devices and adapters',
    platformGroup: 'connectivity',
  );

  group('createPermissionScope', () {
    test('creates a custom scope and returns Ok with it', () async {
      final created = await module.createPermissionScope.execute(
        bluetoothScope(),
        context,
      );
      expect(created.isOk, isTrue);
      expect(created.valueOrNull?.id, 'bluetooth');
      expect(created.valueOrNull?.name, 'Bluetooth');
      expect(created.valueOrNull?.platformGroup, 'connectivity');
    });

    test('rejects a duplicate id with duplicate_id', () async {
      final first = await module.createPermissionScope.execute(
        bluetoothScope(),
        context,
      );
      expect(first.isOk, isTrue);

      final second = await module.createPermissionScope.execute(
        bluetoothScope(),
        context,
      );
      expect(second.isErr, isTrue);
      expect(second.errorOrNull?.code, 'duplicate_id');
    });

    test('rejects an empty id with invalid_query', () async {
      final created = await module.createPermissionScope.execute(
        PermissionScope.fromTrusted(
          id: '',
          name: 'Empty',
          description: 'Empty id',
          platformGroup: 'connectivity',
        ),
        context,
      );
      expect(created.isErr, isTrue);
      expect(created.errorOrNull?.code, 'invalid_query');
    });
  });

  group('getPermissionScope', () {
    test('returns the created scope by id', () async {
      await module.createPermissionScope.execute(bluetoothScope(), context);

      final fetched = await module.getPermissionScope.execute(
        EntityQuery(params: {'id': 'bluetooth'}),
        context,
      );
      expect(fetched.isOk, isTrue);
      expect(fetched.valueOrNull?.id, 'bluetooth');
      expect(
        fetched.valueOrNull?.description,
        'Bluetooth devices and adapters',
      );
    });

    test('answers not_found for an unknown id', () async {
      final fetched = await module.getPermissionScope.execute(
        EntityQuery(params: {'id': 'does-not-exist'}),
        context,
      );
      expect(fetched.isErr, isTrue);
      expect(fetched.errorOrNull?.code, 'not_found');
    });

    test('answers invalid_query for an empty id', () async {
      final fetched = await module.getPermissionScope.execute(
        EntityQuery(params: {'id': ''}),
        context,
      );
      expect(fetched.isErr, isTrue);
      expect(fetched.errorOrNull?.code, 'invalid_query');
    });
  });

  group('getPermissionScopeList', () {
    test('filters by platformGroup', () async {
      await module.createPermissionScope.execute(bluetoothScope(), context);
      await module.createPermissionScope.execute(
        PermissionScope.fromTrusted(
          id: 'wifi',
          name: 'Wi-Fi',
          description: 'Wireless networks',
          platformGroup: 'connectivity',
        ),
        context,
      );
      await module.createPermissionScope.execute(
        PermissionScope.fromTrusted(
          id: 'camera',
          name: 'Camera',
          description: 'Camera capture',
          platformGroup: 'media',
        ),
        context,
      );

      final list = await module.getPermissionScopeList.execute(
        EntityQuery(params: {'platformGroup': 'connectivity'}),
        context,
      );
      expect(list.isOk, isTrue);
      expect(
        list.valueOrNull!.map((s) => s.id).toList(),
        containsAll(<String>['bluetooth', 'wifi']),
      );
      expect(
        list.valueOrNull!.map((s) => s.id).toList(),
        isNot(contains('camera')),
      );
    });

    test('filters by description', () async {
      await module.createPermissionScope.execute(bluetoothScope(), context);

      final list = await module.getPermissionScopeList.execute(
        EntityQuery(params: {'description': 'Bluetooth devices and adapters'}),
        context,
      );
      expect(list.isOk, isTrue);
      expect(list.valueOrNull!.map((s) => s.id), contains('bluetooth'));
    });
  });

  group('store isolation', () {
    test(
      'two module instances without a shared store do not see each other',
      () async {
        final first = PermissionsModule();
        expect((await first.start(context)).isOk, isTrue);
        addTearDown(first.stop);

        final second = PermissionsModule();
        expect((await second.start(context)).isOk, isTrue);
        addTearDown(second.stop);

        await first.createPermissionScope.execute(bluetoothScope(), context);

        final seenBySecond = await second.getPermissionScope.execute(
          EntityQuery(params: {'id': 'bluetooth'}),
          context,
        );
        expect(seenBySecond.isErr, isTrue);
        expect(seenBySecond.errorOrNull?.code, 'not_found');
      },
    );
  });
}
