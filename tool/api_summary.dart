/// Keeps every workspace member's `api.txt` golden in sync with its public
/// API, through the published `api_summary` package.
///
/// `dart run tool/api_summary.dart` rewrites each existing golden;
/// `dart run tool/api_summary.dart --check` verifies it and exits 1 on drift
/// (the CI step). Only members that already commit a golden are touched.
library;

import 'dart:io';

import 'package:api_summary/api_summary.dart';

Future<void> main(List<String> arguments) async {
  final check = arguments.contains('--check');
  var drifted = false;
  for (final member in _members(Directory.current)) {
    final golden = File(
      '${member.path}/${ApiSummaryFormat.text.defaultFileName}',
    );
    if (!golden.existsSync()) continue;
    if (check) {
      try {
        await expectApiSummaryClean(packagePath: member.path);
        stdout.writeln('api.txt in sync: ${member.path}');
      } on ApiSummaryVerificationException catch (error) {
        stderr.writeln(error.message);
        drifted = true;
      }
    } else {
      final summary = await apiSummary(member.path);
      golden.writeAsStringSync(ApiSummaryFormat.text.format(summary));
      stdout.writeln('api.txt written: ${golden.path}');
    }
  }
  if (drifted) exitCode = 1;
}

/// Every `packages/<member>` directory with a pubspec, sorted by path.
Iterable<Directory> _members(Directory root) sync* {
  final packages = Directory('${root.path}/packages');
  if (!packages.existsSync()) return;
  final members =
      packages
          .listSync()
          .whereType<Directory>()
          .where((dir) => File('${dir.path}/pubspec.yaml').existsSync())
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  yield* members;
}
