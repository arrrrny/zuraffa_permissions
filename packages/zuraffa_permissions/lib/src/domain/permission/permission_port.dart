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
/// A port is also a [ZfaPlatformPort]: [dispose] releases whatever native
/// resources it holds (the default releases nothing). Platform packages
/// register their adapter in `permissionPlatformPorts`, a
/// [ZfaPlatformPortRegistry] whose lifecycle the module owns.
abstract class PermissionPort implements ZfaPlatformPort {
  /// Releases the resources this port holds. Idempotent, never throws.
  @override
  Future<void> dispose() async {}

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
}
