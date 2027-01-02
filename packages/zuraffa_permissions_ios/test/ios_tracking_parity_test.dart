import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// iOS adapter parity contract (issue #71 — feat(ios): implement the
/// tracking scope via AppTrackingTransparency). The shared pool host has no
/// iOS harness, so the native rule is pinned at source level — the same
/// read-the-source reach the SPM contract suite (swift_package_manager_test.dart)
/// and the notification parity tests (ios_notification_parity_test.dart) use.
///
/// Pinned here, verbatim from issue #71's implementation plan:
/// - `checkScope` routes 'tracking' through `trackingStatus()` before the
///   default arm (today it falls into `default:` and reports undetermined);
/// - `requestScope` routes 'tracking' through `requestTracking(completion:)`;
/// - `trackingStatus` maps all four ATT statuses onto the six-status wire
///   vocabulary — .authorized → granted, .denied → denied,
///   .restricted → restricted (not denied), .notDetermined → undetermined —
///   with `@unknown default → undetermined`;
/// - `requestTracking` short-circuits when the status is already determined,
///   otherwise calls ATTrackingManager.requestTrackingAuthorization and
///   dispatches the completion back to the main thread.
void main() {
  const pluginPath =
      'ios/zuraffa_permissions_ios/Sources/'
      'zuraffa_permissions_ios/SwiftZuraffaPermissionsPlugin.swift';

  /// The source of one `private func <name>` body, sliced from its
  /// declaration to the next declaration (close enough for contract
  /// assertions; the file is single-class, uniformly indented). Line
  /// comments are stripped so assertions match code, not prose.
  String bodyOf(String source, String name) {
    final marker = 'private func $name';
    final start = source.indexOf(marker);
    expect(start, isNonNegative, reason: '$marker must exist in the plugin');
    final next = source.indexOf('private func ', start + marker.length);
    final body = source.substring(start, next == -1 ? source.length : next);
    return body.replaceAll(RegExp(r'//[^\n]*'), '');
  }

  /// The exact text of one `private func <name>` body, brace-matched from
  /// its opening brace. Used for the two adjacent ATT helpers, where the
  /// template's next-declaration slice would leak the sibling into the
  /// asserted body.
  String funcBody(String source, String name) {
    final marker = 'private func $name';
    final start = source.indexOf(marker);
    expect(start, isNonNegative, reason: '$marker must exist in the plugin');
    final open = source.indexOf('{', start);
    expect(open, isNonNegative, reason: '$name must have a body');
    var depth = 0;
    for (var i = open; i < source.length; i++) {
      final ch = source[i];
      if (ch == '{') {
        depth++;
      } else if (ch == '}') {
        depth--;
        if (depth == 0) {
          return source
              .substring(start, i + 1)
              .replaceAll(RegExp(r'//[^\n]*'), '');
        }
      }
    }
    fail('$name body is unbalanced');
  }

  /// The text of one `case <arm>:` arm, up to the next `case` or
  /// `@unknown default` arm — so the assertion cannot leak into a
  /// sibling arm.
  String armTail(String body, String arm) {
    final armIndex = body.indexOf(arm);
    expect(armIndex, isNonNegative, reason: '$arm arm must exist');
    final nextCase = body.indexOf('case ', armIndex + arm.length);
    final nextUnknown = body.indexOf('@unknown default', armIndex + arm.length);
    final stops = [nextCase, nextUnknown].where((i) => i != -1);
    final stop = stops.isEmpty
        ? body.length
        : stops.reduce((a, b) => a < b ? a : b);
    return body.substring(armIndex, stop);
  }

  test('plugin source exists in the SPM layout', () {
    expect(
      File(pluginPath).existsSync(),
      isTrue,
      reason: 'expected $pluginPath to exist',
    );
  });

  group('tracking scope (AppTrackingTransparency)', () {
    test(
      'checkScope routes tracking through trackingStatus() before default',
      () {
        final source = File(pluginPath).readAsStringSync();
        final body = bodyOf(source, 'checkScope');
        final trackingArm = armTail(body, 'case "tracking":');
        expect(
          trackingArm,
          contains('trackingStatus()'),
          reason:
              'issue #71: the tracking check must read the ATT authorization '
              'status rather than fall into the default undetermined arm',
        );
        expect(
          body,
          contains('default:'),
          reason: 'checkScope keeps a default arm for unknown scopes',
        );
      },
    );

    test('requestScope routes tracking through requestTracking()', () {
      final source = File(pluginPath).readAsStringSync();
      final body = bodyOf(source, 'requestScope');
      final trackingArm = armTail(body, 'case "tracking":');
      expect(
        trackingArm,
        contains('requestTracking(completion:'),
        reason:
            'issue #71: the tracking request must go through the ATT '
            'helper, not the default undetermined arm',
      );
      expect(
        body,
        contains('default:'),
        reason: 'requestScope keeps a default arm for unknown scopes',
      );
    });

    test('trackingStatus maps every ATT status onto the wire vocabulary', () {
      final source = File(pluginPath).readAsStringSync();
      final body = funcBody(source, 'trackingStatus');
      expect(
        body,
        contains('ATTrackingManager.trackingAuthorizationStatus'),
        reason: 'trackingStatus must read the live ATT authorization status',
      );
      expect(
        armTail(body, 'case .authorized:'),
        contains('granted'),
        reason: '.authorized maps to granted',
      );
      expect(
        armTail(body, 'case .denied:'),
        contains('denied'),
        reason: '.denied maps to denied',
      );
      expect(
        armTail(body, 'case .restricted:'),
        contains('restricted'),
        reason: '.restricted maps to restricted, not denied (issue #71)',
      );
      expect(
        armTail(body, 'case .notDetermined:'),
        contains('undetermined'),
        reason: '.notDetermined maps to undetermined',
      );
      expect(
        armTail(body, '@unknown default:'),
        contains('undetermined'),
        reason: 'an unknown future ATT status must not crash or guess',
      );
      expect(
        armTail(body, 'case .restricted:'),
        isNot(contains('denied')),
        reason:
            'the six-status vocabulary stays faithful — restricted is its '
            'own status, not a disguised denied',
      );
    });

    test('requestTracking calls ATT and dispatches the result on main', () {
      final source = File(pluginPath).readAsStringSync();
      final body = funcBody(source, 'requestTracking');
      expect(
        body,
        contains('ATTrackingManager.requestTrackingAuthorization'),
        reason: 'requestTracking must ask the system for authorization',
      );
      expect(
        body,
        contains('if status != undetermined'),
        reason: 'requestTracking must not re-prompt an already-decided scope',
      );
      expect(
        body,
        contains('DispatchQueue.main.async'),
        reason:
            'the completion must be dispatched back to the main thread — '
            'ATT must never be called from a background thread',
      );
    });
  });
}
