import 'package:zuraffa_core/zuraffa_core.dart';

import '../entities/enums/permission_status.dart';
import '../entities/permission_request_result/permission_request_result.dart';

/// The technology-agnostic permission contract (FR-001).
///
/// Consumers program against this port; platform adapters
/// (zuraffa_permissions_android/ios/…) implement it. The default
/// [InMemoryPermissionAdapter] is a pure-Dart state machine so the whole
/// package — and every app's permission logic — tests without a platform.
///
/// Every method takes the ambient [ZfaContext] as its trailing parameter and
/// returns a typed [Result]: a platform failure is an `Err(AppFailure)`,
/// never a thrown raw exception.
///
/// It is also a [ZfaPlatformPort] (`zuraffa_core#362`), so implementations live
/// in a [ZfaPlatformPortRegistry] that owns their lifecycle: [dispose] releases
/// them and the registry's `resetForTesting` forgets them.
abstract class PermissionPort implements ZfaPlatformPort {
  /// Returns the current status of [scope] without prompting.
  Future<Result<PermissionStatus, AppFailure>> check(
    String scope,
    ZfaContext context,
  );

  /// Requests [scope]:
  /// - `undetermined` → prompts (adapter-defined) and returns the outcome.
  /// - `granted`/`denied` → returns the current status unchanged.
  /// - `permanentlyDenied` → returns the status WITHOUT prompting (FR-005);
  ///   the caller decides whether to route the user to [openSettings].
  Future<Result<PermissionRequestResult, AppFailure>> request(
    String scope,
    ZfaContext context,
  );

  /// Opens the OS settings page where the user can change permissions.
  /// Returns whether settings could be launched at all.
  Future<Result<bool, AppFailure>> openSettings(ZfaContext context);

  /// Releases every resource this port holds.
  ///
  /// The default is a no-op for the stateless adapters; an implementation that
  /// owns a channel, a timer or a native handle overrides it. Idempotent and
  /// never throws, per the [ZfaPlatformPort] contract.
  @override
  Future<void> dispose() async {}
}
