import '../../../domain/entities/permission_scope/permission_scope.dart';

/// Built-in permission scopes (FR-003): the eleven every app touches,
/// instantiable with zero configuration.
abstract final class BuiltInPermissionScopes {
  /// Camera capture (photo/video).
  static final PermissionScope camera = PermissionScope.fromTrusted(
    id: 'camera',
    name: 'camera',
    description: 'Take photos and record video.',
    platformGroup: 'media',
  );

  /// Photo library read/write (gallery picker).
  static final PermissionScope photos = PermissionScope.fromTrusted(
    id: 'photos',
    name: 'photos',
    description: 'Pick and save photos from your library.',
    platformGroup: 'media',
  );

  /// Push/local notifications.
  static final PermissionScope notifications = PermissionScope.fromTrusted(
    id: 'notifications',
    name: 'notifications',
    description: 'Send you notifications.',
    platformGroup: 'engagement',
  );

  /// Location while the app is in use.
  static final PermissionScope locationWhenInUse = PermissionScope.fromTrusted(
    id: 'locationWhenInUse',
    name: 'locationWhenInUse',
    description: 'Access your location while using the app.',
    platformGroup: 'location',
  );

  /// Location always (background).
  static final PermissionScope locationAlways = PermissionScope.fromTrusted(
    id: 'locationAlways',
    name: 'locationAlways',
    description: 'Access your location in the background.',
    platformGroup: 'location',
  );

  /// Microphone capture (audio).
  static final PermissionScope microphone = PermissionScope.fromTrusted(
    id: 'microphone',
    name: 'microphone',
    description: 'Record audio with your microphone.',
    platformGroup: 'media',
  );

  /// File storage read/write.
  static final PermissionScope storage = PermissionScope.fromTrusted(
    id: 'storage',
    name: 'storage',
    description: 'Read and write files on your device.',
    platformGroup: 'files',
  );

  /// Biometric authentication (Face ID / fingerprint).
  static final PermissionScope biometrics = PermissionScope.fromTrusted(
    id: 'biometrics',
    name: 'biometrics',
    description: 'Authenticate with biometrics.',
    platformGroup: 'identity',
  );

  /// Contacts read access.
  static final PermissionScope contacts = PermissionScope.fromTrusted(
    id: 'contacts',
    name: 'contacts',
    description: 'Read your contacts.',
    platformGroup: 'identity',
  );

  /// Calendar read/write.
  static final PermissionScope calendar = PermissionScope.fromTrusted(
    id: 'calendar',
    name: 'calendar',
    description: 'Read and write calendar events.',
    platformGroup: 'productivity',
  );

  /// App Tracking Transparency (cross-app user tracking).
  static final PermissionScope tracking = PermissionScope.fromTrusted(
    id: 'tracking',
    name: 'tracking',
    description: 'Track user activity across apps and websites.',
    platformGroup: 'privacy',
  );

  /// All built-ins in registration order.
  static final List<PermissionScope> all = [
    camera,
    photos,
    notifications,
    locationWhenInUse,
    locationAlways,
    microphone,
    storage,
    biometrics,
    contacts,
    calendar,
    tracking,
  ];
}
