// The workspace root is an aggregator package: its contract is the
// `workspace:` manifest every federated gate reads (fleet parity, the
// manifest check, `zci workspace all`). These tests keep that contract
// honest without re-running the CI shell scripts.

import 'dart:io';

import 'package:test/test.dart';

String _read(String path) => File(path).readAsStringSync();

String? _versionOf(String pubspec) =>
    RegExp(r'^version:\s*(\S+)', multiLine: true).firstMatch(pubspec)?.group(1);

/// The `workspace:` entries, in declaration order.
List<String> _workspaceMembers(String pubspec) {
  final lines = pubspec.split('\n');
  final start = lines.indexWhere((line) => line.trimRight() == 'workspace:');
  if (start < 0) return const <String>[];
  final members = <String>[];
  for (final line in lines.skip(start + 1)) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
    final entry = RegExp(r'^-\s+(\S+)').firstMatch(trimmed);
    if (entry != null) {
      members.add(entry.group(1)!);
      continue;
    }
    if (!line.startsWith(' ')) break; // the next top-level key
    // an unexpected indented line inside workspace: fail loudly instead
    // of silently dropping the remaining members
    fail('unexpected line inside workspace: $line');
  }
  return members;
}

bool _hasDependencyOverrides(String pubspec) =>
    RegExp(r'^dependency_overrides:', multiLine: true).hasMatch(pubspec);

bool _resolvesWorkspace(String pubspec) =>
    RegExp(r'^resolution:\s*workspace\s*$', multiLine: true).hasMatch(pubspec);

void main() {
  final rootPubspec = _read('pubspec.yaml');
  final rootVersion = _versionOf(rootPubspec);
  final members = _workspaceMembers(rootPubspec);

  test('the workspace manifest lists members that exist', () {
    expect(rootVersion, isNotNull, reason: 'the root declares no version');
    expect(members, isNotEmpty);
    for (final member in members) {
      expect(
        File('$member/pubspec.yaml').existsSync(),
        isTrue,
        reason: '$member is listed in the workspace but has no pubspec',
      );
    }
  });

  test('every member is at the workspace version (mono lockstep)', () {
    for (final member in members) {
      expect(
        _versionOf(_read('$member/pubspec.yaml')),
        rootVersion,
        reason: '$member drifted from the workspace version',
      );
    }
  });

  test('every member resolves the workspace', () {
    for (final member in members) {
      expect(
        _resolvesWorkspace(_read('$member/pubspec.yaml')),
        isTrue,
        reason: '$member does not declare resolution: workspace',
      );
    }
  });

  test('no package commits dependency_overrides', () {
    for (final path in <String>[
      'pubspec.yaml',
      for (final member in members) '$member/pubspec.yaml',
    ]) {
      expect(
        _hasDependencyOverrides(_read(path)),
        isFalse,
        reason:
            '$path commits dependency_overrides (rejected by the manifest gate)',
      );
    }
  });
}
