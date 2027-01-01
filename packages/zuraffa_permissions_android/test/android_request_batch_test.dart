import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Android request-batching contract (issue #66 — fix(android): resolve
/// every requested scope and serialize concurrent requestPermissions
/// calls). The shared pool host has no Kotlin test harness and no Android
/// SDK, so the native rules are pinned at source level — the same
/// read-the-source reach the macOS parity suite uses. Each member is sliced
/// from its declaration to the next class-level member and line comments
/// are stripped, so assertions match code, not prose.
void main() {
  const pluginPath =
      'android/src/main/kotlin/com/zuraffa/permissions/'
      'ZuraffaPermissionsPlugin.kt';

  /// The source of one Kotlin member, sliced from [marker] to the next
  /// class-level declaration at 4-space indent, with line comments removed.
  String bodyOf(String source, String marker) {
    final start = source.indexOf(marker);
    expect(start, isNonNegative, reason: '$marker must exist in the plugin');
    final tail = source.substring(start + marker.length);
    final next = RegExp(
      r'\n    (?:private |override |internal )?(?:fun|val|var|data class|companion object)',
    ).firstMatch(tail);
    final body = next == null ? tail : tail.substring(0, next.start);
    return body.replaceAll(RegExp(r'//[^\n]*'), '');
  }

  String pluginSource() =>
      File(pluginPath).readAsStringSync().replaceAll(RegExp(r'//[^\n]*'), '');

  test('plugin source exists in the android module', () {
    expect(
      File(pluginPath).existsSync(),
      isTrue,
      reason: 'expected $pluginPath to exist',
    );
  });

  test(
    'a PendingBatch holder carries the immediate scopes and a FIFO queue exists',
    () {
      final source = pluginSource();
      expect(
        source,
        contains('data class PendingBatch'),
        reason:
            'the batch must carry scopes/immediate/result as one holder '
            'so the active request is never dropped',
      );
      expect(
        source,
        contains('val immediate'),
        reason:
            'the batch must store the immediate map so it can be merged '
            'into the reply when the OS dialog answers',
      );
      expect(
        source,
        contains('pendingQueue'),
        reason:
            'a second request must queue behind the active batch instead '
            'of overwriting it and orphaning the first Result',
      );
    },
  );

  test('onRequestPermissionsResult merges immediate + computed statuses', () {
    final body = bodyOf(
      pluginSource(),
      'override fun onRequestPermissionsResult',
    );
    expect(
      body,
      contains('immediate +'),
      reason:
          'pre-resolved immediate scopes must be merged into the reply, '
          'never dropped from a mixed request',
    );
    expect(
      body,
      contains('UNDETERMINED'),
      reason:
          'a null context must still resolve every scope as undetermined '
          'on top of immediate, not only the OS-answered scopes',
    );
  });

  test(
    'onDetachedFromEngine resolves queued batches instead of dropping them',
    () {
      final body = bodyOf(pluginSource(), 'override fun onDetachedFromEngine');
      expect(
        body,
        contains('UNDETERMINED'),
        reason:
            'an in-flight batch must resolve with UNDETERMINED on detach '
            'instead of leaving the Dart future hanging forever',
      );
      expect(
        body,
        contains('pendingQueue'),
        reason:
            'every queued batch must be resolved on detach, not just the '
            'active one',
      );
    },
  );

  test('requestAll queues a second batch behind the active one', () {
    final body = bodyOf(pluginSource(), 'private fun requestAll');
    expect(
      body,
      contains('pendingQueue'),
      reason:
          'a request arriving while a batch is active must enqueue, '
          'not overwrite the pending Result',
    );
    expect(
      body,
      contains('pendingBatch'),
      reason: 'an active batch must be detected before starting a new one',
    );
  });
}
