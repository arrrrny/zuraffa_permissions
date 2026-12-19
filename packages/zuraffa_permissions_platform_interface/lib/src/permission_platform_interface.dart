import 'package:zuraffa_core/zuraffa_core.dart';

/// The string statuses exchanged over the platform channel (stable wire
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
/// The channel protocol (method → arguments → result), implemented by each
/// platform package's MethodChannel client:
/// - `checkPermissions` → `[List<String> scopes]` →
///   `Map<Object?, Object?>` scope → wire status string.
/// - `requestPermissions` → `[List<String> scopes]` →
///   `Map<Object?, Object?>` scope → wire status string.
/// - `openSettings` → none → `bool`.
///
/// The contract itself stays pure Dart (`zuraffa_core` only): the Flutter
/// MethodChannel half lives in the platform implementation packages, so an
/// app that never loads one still resolves this interface.
abstract class ZuraffaPermissionsPlatform implements ZfaPlatformPort {
  /// Constructs a platform interface.
  ZuraffaPermissionsPlatform() : _token = _familyToken;

  /// The family token every subclass inherits: assigning [instance] verifies
  /// the candidate was constructed through this base class, so a lookalike
  /// object cannot replace the contract.
  static final Object _familyToken = Object();

  final Object _token;

  static ZuraffaPermissionsPlatform _instance =
      DefaultZuraffaPermissionsPlatform();

  /// The default instance (overridden by platform packages at
  /// registration time via [instance = ...]).
  static ZuraffaPermissionsPlatform get instance => _instance;

  /// Platform packages set this to their native implementation.
  static set instance(ZuraffaPermissionsPlatform value) {
    verifyToken(value);
    _instance = value;
  }

  /// Verifies [value] extends this interface through its token-holding base
  /// constructor; throws an [AssertionError] otherwise.
  static void verifyToken(Object? value) {
    if (value is! ZuraffaPermissionsPlatform ||
        !identical(value._token, _familyToken)) {
      throw AssertionError(
        '$value is not a ZuraffaPermissionsPlatform constructed through '
        'its base class.',
      );
    }
  }

  /// Returns the current status for every scope (wire status strings,
  /// absent scopes map to `undetermined`).
  Future<Map<String, String>> checkPermissions(List<String> scopes);

  /// Requests every scope and returns the resulting statuses. Native
  /// implementations must resolve every requested scope exactly once
  /// (granted/denied/permanentlyDenied per the OS verdict).
  Future<Map<String, String>> requestPermissions(List<String> scopes);

  /// Opens the OS settings page; returns whether it could be launched.
  Future<bool> openSettings();

  /// Releases every native resource this implementation holds (channel
  /// handlers, subscriptions, native handles). Idempotent, never throws.
  @override
  Future<void> dispose() async {}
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
