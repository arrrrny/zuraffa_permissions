import 'dart:io';

import 'package:api_summary/api_summary.dart';

/// The workspace API-golden task.
///
/// `dart run tool/api_summary.dart --check` verifies that every committed
/// `api.txt` still matches its package's public surface; with no flag it
/// rewrites the goldens. `api_summary` owns the engine (analyzer-based), this
/// file only fixes the packages and the format so CI and a developer run the
/// exact same command.
///
/// `allowNonPublicTypes` reflects the app package's pre-existing surface:
/// several public getters return use cases and datasources declared under
/// `lib/src/` and not exported by the barrel. Exporting them would be a
/// public-API change of its own, so the golden records what the package
/// exposes today. The platform interface is a published contract with no such
/// leak, so its golden is strict.
const _packages = [
  (path: 'packages/zuraffa_permissions', allowNonPublicTypes: true),
  (
    path: 'packages/zuraffa_permissions_platform_interface',
    allowNonPublicTypes: false,
  ),
  (path: 'packages/zuraffa_permissions_android', allowNonPublicTypes: true),
  (path: 'packages/zuraffa_permissions_ios', allowNonPublicTypes: true),
  (path: 'packages/zuraffa_permissions_macos', allowNonPublicTypes: true),
];

Future<void> main(List<String> args) async {
  const format = ApiSummaryFormat.text;
  final check = args.contains('--check');

  for (final package in _packages) {
    if (check) {
      await expectApiSummaryClean(
        packagePath: package.path,
        format: format,
        customizer: ApiSummaryCustomizer(
          allowNonPublicTypes: package.allowNonPublicTypes,
        ),
      );
      stdout.writeln('api golden OK: ${package.path}/api.txt');
      continue;
    }

    final summary = await apiSummary(package.path);
    File('${package.path}/api.txt').writeAsStringSync(format.format(summary));
    stdout.writeln('api golden rewritten: ${package.path}/api.txt');
  }
}
