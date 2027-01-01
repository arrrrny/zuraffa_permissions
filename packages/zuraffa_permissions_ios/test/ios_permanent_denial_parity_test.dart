import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// iOS adapter parity contract (issue #70 — the documented
/// `permanentlyDenied` escalation on a repeated request denial). The shared
/// pool host has no iOS simulator, so the native rule is pinned at source
/// level — the same read-the-source reach the SPM contract suite
/// (`swift_package_manager_test.dart`) and the macOS parity test use.
///
/// Pinned here (issue #70 ground truth):
/// - `requestScope` captures `isRepeat = requestedScopes.contains(scope)`
///   BEFORE inserting the scope, funnels every helper result through one
///   `resolve` that escalates a repeated `denied` to `permanentlyDenied`, and
///   leaves `biometrics` and the default arm resolving directly (never
///   escalated — they are not prompt results);
/// - `escalate(status:isRepeat:)` returns `permanentlyDenied` only when the
///   status is `denied` AND the scope was already requested; the old no-op
///   body (`return status`) is gone;
/// - the helpers pass plain statuses, so escalation happens exactly once at
///   the `requestScope` boundary (no double escalation).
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

  group('escalate (permanent-denial heuristic)', () {
    test('takes the repeat flag and escalates a repeated denied', () {
      final source = File(pluginPath).readAsStringSync();
      final body = bodyOf(source, 'escalate');
      expect(
        body,
        contains(
          'private func escalate(status: String, isRepeat: Bool) -> String',
        ),
        reason: 'escalate must take whether the scope was already requested',
      );
      expect(
        body,
        contains('guard status == denied, isRepeat'),
        reason: 'only a denied result on a repeat escalates',
      );
      expect(
        body,
        contains('permanentlyDenied'),
        reason:
            'a repeated denied escalates to the permanentlyDenied wire status',
      );
    });

    test('the old no-op body is gone', () {
      final source = File(pluginPath).readAsStringSync();
      final body = bodyOf(source, 'escalate');
      expect(
        body,
        isNot(contains('private func escalate(status: String) -> String')),
        reason: 'the old single-argument escalate signature must be gone',
      );
      expect(
        body,
        isNot(RegExp(r'\n\s*return status\n').hasMatch(body)),
        reason: 'the old standalone `return status` stub body must be gone',
      );
    });
  });

  group('requestScope (escalation boundary)', () {
    test('computes isRepeat before inserting and resolves through escalate', () {
      final source = File(pluginPath).readAsStringSync();
      final body = bodyOf(source, 'requestScope');
      expect(
        body,
        contains('let isRepeat = requestedScopes.contains(scope)'),
        reason:
            'requestScope must capture whether the scope was already requested',
      );
      expect(
        body,
        contains('requestedScopes.insert(scope)'),
        reason: 'requestScope must still record the scope',
      );
      expect(
        body,
        contains('escalate(status: status, isRepeat: isRepeat)'),
        reason:
            'the single resolve must escalate every helper result with the repeat flag',
      );
      expect(
        body,
        contains('completion(undetermined)'),
        reason: 'the default arm must still resolve undetermined',
      );
    });

    test('biometrics is not escalated (not a prompt result)', () {
      final source = File(pluginPath).readAsStringSync();
      final body = bodyOf(source, 'requestScope');
      final resolveIdx = body.indexOf('let resolve:');
      expect(
        resolveIdx,
        isNonNegative,
        reason: 'requestScope must define one resolve',
      );
      final defaultIdx = body.indexOf('default:');
      expect(
        defaultIdx,
        isNonNegative,
        reason: 'requestScope must keep a default arm',
      );
      expect(
        resolveIdx,
        lessThan(defaultIdx),
        reason: 'resolve is defined once before the switch',
      );
      final biometricsArm = body.indexOf('case "biometrics"');
      expect(
        biometricsArm,
        isNonNegative,
        reason: 'requestScope must keep a biometrics arm',
      );
      final armTail = body.substring(biometricsArm);
      expect(
        armTail,
        contains('completion(biometricsStatus())'),
        reason:
            'biometrics resolves directly, never through the escalating resolve',
      );
    });

    test(
      'helpers pass plain statuses; escalation happens once at the boundary',
      () {
        final source = File(pluginPath).readAsStringSync();
        for (final helper in [
          'requestAV',
          'requestPhotos',
          'requestNotifications',
          'requestLocation',
          'requestContacts',
          'requestCalendar',
        ]) {
          final body = bodyOf(source, helper);
          expect(
            body,
            isNot(contains('escalate(')),
            reason:
                '$helper must not escalate internally — escalation happens '
                'once at the requestScope boundary',
          );
        }
      },
    );
  });
}
