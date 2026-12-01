A green suite is not evidence. This page documents the **evidence layer** that the repository's TDD extension produces and audits: the per-feature `tdd/` artifacts that record what failed before what passed, the mechanical and deliberate mutation runs that measure whether the tests would catch a bug, and the cold-context verification reports that grade the whole chain and fail closed when evidence is missing. The scope is deliberately narrow — the mechanics of the records themselves, not the test strategy that fills them ([Test Strategy: In-Memory Doubles, Widget Tests, and Device Integration Tests](23-test-strategy-in-memory-doubles-widget-tests-and-device-integration-tests)) nor the broader spec-driven workflow ([Spec-Driven Development: Specs, Tasks, and TDD Records](9-spec-driven-development-specs-tasks-and-tdd-records)).

## The Evidence Chain: From a Non-Negotiable Principle to a Graded Record

The chain starts in the project constitution, where **Test-First is marked NON-NEGOTIABLE**: every behavior change must be driven by a test observed failing for the right reason, the failure output must be recorded in `specs/<feature>/tdd/cycle-log.md`, tests may never be weakened or filtered to reach green, and test strength must be *verified* — by a mutation tool where one exists, by a deliberate-mutant spot check where it does not. Every downstream artifact exists to make that principle auditable rather than aspirational. Sources: [constitution.md](.specify/memory/constitution.md#L16-L31)

The chain is operationalized by four extension commands wired as spec-kit hooks: `speckit.tdd.plan` derives the test list after tasks are generated, `speckit.tdd.run` drives the red-green-refactor loop **before** implementation (a non-optional hook, precisely so `/speckit.implement` cannot write a feature in one pass), and `speckit.tdd.verify` writes the audit report after implementation. The repository's hook configuration confirms the loop is mandatory and the verify pass is enabled. Sources: [extension.yml](.specify/extensions/tdd/extension.yml#L20-L54), [extensions.yml](.specify/extensions.yml#L29-L36)

```mermaid
flowchart TD
    C["Constitution III<br/>Test-First (NON-NEGOTIABLE)"] --> P["tdd-profile.md<br/>verified commands + conventions"]
    P --> L["tdd/test-list.md<br/>the plan: behaviors, traces, states"]
    L --> R["tdd/cycle-log.md<br/>append-only red/green evidence"]
    R --> M["Mutation evidence<br/>mutation.xml sweep or mutant-run.md"]
    M --> V["tdd/verification.md<br/>cold-context verdict"]
    V --> T["tasks.md<br/>Phase N: TDD remediation"]
    T --> R
```

Each artifact answers a different question and has a different mutability contract, which is what makes disagreement between them detectable rather than invisible. Sources: [tdd-test-list-template.md](.specify/extensions/tdd/templates/tdd-test-list-template.md#L1-L25)

| Artifact | Question it answers | Author | Mutability |
| --- | --- | --- | --- |
| `tdd/test-list.md` | What behaviors must exist, and which criterion does each serve? | `tdd.plan` | Rewritten as the plan evolves |
| `tdd/cycle-log.md` | What actually failed, with what output, and what made it pass? | `tdd.run` | **Append only** — a correction is a new entry |
| `tdd/mutation.xml` / `tdd/mutant-run.md` | Would the tests catch a deliberate bug? | `tdd.verify` | Re-executed; config is the reproducible record |
| `tdd/verification.md` | Is the evidence sufficient to call the feature done? | `tdd.verify` (auditor) | Overwritten each run; git keeps prior verdicts |
| `tasks.md` remediation phase | What must be fixed, and what command proves it? | `tdd.verify` | Appended, never renumbered |

## The Test List as the Evidence Index

The test list is the plan, and its stable identifiers are the join key for every other record. Outer-loop behaviors take `A1, A2, …` (one per acceptance criterion) and inner-loop behaviors take `U1, U2, …`, appended in series and never renumbered, because the cycle log references them by id. Each row carries a `traces` column naming the FR or AC it serves, a `kind` (`example`, `property`, `contract`, `approval`, `characterization`), and a state (`PENDING`, `RED`, `GREEN`, `DONE`, `BASELINE`, `BLOCKED`, `DROPPED`). The frontmatter records the loop direction (`outside-in` vs `inside-out`), the profile path, the criteria count, the planned/updated SHAs, and the suite baseline. Sources: [tdd-test-list-template.md](.specify/extensions/tdd/templates/tdd-test-list-template.md#L42-L96), [test-list.md](specs/001-permission-port/tdd/test-list.md#L1-L9)

The 001 list demonstrates the division of labor concretely: it was **rewritten** on `2b966f2` after two clarifications were resolved (so its `suite_baseline` reads 18 passed), while the cycle log kept its original baseline entry of 13 passed at `40264b9`. A list without a log is a wish; a log without a list is a diary — the auditor reads both and treats divergence as a finding. Sources: [test-list.md](specs/001-permission-port/tdd/test-list.md#L11-L34), [cycle-log.md](specs/001-permission-port/tdd/cycle-log.md#L6-L13)

The `traces` column is also the coverage contract: 001's list maps all 26 behaviors onto FR-001 through FR-008, with FR-008 (Zorphy code generation) explicitly declared a build-time concern rather than a runtime assertion. That declaration is what later lets the verification report say "untested criteria: none at runtime except FR-008, by spec design" instead of overstating coverage. Sources: [test-list.md](specs/001-permission-port/tdd/test-list.md#L44-L97), [verification.md](specs/001-permission-port/tdd/verification.md#L114-L129)

## Anatomy of a Cycle Log

Every cycle log opens with a **baseline** entry — suite counts, commit SHA, and a note distinguishing pre-existing failures from feature failures — and then appends one entry per cycle recording four facts the audit cannot reconstruct afterwards: the command that produced the red, the failure output, what made it green, and what the refactor step changed. The 001 baseline is explicit that the feature is brownfield and that the test list, not the log, flags the coverage gaps. Sources: [cycle-log.md](specs/001-permission-port/tdd/cycle-log.md#L1-L13), [tdd-test-list-template.md](.specify/extensions/tdd/templates/tdd-test-list-template.md#L161-L200)

Not every red is the same kind of red, and the logs are careful to label which one occurred. The playbook admits exactly three valid reds — an assertion failure showing expected vs actual, a deliberate "not implemented" stub signal, or a compile error *only* where the language requires the symbol to exist (with the minimal stub then added and the resulting assertion failure recorded). A test that passes on first run is not a red; it triggers the deliberate-mutant check. Sources: [tdd-loop-playbook.md](.specify/extensions/tdd/templates/tdd-loop-playbook.md#L94-L126)

| Red class | What it looks like in the log | Example from this repository |
| --- | --- | --- |
| **Real behavioral red** | Assertion failure with expected/actual, or a missing-symbol compile failure | Cycle 5: `getIt<GetPermissionScopeListUseCase>()` threw "Object/factory not registered" |
| **Deliberate-mutant red** | Test passed first run; a scoped mutant was injected, observed failing, reverted | Cycle 1: adding a 7th enum value made the length assertion fail |
| **Additive / N/A** | Brownfield coverage of already-correct behavior; no source change | Cycles 2–4: idempotency guard and `check` variants, each mutant-validated |
| **Contract-change red** | Existing tests adapted to a new return type, ids/states preserved | Cycle 7: `request` moved from `PermissionStatus` to `PermissionRequestResult` |

Cycle 7 is the log's clearest example of a *legitimate* test change: the contract change adapted eight existing request-path assertions from a raw status expectation to `(await …).status`, and the verification report later classifies this as an access-path change rather than a loosened predicate. Cycle 10 shows a red that escaped the unit layer entirely: on a physical iPhone the location request returned `undetermined` because the iOS plugin polled only ~9 seconds, so the fix widened the poll window to ~30 seconds on both Apple plugins — a real product defect found by a recorded red. Sources: [cycle-log.md](specs/001-permission-port/tdd/cycle-log.md#L93-L110), [cycle-log.md](specs/001-permission-port/tdd/cycle-log.md#L217-L246), [verification.md](specs/001-permission-port/tdd/verification.md#L57-L63)

The logs also record the loop's own misfires, which is what makes them trustworthy rather than promotional. The 001 log notes that `dart test -n` exits 0 with "No tests ran." on a non-matching name — a false-green trap now recorded in the profile — and that a full test name containing `(FR-003)` was parsed as a regex group, so a plain substring had to be used. It even records a contained incident where a stray `flutter create .` scaffolded a spurious app at the plugin root, with the explicit statement that no tracked source was clobbered. Sources: [cycle-log.md](specs/001-permission-port/tdd/cycle-log.md#L88-L91), [cycle-log.md](specs/001-permission-port/tdd/cycle-log.md#L171-L178), [tdd-profile.md](.specify/memory/tdd-profile.md#L65-L68)

The 007 log contains the most candid deviation in the repository: cycle 4's red was observed by **temporarily unwiring the tab** because the panel and test were written in the same batch, and the log says so rather than hiding the ordering break. The verification report then honors that honesty by keeping U40 `PROVEN` on the strength of the co-commit plus the recorded red. Sources: [cycle-log.md](specs/007-example-app-outcome-matrix/tdd/cycle-log.md#L72-L87), [verification.md](specs/007-example-app-outcome-matrix/tdd/verification.md#L39-L57)

## Mutation Testing: Mechanical Sweeps and Deliberate Mutants

The profile records `mutation_test 1.8.0` as installed and verified, with a scoped baseline of **25 mutants at 100% killed (quality A, 0 timeouts, 0 uncovered)** over the feature's behavior-bearing files, and it warns that a bare `dart run mutation_test` mutates every `.dart` file under `lib/` including generated `*.g.dart` / `*.zorphy.dart`. Scoping is therefore part of the evidence, not a convenience. Sources: [tdd-profile.md](.specify/memory/tdd-profile.md#L14-L14), [tdd-profile.md](.specify/memory/tdd-profile.md#L76-L83)

The mechanical run is reproducible because its configuration is committed. `specs/001-permission-port/tdd/mutation.xml` pins the **seven** behavior-bearing source files and a single kill oracle — `flutter test` with `expected-return="0"`, `working-directory="."`, `timeout="120"` — so the sweep can be re-executed verbatim rather than trusted from a report. The verification record notes a pre-publish re-run on the platform-trimmed tree producing an identical result: 25 mutants, 0 undetected, 0 timeouts, quality A, zero misfires. Sources: [mutation.xml](specs/001-permission-port/tdd/mutation.xml#L1-L19), [verification.md](specs/001-permission-port/tdd/verification.md#L85-L99)

Where the mechanical tool cannot be installed, the evidence takes the form of a **deliberate-mutant sweep** with a machine-readable matrix. The platform-interface package could not install `mutation_test` because its `analyzer` pin conflicts with `flutter_test`'s SDK-pinned `analyzer` once the transitive `zuraffa` path dependency enters the solve; the audit substituted one behavior-targeted mutant per behavior, applied to real source, observed killing the test, then reverted — 17 injected, 17 killed, 0 survived. Sources: [verification.md](packages/zuraffa_permissions_platform_interface/specs/001-method-channel-port/tdd/verification.md#L77-L90), [mutant-run.md](packages/zuraffa_permissions_platform_interface/specs/001-method-channel-port/tdd/mutant-run.md#L1-L22)

| Dimension | Mechanical sweep (001) | Deliberate-mutant sweep (platform_interface) |
| --- | --- | --- |
| Tool | `mutation_test` 1.8.0, builtin rules | Manual, one mutant per behavior |
| Scope | 7 behavior-bearing source files | 3 bridge source files |
| Mutants | 25 generated | 17 injected |
| Result | 0 undetected, quality A | 17 killed, 0 survived |
| Reproducible config | `tdd/mutation.xml` | `tdd/mutant-run.md` matrix |
| Why this modality | Tool installs cleanly in the pure-Dart package | Tool blocked by an `analyzer` solve conflict |

The decisive output of mutation is not the score but the **survivor triage**. The rubric is explicit: a survivor inside a behavior marked `DONE` is a `HIGH` finding because that test does not test what it claims, while equivalent mutants (log strings, redundant initialization, defensive guards) must be judged rather than reported raw. The 007 run is the worked example — an initial 7-file sweep produced 76 mutants with 17 undetected; two mapped to real unasserted affordances (a per-scope Check key and a mode-chip label) and were remediated, while the remaining 15 were triaged as style, prose, guards, and entry-point equivalents. The post-remediation re-run over the three survivor-bearing files killed 27/27 at quality A. Sources: [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L131-L168), [verification.md](specs/007-example-app-outcome-matrix/tdd/verification.md#L82-L106)

Mutation also catches vacuous tests before they land, which is its highest-value mode. The platform-interface cycle 2 records that the first draft of U2 assigned the instance itself before asserting, letting the injected mutant **survive**; the test was rewritten to read the shipped default directly, and the mutant then died. That is the protocol working as designed — a self-approving assertion caught mechanically rather than in review. Sources: [cycle-log.md](packages/zuraffa_permissions_platform_interface/specs/001-method-channel-port/tdd/cycle-log.md#L32-L43), [verification.md](packages/zuraffa_permissions_platform_interface/specs/001-method-channel-port/tdd/verification.md#L36-L40)

## The Verification Record: Fail-Closed Grading

The verification report is the only artifact that assigns a verdict, and it is written by an auditor who is forbidden from fixing what it finds — the report is the product, and the only files it may write are `verification.md` and a remediation section in `tasks.md`. The report's frontmatter carries the countable facts (behaviors, proven, likely, test-after, no-test, high smells, criteria covered, mutation score with scope, survivors, suite), and the body follows a fixed shape: verdict paragraph, test-first evidence table, findings by severity, mutation results with judgments, traceability, and an explicit **"What was not audited"** section that may never be omitted. Sources: [speckit.tdd.verify.md](.specify/extensions/tdd/commands/speckit.tdd.verify.md#L40-L67), [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L204-L236)

The audit reads **three independent sources** and defines precedence when they disagree: the cycle log (self-reported claims), the git history (the actual order test and source files changed), and the files as they stand (what is asserted today). History beats the log; the files beat both about what is asserted. A log entry claiming a red the history contradicts is treated as a more serious finding than most smells. Sources: [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L31-L44), [speckit.tdd.verify.md](.specify/extensions/tdd/commands/speckit.tdd.verify.md#L123-L137)

| Verdict | Conditions (abridged) |
| --- | --- |
| `PASS` | Every behavior `PROVEN`/`LIKELY`; no `HIGH` smells; every criterion has an end-to-end test; survivors triaged with none inside a `DONE` behavior |
| `PASS_WITH_GAPS` | No `HIGH` smells and no untested criteria, but evidence is weak (`LIKELY`, mutation unmeasured, coverage unavailable) |
| `FAIL` | Any `HIGH` smell, any `TEST_AFTER`/`NO_TEST`, any weakened existing test, any untested criterion, any survivor inside `DONE` |
| `BLOCKED` | The audit could not run: no runner, red baseline unrelated to the feature, or no test list |

Independence is handled explicitly rather than assumed. The 001 report carries a note that the smoke pass was delegated to a fresh-context subagent and the mutation run executed by the auditor, and it records the re-audit that closed a prior `PASS_WITH_GAPS`; the 007 report states that the author session ran the audit and that the smell pass was the independent half. The rubric's rule is blunt: a session that wrote the tests fills in every gap from memory, so it must re-read cold and prefer a fresh-context subagent where one exists. Sources: [verification.md](specs/001-permission-port/tdd/verification.md#L21-L36), [verification.md](specs/007-example-app-outcome-matrix/tdd/verification.md#L21-L37), [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L9-L12)

Findings become work only when they are written where the lifecycle will pick them up. The 001 remediation phases 5 and 6 are the model: one task per finding, each phrased as a verifiable change with the exact command that proves it done (rename a stale "ten built-ins" test, replace a vacuous `isNotNull` with `equals('privacy')`, pin the resolved port with `identical(...)`, remove a hand-rolled `_FakePermissionPort`, add `reason:` to multi-assert tests, introduce named scope-id constants). The 007 phase 8 follows the same shape for its three mutation and smell findings. Sources: [tasks.md](specs/001-permission-port/tasks.md#L52-L94), [tasks.md](specs/007-example-app-outcome-matrix/tasks.md#L67-L83), [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L279-L293)

## Cross-Feature Evidence Matrix

Four features carry complete evidence records, and their frontmatter makes them directly comparable. The 055 migration is the outlier in kind: its red is a **compile-level** red of 144 `Error:` diagnostics captured verbatim in `red-evidence.txt`, which the playbook admits only because the symbols must exist before the test can run. Sources: [verification.md](specs/055-v6-permissions-migration/tdd/verification.md#L27-L42), [red-evidence.txt](specs/055-v6-permissions-migration/tdd/red-evidence.txt#L1-L10)

| Feature | Loop | Behaviors | Proven | Mutation evidence | Suite | Real device | Verdict |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 001-permission-port | inside-out | 26 | 26 | 25/25 mechanical, quality A, 7 files | 22 passed, 2.8s | macOS 15.7.9, Android API 37, iOS sim, physical iPhone 12 Pro Max | **PASS** |
| 007-example-app-outcome-matrix | outside-in | 22 | 21 + 1 N/A | 76 initial → 2 remediated, 15 triaged; 27/27 re-run | example 22, root 22 | not run (no emulators); `flutter build web --release` PASS | **PASS** |
| 001-method-channel-port | inside-out | 17 | 17 | 17/17 deliberate mutants, 0 survived | 17 passed; root 22 | n/a — mock messenger; native halves via example device runs | **PASS** |
| 055-v6-permissions-migration | — | 15 new | 15 | none (compile-red evidence) | 37 main, 17 platform interface | n/a | **PASS (publish-gated)** |

The matrix also shows how the records absorb non-test evidence without pretending it is a test. 007's AC-001 is covered by a widget boot test *plus* `flutter build web --release` compile evidence, with windows/linux desktop compilation explicitly recorded as not-proven-here; 001's FR-001 is exercised through the real `MethodChannel` on every target; 055's FR-005 is marked **GATED** because the only unproven step is the pub.dev upload blocked by Google OAuth, not a package defect. Sources: [verification.md](specs/007-example-app-outcome-matrix/tdd/verification.md#L108-L122), [verification.md](specs/001-permission-port/tdd/verification.md#L140-L148), [verification.md](specs/055-v6-permissions-migration/tdd/verification.md#L44-L53)

## What the Records Do Not Prove

Every verification report ends with a "What was not audited" section, and reading those sections is the fastest way to calibrate how much weight the evidence can bear. The recurring limits are consistent: mutation is scoped to behavior-bearing files rather than the whole `lib/` tree; the four federated packages are characterized on devices rather than by package-local unit tests; FR-008 is covered at build time only; and performance or long-run behavior is neither required nor assessed. Sources: [verification.md](specs/001-permission-port/tdd/verification.md#L150-L161), [verification.md](specs/007-example-app-outcome-matrix/tdd/verification.md#L124-L136)

Coverage is deliberately *not* treated as a verdict input. The profile records coverage as raw VM JSON used only to confirm which files executed, and the rubric states that coverage counts execution while the audit asks whether a bug would have been caught. An unscoped mutation score is explicitly "not comparable to anything," which is why every report names its scope and tool version. Sources: [tdd-profile.md](.specify/memory/tdd-profile.md#L72-L75), [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L131-L150)

There is also a coverage gap at the *record* level: `specs/014-macos-notification-parity/` contains only `spec.md` — no `tdd/` directory, no test list, no cycle log, no verification. Under the fail-closed rule that is not a neutral absence; a feature with no test list cannot be audited and would be `BLOCKED` if the auditor were pointed at it. Sources: [speckit.tdd.verify.md](.specify/extensions/tdd/commands/speckit.tdd.verify.md#L94-L115)

## Producing and Reproducing a Record

The reproduction path is fixed and short: run the suite and record counts and wall time, resolve the feature directory through spec-kit's own resolver rather than a `specs/<feature>` guess, read the profile and test list, then gather the three evidence sources before judging any of them. The commands themselves come from the profile so the loop never guesses at the ecosystem — for this repository that is `dart test` for the root package and `flutter test` for the example package, with `dart run mutation_test <files>` for scoped mutation. Sources: [speckit.tdd.verify.md](.specify/extensions/tdd/commands/speckit.tdd.verify.md#L94-L121), [tdd-profile.md](.specify/memory/tdd-profile.md#L5-L27)

Re-execution is part of the record's lifecycle, not an optional extra. The pre-publish mutation re-run was committed as `45451c7`, adding `mutation.xml` and the re-run note to the verification report; the 001 report's re-audit closed a prior `PASS_WITH_GAPS` after the Phase 5/6 remedies; and the 007 report was re-verified after its Phase 8 remediation with a fresh 27/27 sweep. A record that is never re-run is a snapshot, and the repository treats it as one. Sources: [verification.md](specs/001-permission-port/tdd/verification.md#L85-L99), [verification.md](specs/007-example-app-outcome-matrix/tdd/verification.md#L102-L106)

For local reproduction without GitHub Actions, the same suites and gates are wrapped in the repository's local CI script; the CI workflow's member matrix and override stripping are documented separately. Sources: [speckit.tdd.verify.md](.specify/extensions/tdd/commands/speckit.tdd.verify.md#L238-L257)

## Where to Go Next

The evidence records are the audit surface for the test strategy described in [Test Strategy: In-Memory Doubles, Widget Tests, and Device Integration Tests](23-test-strategy-in-memory-doubles-widget-tests-and-device-integration-tests), and the behavior ids they index are the same ones traced through [Spec-Driven Development: Specs, Tasks, and TDD Records](9-spec-driven-development-specs-tasks-and-tdd-records). To see the mutation evidence behind the wire contract, read [The Wire Protocol: Platform Interface, MethodChannel, and Status Bridging](13-the-wire-protocol-platform-interface-methodchannel-and-status-bridging) alongside the platform-interface `mutant-run.md`; for the device-side reds that no unit record can capture, see [Parity Testing Native Behavior at the Source Level](22-parity-testing-native-behavior-at-the-source-level). The 055 publish-gated verdict is the bridge to [Mono Versioning and Fleet Parity Enforcement](25-mono-versioning-and-fleet-parity-enforcement) and the [Release Pipeline: Preparation, Publish Order, and Post-Publish Steps](26-release-pipeline-preparation-publish-order-and-post-publish-steps), while the gates that consume these records are dissected in [Verifying Changes Locally Without GitHub Actions](8-verifying-changes-locally-without-github-actions) and [CI Anatomy: Member Matrix, Dry Runs, and Override Stripping](27-ci-anatomy-member-matrix-dry-runs-and-override-stripping).