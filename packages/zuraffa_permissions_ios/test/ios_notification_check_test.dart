import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// iOS adapter structural contract (issue #79 — the notifications check
/// must not block the platform thread).
///
/// The shared pool host has no Apple toolchain, so the native threading
/// rule is pinned at source level — the same read-the-source reach the
/// SPM contract suite (swift_package_manager_test.dart) and the macOS
/// parity suite (macos_notification_parity_test.dart) use.
///
/// Pinned here, from the issue's ground truth: `notificationStatus`
/// reads the notification settings asynchronously through
/// `UNUserNotificationCenter.current().getNotificationSettings` and
/// completes with the mapped status, with NO `DispatchSemaphore` wait —
/// a semaphore wait stalls the platform thread up to 2s (freezing all
/// channel traffic) and reports `undetermined` for a granted scope when
/// the callback lands late.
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

  test('plugin source exists in the SPM layout', () {
    expect(
      File(pluginPath).existsSync(),
      isTrue,
      reason: 'expected $pluginPath to exist',
    );
  });

  test('notificationStatus does not block the platform thread', () {
    final source = File(pluginPath).readAsStringSync();
    final body = bodyOf(source, 'notificationStatus');
    expect(
      body,
      contains('getNotificationSettings'),
      reason: 'the check still reads the notification settings',
    );
    expect(
      body,
      isNot(contains('DispatchSemaphore')),
      reason:
          'the check must not wait on a DispatchSemaphore — a synchronous '
          'wait stalls the platform thread up to 2s and reports '
          'undetermined for a granted scope when the callback lands late',
    );
  });
}
