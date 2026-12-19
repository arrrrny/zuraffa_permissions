import 'package:zuraffa_core/testing.dart';
import 'package:zuraffa_core/zuraffa_core.dart';

/// The reusable [ZfaPlatformConformanceSubject] for an OS implementation of
/// zuraffa_permissions (arrrrny/zuraffa_core#362).
///
/// An `_android` / `_ios` / `_macos` package supplies its `registerWith`
/// entrypoint, the port it binds, the call under test and its own native
/// error shapes; the rest of the contract (which context the suite uses,
/// which module it starts and stops, what counts as a live resource) is the
/// family's, so it lives here once:
///
/// ```dart
/// ZfaPlatformConformanceSuite(
///   harness: harness,
///   subject: PermissionPlatformConformanceSubject(
///     name: 'zuraffa_permissions_android',
///     module: PermissionsModule(),
///     register: ZuraffaPermissionsAndroid.registerWith,
///     boundPort: () => permissionPlatformPorts.port,
///     invoke: (context) async => (await MethodChannelPermissionAdapter()
///         .check('camera', context)).map<Object?>((status) => status),
///     platformErrors: {
///       PlatformException(code: 'channel-error'): zfaPlatformChannelErrorCode,
///       MissingPluginException('no implementation'):
///           zfaPlatformMissingPluginCode,
///     },
///     liveResourceCount: () => registeredPlatformPort == null ? 0 : 1,
///   ),
/// ).run();
/// ```
class PermissionPlatformConformanceSubject
    implements ZfaPlatformConformanceSubject {
  PermissionPlatformConformanceSubject({
    required this.name,
    required this.module,
    required void Function() register,
    required ZfaPlatformPort? Function() boundPort,
    required Future<Result<Object?, AppFailure>> Function(ZfaContext context)
    invoke,
    required this.platformErrors,
    required int Function() liveResourceCount,
  }) : _register = register,
       _boundPort = boundPort,
       _invoke = invoke,
       _liveResourceCount = liveResourceCount;

  @override
  final String name;

  @override
  final ZfaModule module;

  @override
  final Map<Object, String> platformErrors;

  final void Function() _register;
  final ZfaPlatformPort? Function() _boundPort;
  final Future<Result<Object?, AppFailure>> Function(ZfaContext context)
  _invoke;
  final int Function() _liveResourceCount;

  @override
  ZfaContext liveContext() => ZfaContext.root();

  @override
  ZfaContext cancelledContext() =>
      ZfaContext.root(cancellation: CancellationToken()..cancel('conformance'));

  @override
  Future<Result<Object?, AppFailure>> invoke(ZfaContext context) =>
      _invoke(context);

  @override
  ZfaPlatformPort? registerWith() {
    _register();
    return _boundPort();
  }

  @override
  int get liveResourceCount => _liveResourceCount();
}
