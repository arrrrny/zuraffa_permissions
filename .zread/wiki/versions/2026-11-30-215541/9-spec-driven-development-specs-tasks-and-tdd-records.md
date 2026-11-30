This page explains how work in this repository is specified before it is written, decomposed into tasks that are bound to behaviors, and then driven to completion under a **test-first evidence trail**. It is the bridge between the product idea and the code: a feature begins as a `spec.md`, becomes an ordered `tasks.md`, and is executed through a `tdd/` record set that proves each behavior failed before it passed. The material here is the *process and its artifacts*; the mechanics of the test suite itself live in [Test Strategy: In-Memory Doubles, Widget Tests, and Device Integration Tests](23-test-strategy-in-memory-doubles-widget-tests-and-device-integration-tests), and the deep reading of cycle logs and mutation records lives in [Test-First Evidence: Cycle Logs, Mutation Testing, and Verification Records](24-test-first-evidence-cycle-logs-mutation-testing-and-verification-records).

## The Three Artifacts and How They Relate

Spec-driven development in this repo rests on a simple separation of concerns: the **spec** says *what* the feature must do, the **tasks** say *in what order* it will be built, and the **tdd records** prove *that it was built test-first*. The spec is the source of truth; the tasks are derived from it; the TDD records are derived from the tasks and audited against the spec. When code and test disagree, `spec.md` is the tiebreaker — a rule the constitution makes non-negotiable.

```mermaid
flowchart TD
    A["spec.md<br/>user stories, FRs, success criteria"] -->|derives| B["tasks.md<br/>ordered, behavior-linked checklist"]
    A -->|traces to| C["tdd/test-list.md<br/>behaviors + states"]
    B -->|task ids carry [Uxx]| C
    C -->|drives| D["tdd/cycle-log.md<br/>append-only red/green evidence"]
    D -->|audited by| E["tdd/verification.md<br/>verdict + mutation + coverage"]
    A -.->|tiebreaker| E
    E -->|remediation| B
```

The arrows encode a discipline: nothing in `tasks.md` is invented, and nothing in the test list traces to nothing. A behavior that cannot be traced to a functional requirement or an acceptance criterion is either a gap in the spec (raise it) or scope creep (drop it). This is why the test list opens with a `spec_criteria` count and every row carries a `traces` column pointing back at an `FR-xxx` or `AC-xxx` identifier.

Sources: [tdd-test-list-template.md](.specify/extensions/tdd/templates/tdd-test-list-template.md#L1-L10), [constitution.md](.specify/memory/constitution.md#L16-L31), [spec-template.md](.specify/templates/spec-template.md#L81-L118)

## The Specification: From Description to Measurable Criteria

A feature starts life as a `spec.md` created from a template that forces structure onto an otherwise free-form request. The template mandates prioritized, independently testable user stories (P1, P2, P3…), each with acceptance scenarios in **Given/When/Then** form, followed by numbered functional requirements (`FR-001`…), key entities, measurable success criteria (`SC-001`…), and an explicit assumptions section. The `[NEEDS CLARIFICATION]` marker exists precisely so ambiguity is surfaced rather than silently guessed.

The repository's real specs show the template being used pragmatically rather than dogmatically. The foundational `001-permission-port` spec, for example, carries eight functional requirements and an explicit "Out of scope (v1)" section, and its test list records that the spec "has no AC-ids; the 8 FRs (FR-001..FR-008) act as the criteria." That single line is the whole traceability contract in miniature: when a spec has no acceptance criteria, the FRs become the criteria the behaviors trace to.

| Spec section | Purpose | Example from this repo |
| --- | --- | --- |
| User Scenarios & Testing | Prioritized, independently testable journeys | P1/P2/P3 stories with Given/When/Then |
| Functional Requirements | Numbered MUST statements | FR-001…FR-008 in `001-permission-port` |
| Success Criteria | Measurable, technology-agnostic outcomes | SC-001…SC-004 placeholders |
| Out of scope | Explicit boundaries | "Platform adapters… separate packages" |
| Clarifications | Ambiguity surfaced, not guessed | `[NEEDS CLARIFICATION: auth method…]` |

The spec is not a design document. The template and the TDD plan command are emphatic that deciding classes, layers, or algorithms while writing the spec produces a list shaped like the design instead of like the requirement — the design belongs in `plan.md`. This keeps the spec technology-agnostic, which is what lets the same criteria drive a pure-Dart library and a Flutter example app without change.

Sources: [spec-template.md](.specify/templates/spec-template.md#L1-L132), [001-permission-port/spec.md](specs/001-permission-port/spec.md#L1-L27), [001-permission-port/tdd/test-list.md](specs/001-permission-port/tdd/test-list.md#L1-L9)

## The Tasks: A Behavior-Linked, Test-First Checklist

The `tasks.md` template organizes work into phases — Setup, Foundational, then one phase per user story, then Polish — with a strict rule that **tests are written and fail before implementation**. Each task carries an `[ID]`, an optional `[P]` for parallelizable, and a `[Story]` tag. In this repository the TDD plan step goes further: it writes the behavior id (for example `[U3]`) into the task text, and that marker becomes the only link between `tasks.md` and `tdd/test-list.md`.

The `001-permission-port` tasks file demonstrates the resulting shape. Every task in Phase 1 is a "write the missing test" task tagged with its behavior id, and the file's header states the governing rule outright: "Constitution `PRINCIPLE_III` (Test-First, NON-NEGOTIABLE) applies: no behavior is declared done without an observed-failing test first." Later phases (5 and 6) are explicitly labeled "TDD remediation (from /speckit.tdd.verify…)" — the audit's findings are appended back into the same task file as new, tickable work, closing the loop between verification and implementation.

```mermaid
flowchart LR
    subgraph spec["spec.md"]
      FR["FR-001..FR-008"]
    end
    subgraph tasks["tasks.md"]
      T1["1.1 [P] [U1] add test…"]
      T2["4.2 [P] [U23] change contract…"]
    end
    subgraph list["tdd/test-list.md"]
      U1["U1 → FR-002"]
      U23["U23 → FR-001"]
    end
    FR --> U1 --> T1
    FR --> U23 --> T2
```

The `[P]` marker and the phase ordering are not cosmetic. The template's dependency section spells out that user stories can proceed in parallel only after the Foundational phase completes, and that within a story, tests must be red before models, models before services, services before endpoints. This is the executable form of "independent, testable slices": each phase ends at a checkpoint where the story is fully functional on its own.

Sources: [tasks-template.md](.specify/templates/tasks-template.md#L16-L27), [001-permission-port/tasks.md](specs/001-permission-port/tasks.md#L1-L26), [001-permission-port/tasks.md](specs/001-permission-port/tasks.md#L52-L95), [speckit.tdd.plan.md](.specify/extensions/tdd/commands/speckit.tdd.plan.md#L133-L152)

## The TDD Records: Test List, Cycle Log, and Verification

The `tdd/` directory holds three artifacts with deliberately different mutability. The **test list** is the plan and is rewritten as understanding evolves; the **cycle log** is append-only evidence and is never edited after the fact; the **verification report** is the cold-context audit. The template states the rationale plainly: "A list without a log is a wish, and a log without a list is a diary."

| Artifact | Role | Mutability | Key fields |
| --- | --- | --- | --- |
| `tdd/test-list.md` | The plan: behaviors, traces, states | Rewritten as plan evolves | `loop`, `spec_criteria`, `suite_baseline`, per-behavior `state` |
| `tdd/cycle-log.md` | The evidence: what failed, what fixed it | Append-only, newest last | `test`, `red`, `green`, `refactor`, `commit` |
| `tdd/verification.md` | The audit: verdict, smells, mutation | Written once per audit | `verdict`, `mutation_score`, `criteria_covered` |

Every behavior on the test list carries one state from a fixed vocabulary — `PENDING`, `RED`, `GREEN`, `DONE`, `BASELINE`, `BLOCKED`, `DROPPED` — and `RED` is explicitly a working state, not a resting one. A list left with a `RED` behavior at session end is reported as an unfinished cycle. The `001-permission-port` list shows the full lifecycle: it is a **brownfield** feature (already implemented), so its behaviors are marked `DONE` against inherited tests, with two spec-change behaviors (`U23`, `U24`) driven as new work.

The cycle log is where the test-first guarantee is made concrete. Each entry records four facts the audit cannot reconstruct later: the command that produced the red, the failure output verbatim, what made it green, and what the refactor changed. Cycle 5 of `001-permission-port` is a clean example — a real red (`getIt<GetPermissionScopeListUseCase>()` threw "Object/factory not registered"), a real green (registering the repository and use cases), and an explicit note that the fix landed in the hand-written DI entry point rather than the generated file. The `055-v6-permissions-migration` feature goes further and captures the raw compiler output as a separate `red-evidence.txt` — 144 `Error:` diagnostics proving the test file existed and failed to compile before any implementation.

Sources: [tdd-test-list-template.md](.specify/extensions/tdd/templates/tdd-test-list-template.md#L67-L96), [tdd-test-list-template.md](.specify/extensions/tdd/templates/tdd-test-list-template.md#L161-L200), [001-permission-port/tdd/cycle-log.md](specs/001-permission-port/tdd/cycle-log.md#L61-L74), [055-v6-permissions-migration/tdd/red-evidence.txt](specs/055-v6-permissions-migration/tdd/red-evidence.txt#L1-L10)

## The Lifecycle: Four Commands and Their Hooks

The TDD extension (v1.1.2) turns the artifacts into a repeatable lifecycle of four commands, each writing exactly one kind of record. The extension is language-agnostic by design: every command it needs comes from a stack profile, never from a guess about the ecosystem. The commands are wired into the spec-kit lifecycle through hooks, so the right command fires at the right moment — `plan` after `tasks`, `run` before `implement`, `verify` after `implement`.

```mermaid
flowchart TD
    S["speckit.tdd.setup<br/>once per repo"] -->|writes| P[".specify/memory/tdd-profile.md"]
    SPEC["speckit.specify"] --> PLAN["speckit.plan"] --> TASKS["speckit.tasks"]
    TASKS -->|after_tasks hook| TP["speckit.tdd.plan<br/>writes test-list + reorders tasks"]
    TP --> IMPL["speckit.implement"]
    IMPL -->|before_implement hook (mandatory)| RUN["speckit.tdd.run<br/>red→green→refactor, logged"]
    RUN -->|ticks tasks| IMPL
    IMPL -->|after_implement hook| VER["speckit.tdd.verify<br/>writes verification.md"]
    VER -->|remediation| TASKS
    P -.->|read by| TP
    P -.->|read by| RUN
    P -.->|read by| VER
```

The `before_implement` hook is deliberately **not optional**. The extension's own manifest explains why: spec-kit only waits for a hook whose `optional` flag is false, and an optional pre-hook would print its offer while `/speckit.implement` writes the whole feature in the same run — the exact failure the hook exists to prevent. The `run` command is the only one in the extension that writes tests and source; it ticks the `tasks.md` checkboxes for the behaviors it drives, so `/speckit.implement` then covers only what is left.

| Command | Writes | Key discipline |
| --- | --- | --- |
| `speckit.tdd.setup` | `tdd-profile.md`, constitution principle | Proves every command by running it; never guesses |
| `speckit.tdd.plan` | `tdd/test-list.md`, reorders `tasks.md` | Behaviors come from the spec, not the code |
| `speckit.tdd.run` | tests, source, `tdd/cycle-log.md`, task ticks | One behavior per cycle; red recorded before green |
| `speckit.tdd.verify` | `tdd/verification.md`, remediation tasks | Reads cold; fails closed; never fixes what it finds |

Sources: [extension.yml](.specify/extensions/tdd/extension.yml#L20-L54), [extensions.yml](.specify/extensions.yml#L29-L75), [speckit.tdd.run.md](.specify/extensions/tdd/commands/speckit.tdd.run.md#L53-L88), [README.md](.specify/extensions/tdd/README.md#L45-L59)

## The Stack Profile and the Constitution: The Two Preconditions

Two files make the loop honest before any behavior is written. The **stack profile** (`.specify/memory/tdd-profile.md`) records the exact, *verified* commands the loop runs — single test, suite, coverage, mutation — one entry per detected stack. Its frontmatter is machine-readable, and its body records the conventions a test author must match: the exemplar file per test kind, the shared helpers to reuse, and the constraints to respect. The profile is a hard precondition: if it is missing, `plan`, `run`, and `verify` all stop and tell you to run `setup` first.

The profile for this repo is a Dart/`package:test` stack, and it captures the non-obvious traps that would otherwise corrupt the evidence. It records that `dart test -n "{name}"` **exits 0 on a non-matching name** — so the loop must treat "No tests ran." as red, never green — and that watch mode is unavailable in this `package:test` version. It also names the only double pattern (the production `InMemoryPermissionAdapter`, no mocking library) and the one shared helper (`getItForTest()`), so a hand-rolled equivalent is flagged as a smell rather than accepted.

The **constitution** (`.specify/memory/constitution.md`) is the second precondition, and it is where TDD stops being a convention and becomes a rule. Its `PRINCIPLE_III (Test-First, NON-NEGOTIABLE)` states that every behavior change is driven by a test that failed first, that test tasks are not optional, that tests are never weakened to reach green, and that test strength is verified rather than assumed. The `setup` command proposes this principle and applies it only with explicit approval — because a constitution that contradicts TDD would make the next session that skips tests "behave correctly by the project's own definition."

| Precondition | Path | Consequence if absent |
| --- | --- | --- |
| Stack profile | `.specify/memory/tdd-profile.md` | `plan`/`run`/`verify` stop; commands would be guesses |
| Constitution principle | `.specify/memory/constitution.md` | Test-first is optional, not enforced |

Sources: [tdd-profile.md](.specify/memory/tdd-profile.md#L1-L28), [tdd-profile.md](.specify/memory/tdd-profile.md#L53-L91), [constitution.md](.specify/memory/constitution.md#L16-L31), [speckit.tdd.setup.md](.specify/extensions/tdd/commands/speckit.tdd.setup.md#L164-L184)

## Reading the Verification Verdict

The `verification.md` report is the cold-context grade, and it fails closed: when evidence is missing, the verdict is never "pass by default." Behaviors are classified `PROVEN`, `LIKELY`, `TEST_AFTER`, `NO_TEST`, or `NOT_APPLICABLE`, and the feature receives one of three verdicts. The `001-permission-port` report is a `PASS` — all 26 behaviors `PROVEN`, zero `HIGH` smells, all 8 FRs covered through the real public API, and mutation testing at 100% killed (25/25, quality A) across the seven behavior-bearing source files.

| Verdict | Conditions (abridged) |
| --- | --- |
| `PASS` | Every behavior `PROVEN`/`LIKELY`; no `HIGH` smells; every criterion has an end-to-end test; no survivor inside a `DONE` behavior |
| `PASS_WITH_GAPS` | No `HIGH` smells and no untested criteria, but some evidence is weak (e.g. `LIKELY`, mutation unmeasured) |
| `FAIL` | Any `HIGH` smell, any `TEST_AFTER`/`NO_TEST` behavior, any weakened test, any untested criterion, or a surviving mutant in a `DONE` behavior |

The audit reads three independent sources and lets them disagree in a fixed order: the cycle log is self-reported, git history shows the true order of changes, and the files as they stand show what is actually asserted — history wins over the log, and the files win over both. This is why a squashed history that cannot prove ordering yields `LIKELY`, not `PROVEN`, and why the auditor is forbidden from fixing anything it finds. For the full field-by-field reading of these records and the mutation procedure, see [Test-First Evidence: Cycle Logs, Mutation Testing, and Verification Records](24-test-first-evidence-cycle-logs-mutation-testing-and-verification-records).

Sources: [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L46-L64), [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L189-L204), [001-permission-port/tdd/verification.md](specs/001-permission-port/tdd/verification.md#L1-L31)

## Where to Go Next

Now that the specification-to-evidence pipeline is clear, the natural next steps follow the repository's own structure. To see how the artifacts are checked mechanically before a change ships, read [Verifying Changes Locally Without GitHub Actions](8-verifying-changes-locally-without-github-actions) and then [CI Anatomy: Member Matrix, Dry Runs, and Override Stripping](27-ci-anatomy-member-matrix-dry-runs-and-override-stripping). To understand the multi-agent rules that govern who may claim a spec's tasks and how work clones are isolated, continue to [Agent Ground Rules: PR Pool, Dependencies, and Work Clones](10-agent-ground-rules-pr-pool-dependencies-and-work-clones). And to see the test doubles and suite structure that the profile's conventions describe in practice, read [Test Strategy: In-Memory Doubles, Widget Tests, and Device Integration Tests](23-test-strategy-in-memory-doubles-widget-tests-and-device-integration-tests).