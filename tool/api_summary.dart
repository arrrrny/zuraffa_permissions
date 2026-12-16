import 'dart:io';

import 'package:api_summary/api_summary.dart';

/// The workspace API-golden task.
///
/// `dart run tool/api_summary.dart --check` verifies that the committed
/// `packages/zuraffa_permissions/api.txt` still matches the package's public
/// surface; with no flag it rewrites the golden. `api_summary` owns the
/// engine (analyzer-based), this file only fixes the package and the format
/// so CI and a developer run the exact same command.
///
/// `allowNonPublicTypes` reflects the package's pre-existing surface: several
/// public getters return use cases and datasources declared under `lib/src/`
/// and not exported by the barrel. Exporting them would be a public-API change
/// of its own, so the golden records what the package exposes today.
Future<void> main(List<String> args) async {
  const packagePath = 'packages/zuraffa_permissions';
  const format = ApiSummaryFormat.text;

  if (args.contains('--check')) {
    await expectApiSummaryClean(
      packagePath: packagePath,
      format: format,
      customizer: const ApiSummaryCustomizer(allowNonPublicTypes: true),
    );
    stdout.writeln('api golden OK: $packagePath/api.txt');
    return;
  }

  final summary = await apiSummary(packagePath);
  File('$packagePath/api.txt').writeAsStringSync(format.format(summary));
  stdout.writeln('api golden rewritten: $packagePath/api.txt');
}
