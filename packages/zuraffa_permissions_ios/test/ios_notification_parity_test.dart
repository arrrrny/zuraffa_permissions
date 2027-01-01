import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// iOS adapter parity contract (issue #69 — fix(ios): map notification
/// denied status to denied in check). The shared pool host has no iOS
/// harness, so the native rule is pinned at source level — the same
/// read-the-source reach the SPM contract suite (swift_package_manager_test.dart)
/// and the macOS parity test (macos_notification_parity_test.dart) use.
///
/// Pinned here, verbatim from the macOS parity contract (spec 014 FR-1):
/// - `.denied → denied (never undetermined)` — a decided denial checks as
///   denied so callers route to settings instead of re-requesting;
/// - `.notDetermined → undetermined` — a scope never decided;
/// - `.authorized/.provisional/.ephemeral → granted` — the app folds
///   provisional at its own boundary.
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

  /// The text of one `case <arm>:` arm, up to the next `case` or
  /// `@unknown default` arm — so the assertion cannot leak into a
  /// sibling arm.
  String armTail(String body, String arm) {
    final armIndex = body.indexOf(arm);
    expect(
      armIndex,
      isNonNegative,
      reason: '$arm arm must exist in notificationStatus',
    );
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

  group('notification scope (UNUserNotificationCenter)', () {
    test('check reports the current authorization status', () {
      final source = File(pluginPath).readAsStringSync();
      expect(
        source,
        contains('UNUserNotificationCenter.current().getNotificationSettings'),
        reason: 'notification check goes through UNUserNotificationCenter',
      );
      final body = bodyOf(source, 'notificationStatus');
      expect(
        body,
        contains('case .authorized, .provisional, .ephemeral:'),
        reason:
            'authorized, provisional and ephemeral are all grants — '
            'provisional surfaces as granted (the app folds it at its '
            'own boundary)',
      );
      expect(
        body,
        contains('case .denied:'),
        reason: 'an explicit user denial must check as denied (issue #69)',
      );
      expect(
        body,
        contains('case .notDetermined:'),
        reason: 'a scope never decided must check as undetermined',
      );
    });

    test('check reports a denied scope as denied, never undetermined', () {
      final source = File(pluginPath).readAsStringSync();
      final body = bodyOf(source, 'notificationStatus');
      final deniedArm = armTail(body, 'case .denied:');
      expect(
        deniedArm,
        contains('denied'),
        reason: 'the .denied arm resolves to the denied wire status',
      );
      expect(
        deniedArm,
        isNot(contains('undetermined')),
        reason:
            'denied must never collapse into undetermined — the app '
            'routes a denied scope to settings, an undetermined one '
            'back into request',
      );
    });

    test('check reports an undecided scope as undetermined', () {
      final source = File(pluginPath).readAsStringSync();
      final body = bodyOf(source, 'notificationStatus');
      final notDeterminedArm = armTail(body, 'case .notDetermined:');
      expect(
        notDeterminedArm,
        contains('undetermined'),
        reason: '.notDetermined maps to undetermined, not granted',
      );
    });

    test('check reports granted scopes as granted', () {
      final source = File(pluginPath).readAsStringSync();
      final body = bodyOf(source, 'notificationStatus');
      final grantedArm = armTail(
        body,
        'case .authorized, .provisional, .ephemeral:',
      );
      expect(
        grantedArm,
        contains('granted'),
        reason: 'the grant arm resolves to the granted wire status',
      );
      expect(
        grantedArm,
        isNot(contains('undetermined')),
        reason: 'a grant must never fall through to undetermined',
      );
    });

    test('the stale isAuthorized collapse is gone', () {
      final source = File(pluginPath).readAsStringSync();
      expect(
        source,
        isNot(contains('isAuthorized ? granted : undetermined')),
        reason:
            'issue #69: .denied must not collapse into undetermined '
            'via the boolean shortcut',
      );
    });
  });
}
