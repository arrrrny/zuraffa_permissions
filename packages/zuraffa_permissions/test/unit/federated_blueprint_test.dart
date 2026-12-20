// The federated blueprint pin (ZFA019): a release test that reads the
// repository itself and fails on any regression of the federated contract.
//
// The reusable zuraffa_ci gate proves the same facts on every PR; this test
// keeps the proof inside the package's own suite so a release cannot ship a
// drifted family even when CI is billing-blocked.
library;

import 'dart:io';

import 'package:test/test.dart';

/// The repository root: the nearest ancestor of the cwd whose pubspec
/// declares the Dart workspace. The suite runs either inside the app package
/// or from the workspace root, so a fixed parent count is wrong.
final Directory _root = _findRoot();

Directory _findRoot() {
  var dir = Directory.current.absolute;
  while (true) {
    final pubspec = File('${dir.path}/pubspec.yaml');
    if (pubspec.existsSync() &&
        pubspec.readAsStringSync().contains(
          RegExp(r'^workspace:', multiLine: true),
        )) {
      return dir;
    }
    final parent = dir.parent;
    if (parent.path == dir.path) {
      throw StateError(
        'no workspace pubspec.yaml above ${Directory.current.path}',
      );
    }
    dir = parent;
  }
}

String _read(String relative) =>
    File('${_root.path}/$relative').readAsStringSync();

List<Directory> _members() =>
    Directory('${_root.path}/packages')
        .listSync()
        .whereType<Directory>()
        .where((dir) => File('${dir.path}/pubspec.yaml').existsSync())
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

String _version(String pubspec) => RegExp(
  r'^version:\s*(\S+)',
  multiLine: true,
).firstMatch(pubspec)!.group(1)!;

void main() {
  final members = _members();
  final app = '${_root.path}/packages/zuraffa_permissions/pubspec.yaml';
  final appVersion = _version(
    _read('packages/zuraffa_permissions/pubspec.yaml'),
  );

  group('federated blueprint (ZFA019)', () {
    test('every member is in lockstep with the app-facing package', () {
      expect(members, hasLength(5));
      for (final member in members) {
        final pubspec = File('${member.path}/pubspec.yaml').readAsStringSync();
        expect(
          _version(pubspec),
          appVersion,
          reason: '${member.path} must carry the family version',
        );
      }
    });

    test('the app-facing package endorses every platform implementation', () {
      final pubspec = File(app).readAsStringSync();
      for (final platform in const ['android', 'ios', 'macos']) {
        expect(
          pubspec,
          contains('default_package: zuraffa_permissions_$platform'),
          reason: '$platform must be endorsed',
        );
      }
    });

    test('the platform interface is kernel-only', () {
      final pubspec = _read(
        'packages/zuraffa_permissions_platform_interface/pubspec.yaml',
      );
      final dependencies = RegExp(
        r'^dependencies:\s*\n((?:[ \t].*\n|\s*\n)*)',
        multiLine: true,
      ).firstMatch(pubspec)!.group(1)!;
      final names = RegExp(
        r'^  ([a-z_]+):',
        multiLine: true,
      ).allMatches(dependencies).map((m) => m.group(1)).toList();
      expect(names, ['zuraffa_core']);

      final lib = Directory(
        '${_root.path}/packages/zuraffa_permissions_platform_interface/lib',
      );
      for (final file in lib.listSync(recursive: true).whereType<File>()) {
        if (!file.path.endsWith('.dart')) continue;
        expect(
          file.readAsStringSync(),
          isNot(contains('package:flutter')),
          reason: '${file.path} must stay Flutter-free',
        );
      }
    });

    test('the launch CI is a SHA-pinned reusable-workflow caller', () {
      final ci = _read('.github/workflows/ci.yml');
      expect(ci, contains('permissions:'));
      expect(ci, contains('contents: read'));
      expect(
        ci,
        matches(
          RegExp(
            r'arrrrny/zuraffa_ci/\.github/workflows/'
            r'reusable-federated-plugin\.yml@[0-9a-f]{40}$',
            multiLine: true,
          ),
        ),
      );
      for (final match in RegExp(r'uses:\s*([^\s#]+)').allMatches(ci)) {
        expect(
          match.group(1),
          matches(RegExp(r'@[0-9a-f]{40}$')),
          reason: 'every action must be SHA-pinned',
        );
      }

      final mutation = _read('.github/workflows/mutation.yml');
      expect(mutation, contains('mode: diff'));
      expect(
        mutation,
        matches(
          RegExp(
            r'arrrrny/zuraffa_mutation_gate/\.github/workflows/'
            r'reusable-mutation\.yml@[0-9a-f]{40}$',
            multiLine: true,
          ),
        ),
      );

      expect(File('${_root.path}/scripts/local_ci.sh').existsSync(), isTrue);
    });

    test('the three platform MethodChannel clients stay byte-identical', () {
      // The blueprint pins five members (no shared package), so each platform
      // ships its own copy of the client. Only Android's copy has a behavioral
      // suite; byte-parity is what makes that one suite cover all three.
      const copies = [
        'packages/zuraffa_permissions_android/lib/src/'
            'method_channel_zuraffa_permissions.dart',
        'packages/zuraffa_permissions_ios/lib/src/'
            'method_channel_zuraffa_permissions.dart',
        'packages/zuraffa_permissions_macos/lib/src/'
            'method_channel_zuraffa_permissions.dart',
      ];
      final canonical = _read(copies.first);
      for (final copy in copies.skip(1)) {
        expect(
          _read(copy),
          canonical,
          reason: '$copy must stay byte-identical to ${copies.first}',
        );
      }
    });

    test('both barrels carry their api.txt golden', () {
      for (final package in const [
        'zuraffa_permissions',
        'zuraffa_permissions_platform_interface',
      ]) {
        final golden = File('${_root.path}/packages/$package/api.txt');
        expect(
          golden.existsSync() && golden.readAsStringSync().trim().isNotEmpty,
          isTrue,
          reason: '$package must commit its reviewed public API',
        );
      }
    });
  });
}
