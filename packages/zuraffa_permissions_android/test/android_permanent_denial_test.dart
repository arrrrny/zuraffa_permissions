import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Android permanent-denial persistence contract (issue #67).
///
/// `checkScope` reports PERMANENTLY_DENIED only when `hasEverRequested`
/// contains the scope, and that set is in-memory only — populated solely by
/// `onRequestPermissionsResult`. After a cold start the plugin is recreated
/// by `onAttachedToEngine` with an empty set, so `checkAll` reports
/// UNDETERMINED for a scope the OS has permanently denied and the caller
/// believes it can still prompt. The fix seeds the set from SharedPreferences
/// on attach and writes it through `markRequested` on every completed request.
///
/// No Kotlin/native test harness exists in this repo, so the contract is
/// pinned at source level — the same read-the-source reach the macOS parity
/// suite (macos_notification_parity_test.dart) uses.
void main() {
  const pluginPath =
      'android/src/main/kotlin/com/zuraffa/permissions/'
      'ZuraffaPermissionsPlugin.kt';

  /// The source of one Kotlin member, sliced from its declaration to the next
  /// same-indent member declaration. Line comments are stripped so assertions
  /// target code, not prose.
  String bodyOf(String source, String declaration) {
    final start = source.indexOf(declaration);
    expect(
      start,
      isNonNegative,
      reason: '$declaration must exist in the plugin',
    );
    // The next member starts at exactly 4-space indent (class members); body
    // lines sit at 8+ and cannot match. Slice first — firstMatch takes no
    // offset — then cut at the match.
    final rest = source.substring(start + declaration.length);
    final next = RegExp(
      r'\n    (?:override |private |internal |protected )'
      r'(?:fun |val |var |companion object)',
    ).firstMatch(rest);
    final body = next == null ? rest : rest.substring(0, next.start);
    return body.replaceAll(RegExp(r'//[^\n]*'), '');
  }

  group('requested-scope persistence (issue #67)', () {
    test('plugin source exists in the Android layout', () {
      expect(
        File(pluginPath).existsSync(),
        isTrue,
        reason: 'expected $pluginPath to exist',
      );
    });

    test('onAttachedToEngine seeds the set from SharedPreferences', () {
      final source = File(pluginPath).readAsStringSync();
      final body = bodyOf(source, 'override fun onAttachedToEngine');
      expect(
        body,
        contains('getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)'),
        reason:
            'the requested set must be restored from SharedPreferences on '
            'attach — without it a cold start reports UNDETERMINED for a '
            'scope the OS permanently denied',
      );
    });

    test('markRequested persists the set through putStringSet', () {
      final source = File(pluginPath).readAsStringSync();
      final body = bodyOf(source, 'private fun markRequested');
      expect(
        body,
        contains(
          'putStringSet(KEY_REQUESTED_SCOPES, HashSet(hasEverRequested))',
        ),
        reason:
            'the requested set must be written back on every newly requested '
            'scope so it survives a process restart',
      );
      expect(
        body,
        contains('KEY_REQUESTED_SCOPES'),
        reason: 'the write must use the declared persisted key',
      );
    });

    test(
      'the request completion routes through markRequested, not a bare add',
      () {
        final source = File(pluginPath).readAsStringSync();
        final body = bodyOf(source, 'override fun onRequestPermissionsResult');
        expect(
          body,
          contains('markRequested(scope)'),
          reason:
              'every completed request must go through the persisting helper',
        );
        expect(
          body,
          isNot(contains('hasEverRequested.add(scope)')),
          reason:
              'the bare in-memory add must be gone — a direct add would drop '
              'the persistence write and leave the restart bug in place',
        );
      },
    );

    test(
      'checkScope still returns PERMANENTLY_DENIED when the scope was requested',
      () {
        final source = File(pluginPath).readAsStringSync();
        final body = bodyOf(source, 'private fun checkScope');
        expect(
          body,
          contains('hasEverRequested.contains(scope) -> PERMANENTLY_DENIED'),
          reason: 'the persisted marker must still map to PERMANENTLY_DENIED',
        );
        expect(
          body,
          contains('shouldShowRationale -> DENIED'),
          reason:
              'a dialog-still-showing denial must stay DENIED — persisting the '
              'marker must not flip rationale==false denials to permanentlyDenied',
        );
      },
    );

    test(
      'detach does not clear the persisted set (it must survive restart)',
      () {
        final source = File(pluginPath).readAsStringSync();
        final body = bodyOf(source, 'override fun onDetachedFromEngine');
        expect(
          body,
          isNot(contains('PREFS_NAME')),
          reason:
              'detach must not touch the prefs — the set must survive a '
              'process restart',
        );
      },
    );
  });
}
