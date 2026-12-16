import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:zuraffa_core/zuraffa_core.dart';

/// The string statuses exchanged over the MethodChannel (stable wire
/// vocabulary — the typed enum lives in the app-facing package).
abstract final class PermissionWireStatus {
  static const granted = 'granted';
  static const denied = 'denied';
  static const permanentlyDenied = 'permanentlyDenied';
  static const undetermined = 'undetermined';
  static const restricted = 'restricted';
  static const limited = 'limited';
}

/// The native contract every zuraffa_permissions platform package
/// implements: check/request permissions by scope id, open the OS
/// settings page.
///
/// The channel protocol (method → arguments → result):
/// - `checkPermissions` → `[List<String> scopes]` →
///   `Map<Object?, Object?>` scope → wire status string.
/// - `requestPermissions` → `[List<String> scopes]` →
///   `Map<Object?, Object?>` scope → wire status string.
/// - `openSettings` → none → `bool`.
///
/// The registered instance lives in [ports], a typed
/// [ZfaPlatformPortRegistry] (`zuraffa_core#362`) rather than a hand-rolled
/// mutable static: the registry owns the lifecycle ([dispose]) and the test
/// hook ([resetForTesting]), so state never leaks between tests or profiles.
abstract class ZuraffaPermissionsPlatform extends PlatformInterface
    implements ZfaPlatformPort {
  /// Constructs a platform interface.
  ZuraffaPermissionsPlatform() : super(token: _token);

  static final Object _token = Object();

  /// The typed, test-resettable slot holding the registered implementation.
  ///
  /// First read creates [DefaultZuraffaPermissionsPlatform]; a platform
  /// package's `registerWith()` replaces it through [instance].
  static final ZfaPlatformPortRegistry<ZuraffaPermissionsPlatform> ports =
      ZfaPlatformPortRegistry<ZuraffaPermissionsPlatform>(
        DefaultZuraffaPermissionsPlatform.new,
      );

  /// The default instance (overridden by platform packages at
  /// registration time via [instance = ...]).
  static ZuraffaPermissionsPlatform get instance => ports.port;

  /// Platform packages set this to their native implementation.
  static set instance(ZuraffaPermissionsPlatform value) {
    PlatformInterface.verifyToken(value, _token);
    ports.register(value);
  }

  /// Releases the registered implementation and forgets it, so the next
  /// [instance] read creates a fresh default. The registry stays open.
  static Future<void> resetForTesting() => ports.resetForTesting();

  /// Releases every resource this platform holds.
  ///
  /// The default implementation is a no-op: a MethodChannel client holds no
  /// native handle. Implementations that own one override this; the registry
  /// calls it from [ports]' teardown.
  @override
  Future<void> dispose() async {}

  /// Returns the current status for every scope (wire status strings,
  /// absent scopes map to `undetermined`).
  Future<Map<String, String>> checkPermissions(List<String> scopes);

  /// Requests every scope and returns the resulting statuses. Native
  /// implementations must resolve every requested scope exactly once
  /// (granted/denied/permanentlyDenied per the OS verdict).
  Future<Map<String, String>> requestPermissions(List<String> scopes);

  /// Opens the OS settings page; returns whether it could be launched.
  Future<bool> openSettings();
}

/// The fallback used when no platform package registered — reports
/// every scope as undetermined and cannot open settings. This makes
/// the interface safe to depend on before a platform package loads
/// (tests, pure-Dart hosts).
class DefaultZuraffaPermissionsPlatform extends ZuraffaPermissionsPlatform {
  @override
  Future<Map<String, String>> checkPermissions(List<String> scopes) async => {
    for (final scope in scopes) scope: PermissionWireStatus.undetermined,
  };

  @override
  Future<Map<String, String>> requestPermissions(List<String> scopes) async => {
    for (final scope in scopes) scope: PermissionWireStatus.undetermined,
  };

  @override
  Future<bool> openSettings() async => false;
}
