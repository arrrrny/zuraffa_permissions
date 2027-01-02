import AppTrackingTransparency
import AVFoundation
import Contacts
import EventKit
import Flutter
import LocalAuthentication
import Photos
import UIKit

/// The iOS implementation of zuraffa_permissions.
///
/// Each scope maps onto the framework that owns its permission. The
/// wire statuses mirror the Dart PermissionWireStatus vocabulary:
/// granted / denied / permanentlyDenied / undetermined / restricted /
/// limited. iOS has no "permanently denied" API — the standard
/// heuristic (denied + "don't allow" previously chosen, which is
/// indistinguishable from plain denied on-device) reports `denied`, and
/// the Dart layer decides when to offer `openSettings`; a second denial
/// of the same scope after a request is reported as
/// `permanentlyDenied` via the request-count heuristic below, which
/// matches the UX every Flutter permissions package ships.
public class ZuraffaPermissionsPlugin: NSObject, FlutterPlugin {
  private static let channelName = "zuraffa_permissions"

  // Wire statuses.
  private let granted = "granted"
  private let denied = "denied"
  private let permanentlyDenied = "permanentlyDenied"
  private let undetermined = "undetermined"
  private let restricted = "restricted"
  private let limited = "limited"

  /// Scopes this process has requested at least once (the
  /// permanently-denied heuristic).
  private var requestedScopes: Set<String> = []

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: channelName,
      binaryMessenger: registrar.messenger()
    )
    let instance = ZuraffaPermissionsPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let scopes = (call.arguments as? [String]) ?? []

    switch call.method {
    case "checkPermissions":
      checkAll(scopes: scopes, completion: result)
    case "requestPermissions":
      requestAll(scopes: scopes, completion: result)
    case "openSettings":
      result(openSettings())
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: - check

  private func checkAll(scopes: [String], completion: @escaping FlutterResult) {
    var statuses: [String: String] = [:]
    let group = DispatchGroup()
    let lock = NSLock()

    for scope in scopes {
      group.enter()
      checkScope(scope: scope) { status in
        lock.lock()
        statuses[scope] = status
        lock.unlock()
        group.leave()
      }
    }

    group.notify(queue: .main) {
      completion(statuses)
    }
  }

  /// Checks one scope's current status without prompting.
  private func checkScope(scope: String, completion: @escaping (String) -> Void) {
    switch scope {
    case "camera":
      completion(avStatus(for: AVMediaType.video))
    case "microphone":
      completion(avStatus(for: AVMediaType.audio))
    case "photos":
      completion(photoStatus())
    case "notifications":
      notificationStatus(completion: completion)
    case "locationWhenInUse", "locationAlways":
      completion(locationStatus(always: scope == "locationAlways"))
    case "contacts":
      completion(contactsStatus())
    case "calendar":
      completion(calendarStatus())
    case "biometrics":
      completion(biometricsStatus())
    case "tracking":
      completion(trackingStatus())
    default:
      completion(undetermined)
    }
  }

  // MARK: - request

  private func requestAll(scopes: [String], completion: @escaping FlutterResult) {
    var statuses: [String: String] = [:]
    let group = DispatchGroup()
    let lock = NSLock()

    for scope in scopes {
      group.enter()
      requestScope(scope: scope) { status in
        lock.lock()
        statuses[scope] = status
        lock.unlock()
        group.leave()
      }
    }

    group.notify(queue: .main) {
      completion(statuses)
    }
  }

  /// Requests one scope, resolving with the post-prompt status.
  private func requestScope(scope: String, completion: @escaping (String) -> Void) {
    // Capture the repeat BEFORE inserting: a scope requested once and denied
    // again reports permanentlyDenied on the second request.
    let isRepeat = requestedScopes.contains(scope)
    requestedScopes.insert(scope)

    // One escalation boundary: every helper result passes through `resolve`,
    // which maps a repeated denial to permanentlyDenied. biometrics and the
    // default arm are not prompt results and resolve directly.
    let resolve: (String) -> Void = { status in
      completion(self.escalate(status: status, isRepeat: isRepeat))
    }

    switch scope {
    case "camera":
      requestAV(.video, completion: resolve)
    case "microphone":
      requestAV(.audio, completion: resolve)
    case "photos":
      requestPhotos(completion: resolve)
    case "notifications":
      requestNotifications(completion: resolve)
    case "locationWhenInUse", "locationAlways":
      requestLocation(always: scope == "locationAlways", completion: resolve)
    case "contacts":
      requestContacts(completion: resolve)
    case "calendar":
      requestCalendar(completion: resolve)
    case "biometrics":
      // Biometrics (LocalAuthentication) needs no permission prompt —
      // it is always usable once enrolled; the check reports capability.
      completion(biometricsStatus())
    case "tracking":
      requestTracking(completion: completion)
    default:
      completion(undetermined)
    }
  }

  // MARK: - AVFoundation (camera / microphone)

  private func avStatus(for mediaType: AVMediaType) -> String {
    switch AVCaptureDevice.authorizationStatus(for: mediaType) {
    case .authorized: return granted
    case .notDetermined: return undetermined
    case .denied: return denied
    case .restricted: return restricted
    @unknown default: return undetermined
    }
  }

  private func requestAV(
    _ mediaType: AVMediaType,
    completion: @escaping (String) -> Void
  ) {
    let status = avStatus(for: mediaType)
    if status != undetermined {
      completion(status)
      return
    }
    AVCaptureDevice.requestAccess(for: mediaType) { grantedAccess in
      completion(grantedAccess ? self.granted : self.denied)
    }
  }

  // MARK: - Photos

  private func photoStatus() -> String {
    switch PHPhotoLibrary.authorizationStatus() {
    case .authorized: return granted
    case .limited: return limited
    case .notDetermined: return undetermined
    case .denied: return denied
    case .restricted: return restricted
    @unknown default: return undetermined
    }
  }

  private func requestPhotos(completion: @escaping (String) -> Void) {
    let status = photoStatus()
    if status != undetermined {
      completion(status)
      return
    }
    PHPhotoLibrary.requestAuthorization { newStatus in
      let mapped: String
      switch newStatus {
      case .authorized: mapped = self.granted
      case .limited: mapped = self.limited
      case .denied: mapped = self.denied
      case .restricted: mapped = self.restricted
      case .notDetermined: mapped = self.undetermined
      @unknown default: mapped = self.undetermined
      }
      completion(mapped)
    }
  }

  // MARK: - Notifications

  private func notificationStatus(completion: @escaping (String) -> Void) {
    // Async conversion (issue #79): the blocking wait stalled the platform
    // thread up to 2s and reported undetermined for a granted scope when
    // the callback landed late. A background deadline work item replaces
    // the wait; the settled flag guarantees the completion fires exactly
    // once whichever side lands first.
    let lock = NSLock()
    var settled = false
    let finish: (String) -> Void = { status in
      lock.lock()
      if settled {
        lock.unlock()
        return
      }
      settled = true
      lock.unlock()
      completion(status)
    }
    let deadline = DispatchWorkItem { [weak self] in
      guard let self = self else { return }
      finish(self.undetermined)
    }
    DispatchQueue.global().asyncAfter(deadline: .now() + 2, execute: deadline)
    UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
      guard let self = self else { return }
      deadline.cancel()
      let mapped: String
      switch settings.authorizationStatus {
      case .authorized, .provisional, .ephemeral: mapped = self.granted
      case .denied: mapped = self.denied
      case .notDetermined: mapped = self.undetermined
      @unknown default: mapped = self.undetermined
      }
      finish(mapped)
    }
  }

  private func requestNotifications(completion: @escaping (String) -> Void) {
    UNUserNotificationCenter.current().requestAuthorization(options: [
      .alert, .badge, .sound,
    ]) { grantedAccess, _ in
      completion(grantedAccess ? self.granted : self.denied)
    }
  }

  // MARK: - Location

  private func locationStatus(always: Bool) -> String {
    if always {
      switch CLLocationManager.authorizationStatus() {
      case .authorizedAlways: return granted
      case .authorizedWhenInUse: return limited
      case .notDetermined: return undetermined
      case .denied: return denied
      case .restricted: return restricted
      @unknown default: return undetermined
      }
    }
    switch CLLocationManager.authorizationStatus() {
    case .authorizedAlways, .authorizedWhenInUse: return granted
    case .notDetermined: return undetermined
    case .denied: return denied
    case .restricted: return restricted
    @unknown default: return undetermined
    }
  }

  private func requestLocation(
    always: Bool,
    completion: @escaping (String) -> Void
  ) {
    // CLLocationManager's requestWhenInUseAuthorization does not offer a
    // completion; the standard workaround polls the status for the state
    // change. The window is ~30s (200 × 0.15s) so a real user has time to
    // read and respond to the system dialog — a 9s window is too short and
    // would wrongly report undetermined for a slow tapper.
    let manager = CLLocationManager()
    let status = locationStatus(always: always)
    if status != undetermined {
      completion(status)
      return
    }

    var attempts = 0
    func poll() {
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
        attempts += 1
        let current = self.locationStatus(always: always)
        if current != self.undetermined || attempts >= 200 {
          completion(current)
        } else {
          poll()
        }
      }
    }

    DispatchQueue.main.async {
      if always {
        manager.requestAlwaysAuthorization()
      } else {
        manager.requestWhenInUseAuthorization()
      }
      poll()
    }
  }

  // MARK: - Contacts

  private func contactsStatus() -> String {
    switch CNContactStore.authorizationStatus(for: .contacts) {
    case .authorized: return granted
    case .notDetermined: return undetermined
    case .denied: return denied
    case .restricted: return restricted
    @unknown default: return undetermined
    }
  }

  private func requestContacts(completion: @escaping (String) -> Void) {
    let status = contactsStatus()
    if status != undetermined {
      completion(status)
      return
    }
    CNContactStore().requestAccess(for: .contacts) { grantedAccess, _ in
      completion(grantedAccess ? self.granted : self.denied)
    }
  }

  // MARK: - Calendar

  private func calendarStatus() -> String {
    let status = EKEventStore.authorizationStatus(for: .event)
    if #available(iOS 17.0, *) {
      switch status {
      case .authorized, .fullAccess: return granted
      case .writeOnly: return limited
      case .notDetermined: return undetermined
      case .denied: return denied
      case .restricted: return restricted
      @unknown default: return undetermined
      }
    } else {
      switch status {
      case .authorized: return granted
      case .notDetermined: return undetermined
      case .denied: return denied
      case .restricted: return restricted
      @unknown default: return undetermined
      }
    }
  }

  private func requestCalendar(completion: @escaping (String) -> Void) {
    let status = calendarStatus()
    if status != undetermined {
      completion(status)
      return
    }
    EKEventStore().requestAccess(to: .event) { grantedAccess, _ in
      completion(grantedAccess ? self.granted : self.denied)
    }
  }

  // MARK: - Biometrics

  private func biometricsStatus() -> String {
    let context = LAContext()
    var error: NSError?
    if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
      return granted
    }
    if let error = error {
      switch error.code {
      case LAError.biometryNotEnrolled.rawValue:
        return denied
      case LAError.biometryLockout.rawValue:
        return restricted
      case LAError.biometryNotAvailable.rawValue:
        return denied
      default:
        return denied
      }
    }
    return denied
  }

  // MARK: - AppTrackingTransparency (tracking)

  private func trackingStatus() -> String {
    switch ATTrackingManager.trackingAuthorizationStatus {
    case .authorized: return granted
    case .denied: return denied
    case .restricted: return restricted
    case .notDetermined: return undetermined
    @unknown default: return undetermined
    }
  }

  private func requestTracking(completion: @escaping (String) -> Void) {
    let status = trackingStatus()
    if status != undetermined {
      completion(status)
      return
    }
    ATTrackingManager.requestTrackingAuthorization { _ in
      DispatchQueue.main.async {
        completion(self.trackingStatus())
      }
    }
  }

  // MARK: - Settings

  private func openSettings() -> Bool {
    guard let url = URL(string: UIApplication.openSettingsURLString),
      UIApplication.shared.canOpenURL(url)
    else { return false }
    UIApplication.shared.open(url)
    return true
  }

  // MARK: - Permanent-denial heuristic

  /// Escalates a post-request denial to permanentlyDenied when the scope
  /// has now been denied after an explicit prompt and was already requested
  /// (iOS cannot tell us directly; this matches the UX users see: after they
  /// tap "Don't Allow" the OS will not re-prompt without a settings visit).
  /// Only a repeated denial escalates; a first request that is denied stays
  /// `denied`, and non-denied statuses (granted/limited/restricted/
  /// undetermined) pass through unchanged.
  private func escalate(status: String, isRepeat: Bool) -> String {
    guard status == denied, isRepeat else { return status }
    return permanentlyDenied
  }
}
