# Chore Assessment: enable the strict analyzer baseline in zuraffa_permissions

- **Slug**: strict-analyzer-baseline
- **Created**: 2026-12-26
- **Source**: https://github.com/arrrrny/zuraffa_permissions/issues/42
- **Verdict**: in scope
- **Size**: small (one config file plus whatever strict diagnostics the package already carries)

## Report

Issue #42 asks the `zuraffa_permissions` package to enforce the ecosystem A+
analyzer baseline: `strict-casts`, `strict-inference`, `strict-raw-types` and
`document_ignores`. The package is pure Dart but part of a federated Flutter
plugin family (root is a Dart workspace; the platform plugins are analyzed by
their own toolchains and are out of scope here). The issue ships a rigid
implementation plan: merge the strict language settings into the package's
existing `analysis_options.yaml`, fix every surfaced strict diagnostic with
real explicit types (never `as dynamic`, never a new `// ignore:`), add
rationale comments to any pre-existing undocumented `// ignore:` in hand-written
`lib/` files, and pass format / analyze (`--fatal-infos`) / test.

## Summary

This is a configuration/type-safety chore, not a bug and not a feature: it turns
on analyzer strictness for one package and cleans up whatever the new rules
surfaced. No public API changes, no runtime behavior changes.

## Constitution Check

No `.specify/constitution.md` exists in this repo, so there is no constitution
to violate. The fleet rules that apply: never hand-edit generated `.zorphy.dart`
files (the plan excludes them from the strict gate instead), and the pool owns
any PR merge (this task only opens the PR). The approach honors both.

## Affected Paths

- `packages/zuraffa_permissions/analysis_options.yaml` — primary change: add
  `analyzer.language.strict-casts/strict-inference/strict-raw-types: true` and
  `analyzer.document_ignores: true`, preserve the existing
  `include: package:lints/recommended.yaml` and the repo-specific excludes, and
  add the generated-file excludes the plan lists (`**/*.g.dart`,
  `**/*.zorphy.dart`, `**/*.zorphy2.dart`, `**/*.g.theme.dart`).
- `packages/zuraffa_permissions/lib/**` — fix any strict-casts/inference/raw-types
  diagnostics the new settings surface, with real explicit types (no `as dynamic`,
  no new `// ignore:`). Hand-written `// ignore:` lines (none currently exist in
  hand-written `lib/`; the only 7 are generated `.zorphy.dart` files carrying
  generated `ignore_for_file: type=lint`) would get rationale comments if present.

## Proposed Approach

**Preferred**: Edit `packages/zuraffa_permissions/analysis_options.yaml` in place —
keep the existing `lints/recommended.yaml` include and repo-specific excludes
(the package is pure Dart, so `lints/recommended` is the right baseline; the
issue's example `flutter_lints` include is for a from-scratch root file and would
change the lint baseline, which the brief says to preserve), add the four strict
settings, and add the generated-file excludes. Then run
`dart analyze --fatal-infos` and fix each surfaced diagnostic with an explicit
type. TDD framing: the config with code untouched is the RED step (the strict
gate fails with the surfaced diagnostics); fixing them is the GREEN step.

**Alternatives**:
- Create a root `analysis_options.yaml` with the issue's literal YAML — rejected:
  the finding path (repo root) is stale in this monorepo; the package lives at
  `packages/zuraffa_permissions/`, and a root file would not govern the package
  (the workspace root has no `lib/` and no analysis options of its own).
- Change the include to `flutter_lints/flutter.yaml` — rejected: it would widen
  the lint baseline beyond what the issue asks and risks unrelated failures.

**Paths likely to change**:
- `packages/zuraffa_permissions/analysis_options.yaml`
- `packages/zuraffa_permissions/lib/**` (only where strict diagnostics force it)

**Verification to run**:
- `dart format --set-exit-if-changed packages/zuraffa_permissions`
- `dart analyze --fatal-infos` (package; and the workspace-root gate form)
- the package's tests (`flutter test --concurrency=2` scoped to the package)
- full workspace suite deferred to the merge gate (brief §5: the merge task is
  the only whole-suite owner)

## Risks & Considerations

- Enabling strict rules can surface many diagnostics across hand-written `lib/`;
  each must be fixed with a real type, not silenced. If a diagnostic genuinely
  cannot be fixed without an ignore/`as dynamic` and the issue is ambiguous, STOP
  and report rather than weaken the gate.
- The 7 `.zorphy.dart` generated entities are excluded from the strict gate (they
  carry generated `ignore_for_file: type=lint` and are never hand-edited).
- `document_ignores: true` makes the analyzer document `// ignore` codes — a
  documentation setting, not a behavior change.

## Open Questions

- None blocking. Assumption recorded: the target file is
  `packages/zuraffa_permissions/analysis_options.yaml` (the real package path in
  this monorepo), not a repo-root file, per the brief's monorepo guidance.
