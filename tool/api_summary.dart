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
/// `allowNonPublicTypes` reflects each package's surface. Issue #54 exported
/// the four scope types behind `PermissionsModule`'s getters, so
/// `packages/zuraffa_permissions/api.txt` is strict now — it carries no
/// `(non-public)` rows. The platform interface was already a strict published
/// contract; the three platform adapters stay lenient only as headroom — their
/// goldens carry zero `(non-public)` rows today.
const _packages = [
  (path: 'packages/zuraffa_permissions', allowNonPublicTypes: false),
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
