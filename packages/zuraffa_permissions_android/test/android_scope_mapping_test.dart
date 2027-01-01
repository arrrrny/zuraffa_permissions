import 'dart:io';
import 'dart:math' show min;

import 'package:flutter_test/flutter_test.dart';

/// Android adapter contract for the last two built-in scope holes (issue #68):
///
/// - `photos` maps to READ_MEDIA_IMAGES on API 33+ (TIRAMISU) and to
///   READ_EXTERNAL_STORAGE below it — the pre-33 fallback is required because
///   READ_MEDIA_IMAGES does not exist before API 33.
/// - `tracking` resolves granted by construction: Android exposes no runtime
///   cross-app-tracking permission on any API level (like notifications pre-13
///   and storage on scoped builds), so neither check nor request may report
///   undetermined for it.
///
/// The shared pool host has no Android test harness, so the native mapping is
/// pinned at source level — the same read-the-source reach the macOS parity
/// suite (macos_notification_parity_test.dart) uses.
void main() {
  const pluginPath =
      'android/src/main/kotlin/com/zuraffa/permissions/ZuraffaPermissionsPlugin.kt';
  const manifestPath = 'android/src/main/AndroidManifest.xml';

  /// The source of one `private fun <name>` body, sliced from its declaration
  /// to the next declaration (close enough for contract assertions; the file
  /// is single-class, uniformly indented). Line comments are stripped so
  /// assertions match code, not prose.
  String bodyOf(String source, String name) {
    final marker = 'private fun $name';
    final start = source.indexOf(marker);
    expect(start, isNonNegative, reason: '$marker must exist in the plugin');
    final next = source.indexOf('private fun ', start + marker.length);
    final body = source.substring(start, next == -1 ? source.length : next);
    return body.replaceAll(RegExp(r'//[^\n]*'), '');
  }

  /// One `when` arm for [scope] in a function body, sliced from its key to the
  /// next scope key or the `else` arm. Comments are already stripped by the
  /// caller.
  String armOf(String body, String scope) {
    final marker = '"$scope" ->';
    final start = body.indexOf(marker);
    expect(
      start,
      isNonNegative,
      reason: '$marker must exist in androidPermissionsFor',
    );
    final nextKey = body.indexOf(
      RegExp(r'"[A-Za-z]+" ->'),
      start + marker.length,
    );
    final elseIdx = body.indexOf('else ->', start + marker.length);
    final ends = <int>[body.length];
    if (nextKey != -1) ends.add(nextKey);
    if (elseIdx != -1) ends.add(elseIdx);
    return body.substring(start, ends.reduce(min));
  }

  /// The `scope == "<scope>"` arm of a check/request empty-permission chain,
  /// sliced from the condition to the next `else` (comments already stripped).
  String permissionArmOf(String body, String scope) {
    final marker = 'scope == "$scope"';
    final start = body.indexOf(marker);
    expect(start, isNonNegative, reason: '$marker must exist');
    final elseIdx = body.indexOf('else', start + marker.length);
    expect(elseIdx, isNonNegative, reason: 'an else arm must follow');
    return body.substring(start, elseIdx);
  }

  group('photos scope (READ_MEDIA_IMAGES / READ_EXTERNAL_STORAGE)', () {
    test('plugin and manifest sources exist', () {
      expect(
        File(pluginPath).existsSync(),
        isTrue,
        reason: 'expected $pluginPath to exist',
      );
      expect(
        File(manifestPath).existsSync(),
        isTrue,
        reason: 'expected $manifestPath to exist',
      );
    });

    test('androidPermissionsFor maps photos behind the TIRAMISU guard', () {
      final source = File(pluginPath).readAsStringSync();
      final body = bodyOf(source, 'androidPermissionsFor');
      final arm = armOf(body, 'photos');
      expect(
        arm,
        contains('Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU'),
        reason: 'photos must pick the permission by SDK level',
      );
      expect(
        arm,
        contains('Manifest.permission.READ_MEDIA_IMAGES'),
        reason: 'on API 33+ photos reads via READ_MEDIA_IMAGES',
      );
      expect(
        arm,
        contains('Manifest.permission.READ_EXTERNAL_STORAGE'),
        reason: 'below API 33 photos falls back to READ_EXTERNAL_STORAGE',
      );
      expect(
        arm,
        isNot(contains('READ_MEDIA_VIDEO')),
        reason:
            'the photos scope maps image access only — no video '
            'permission, and nothing outside the issue\'s ask',
      );
    });
  });

  group('tracking resolves granted (no runtime permission exists)', () {
    test('checkAll resolves tracking granted without an SDK gate', () {
      final source = File(pluginPath).readAsStringSync();
      final body = bodyOf(source, 'checkAll');
      final arm = permissionArmOf(body, 'tracking');
      expect(
        arm,
        contains('GRANTED'),
        reason: 'check("tracking") must report granted',
      );
      expect(
        arm,
        isNot(contains('UNDETERMINED')),
        reason: 'check("tracking") must never report undetermined',
      );
      expect(
        arm,
        isNot(contains('Build.VERSION.SDK_INT')),
        reason:
            'tracking has no runtime permission on any API level — '
            'it must not be gated on SDK_INT',
      );
    });

    test('requestAll resolves tracking granted without an SDK gate', () {
      final source = File(pluginPath).readAsStringSync();
      final body = bodyOf(source, 'requestAll');
      final arm = permissionArmOf(body, 'tracking');
      expect(
        arm,
        contains('GRANTED'),
        reason: 'request("tracking") must return granted immediately',
      );
      expect(
        arm,
        isNot(contains('UNDETERMINED')),
        reason: 'request("tracking") must never return undetermined',
      );
      expect(
        arm,
        isNot(contains('Build.VERSION.SDK_INT')),
        reason: 'the tracking arm must not wait on an SDK branch',
      );
    });
  });

  group('AndroidManifest declares the media permission', () {
    test(
      'manifest declares READ_MEDIA_IMAGES and keeps the pre-33 fallback',
      () {
        final manifest = File(manifestPath).readAsStringSync();
        expect(
          manifest,
          contains('android.permission.READ_MEDIA_IMAGES'),
          reason:
              'the plugin must declare READ_MEDIA_IMAGES so the mapping '
              'resolves when only the plugin is present',
        );
        expect(
          manifest,
          contains('android.permission.READ_EXTERNAL_STORAGE'),
          reason: 'the existing pre-33 entry must be kept',
        );
        expect(
          manifest,
          isNot(contains('android.permission.READ_MEDIA_VIDEOS')),
          reason: 'no permission outside the issue\'s scope may be added',
        );
      },
    );
  });
}
