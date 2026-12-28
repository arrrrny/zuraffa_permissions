import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_permissions_platform_interface/testing.dart';
import 'package:zuraffa_permissions_platform_interface/zuraffa_permissions_platform_interface.dart';

final class _FakePlatform extends ZuraffaPermissionsPlatform {
  bool disposed = false;

  @override
  Future<Map<String, String>> checkPermissions(List<String> scopes) async => {
    for (final scope in scopes) scope: PermissionWireStatus.granted,
  };

  @override
  Future<Map<String, String>> requestPermissions(List<String> scopes) async => {
    for (final scope in scopes) scope: PermissionWireStatus.denied,
  };

  @override
  Future<bool> openSettings() async => true;

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

final class _NoopModule extends ZfaModule {
  @override
  String get id => 'platform_interface_example';

  @override
  Set<String> get dependsOn => const <String>{};

  @override
  void registerDescriptors(ZfaTypeRegistry registry) {}

  @override
  void configure(ZfaBootstrapBuilder builder) {}

  @override
  Future<Result<void, AppFailure>> start(ZfaContext context) async =>
      const Ok(null);

  @override
  Future<void> stop() async {}
}

void _assert(bool condition, String message) {
  if (!condition) {
    throw StateError('Assertion failed: $message');
  }
}

Future<void> main() async {
  // REQ-04: PermissionWireStatus, ZuraffaPermissionsPlatform & default fallback.
  const wireValues = [
    PermissionWireStatus.granted,
    PermissionWireStatus.denied,
    PermissionWireStatus.permanentlyDenied,
    PermissionWireStatus.undetermined,
    PermissionWireStatus.restricted,
    PermissionWireStatus.limited,
  ];
  _assert(wireValues.toSet().length == 6, 'all 6 wire statuses are distinct');

  final initialInstance = ZuraffaPermissionsPlatform.instance;
  _assert(
    initialInstance is DefaultZuraffaPermissionsPlatform,
    'default instance is DefaultZuraffaPermissionsPlatform',
  );
  final checked = await initialInstance.checkPermissions(['camera', 'photos']);
  _assert(
    checked['camera'] == PermissionWireStatus.undetermined &&
        checked['photos'] == PermissionWireStatus.undetermined,
    'default checkPermissions reports undetermined',
  );
  final requested = await initialInstance.requestPermissions(['camera']);
  _assert(
    requested['camera'] == PermissionWireStatus.undetermined,
    'default requestPermissions reports undetermined',
  );
  _assert(
    await initialInstance.openSettings() == false,
    'default openSettings returns false',
  );

  var tokenRejected = false;
  try {
    ZuraffaPermissionsPlatform.verifyToken(Object());
  } on AssertionError {
    tokenRejected = true;
  }
  _assert(tokenRejected, 'verifyToken rejects foreign objects');

  final fake = _FakePlatform();
  ZuraffaPermissionsPlatform.instance = fake;
  _assert(
    identical(ZuraffaPermissionsPlatform.instance, fake),
    'instance swap stores fake platform',
  );
  _assert(
    (await ZuraffaPermissionsPlatform.instance.checkPermissions([
          'camera',
        ]))['camera'] ==
        PermissionWireStatus.granted,
    'fake checkPermissions returns granted',
  );
  _assert(
    (await ZuraffaPermissionsPlatform.instance.requestPermissions([
          'camera',
        ]))['camera'] ==
        PermissionWireStatus.denied,
    'fake requestPermissions returns denied',
  );
  _assert(
    await ZuraffaPermissionsPlatform.instance.openSettings(),
    'fake openSettings returns true',
  );
  await fake.dispose();
  _assert(fake.disposed, 'dispose sets flag');
  ZuraffaPermissionsPlatform.instance = initialInstance;
  print('[PASS] REQ-04: platform wire status & default fallback');

  // REQ-05: PermissionPlatformConformanceSubject contract.
  final defaultSubject = PermissionPlatformConformanceSubject(
    name: 'default_platform',
    module: _NoopModule(),
    register: () {
      ZuraffaPermissionsPlatform.instance = DefaultZuraffaPermissionsPlatform();
    },
    boundPort: () => ZuraffaPermissionsPlatform.instance,
    invoke: (context) async {
      final abort = context.abortFailure;
      if (abort != null) return Err(abort);
      final map = await ZuraffaPermissionsPlatform.instance.checkPermissions([
        'camera',
      ]);
      return Ok(map['camera']);
    },
    platformErrors: const <Object, String>{},
    liveResourceCount: () => 0,
  );
  _assert(defaultSubject.name == 'default_platform', 'subject name');
  _assert(
    defaultSubject.registerWith() is DefaultZuraffaPermissionsPlatform,
    'default subject registerWith returns DefaultZuraffaPermissionsPlatform',
  );
  _assert(
    (await defaultSubject.invoke(defaultSubject.liveContext())).valueOrNull ==
        PermissionWireStatus.undetermined,
    'default subject live invoke returns undetermined',
  );
  _assert(
    (await defaultSubject.invoke(defaultSubject.cancelledContext())).isErr,
    'default subject cancelled invoke returns Err',
  );

  final fakeSubject = PermissionPlatformConformanceSubject(
    name: 'fake_platform',
    module: _NoopModule(),
    register: () {
      ZuraffaPermissionsPlatform.instance = _FakePlatform();
    },
    boundPort: () => ZuraffaPermissionsPlatform.instance,
    invoke: (context) async {
      final abort = context.abortFailure;
      if (abort != null) return Err(abort);
      final map = await ZuraffaPermissionsPlatform.instance.checkPermissions([
        'camera',
      ]);
      return Ok(map['camera']);
    },
    platformErrors: const <Object, String>{},
    liveResourceCount: () => 1,
  );
  _assert(
    fakeSubject.registerWith() is _FakePlatform,
    'fake subject registerWith returns _FakePlatform',
  );
  _assert(
    (await fakeSubject.invoke(fakeSubject.liveContext())).valueOrNull ==
        PermissionWireStatus.granted,
    'fake subject live invoke returns granted',
  );
  _assert(
    (await fakeSubject.invoke(fakeSubject.cancelledContext())).isErr,
    'fake subject cancelled invoke returns Err',
  );
  _assert(fakeSubject.liveResourceCount == 1, 'fake subject live count is 1');

  // Restore default instance so no global state leaks.
  ZuraffaPermissionsPlatform.instance = initialInstance;
  print('[PASS] REQ-05: platform interface conformance subject');
  print('ALL CHECKS PASSED');
}
