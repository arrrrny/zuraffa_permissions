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
    // Public named args (register/boundPort/invoke/liveResourceCount) are the
    // constructor API; the private fields (_register/_boundPort/_invoke/
    // _liveResourceCount) back the interface's invoke()/liveResourceCount members,
    // so an initializing formal would rename the public parameter — a false positive.
  }) : _register = register, // ignore: prefer_initializing_formals
       // Public named args are the API; private field keeps it internal (false positive).
       _boundPort = boundPort, // ignore: prefer_initializing_formals
       // Public named args are the API; private field keeps it internal (false positive).
       _invoke = invoke, // ignore: prefer_initializing_formals
       // Public named args are the API; private field keeps it internal (false positive).
       _liveResourceCount = liveResourceCount; // ignore: prefer_initializing_formals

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
