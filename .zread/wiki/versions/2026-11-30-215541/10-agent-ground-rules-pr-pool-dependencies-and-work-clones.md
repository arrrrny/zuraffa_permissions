This page documents the **non-negotiable operating rules** an agent (human or automated) must follow when it touches this repository: who owns a pull request, how a wait is expressed, where a defect must be fixed, and where work is allowed to happen on disk. These rules live in a single, deliberately delimited block at the top of `AGENTS.md`, and they exist because the repository is one member of a larger **fleet** — five federated packages sharing one version number, driven by a local review pipeline rather than by hand. Read this page after you understand the [Monorepo Layout: Five Packages and Their Responsibilities](7-monorepo-layout-five-packages-and-their-responsibilities) and [Verifying Changes Locally Without GitHub Actions](8-verifying-changes-locally-without-github-actions); it explains the *process* those two pages assume.

Sources: [AGENTS.md](AGENTS.md#L1-L16), [AGENTS.md](AGENTS.md#L39-L45)

## The Rule Stack: Fleet First, Repo Second

Every rule in this repository is layered, and the layering has a strict precedence order. The HTML-comment-delimited block at the very top of `AGENTS.md` is a **pointer**, not a rule set: before applying anything below it, an agent must load `~/.agents/AGENTS.md`, the fleet-level file synced three times a day from `arrrrny/skills`. That file owns the fleet-wide hard rules — the skills-sync obligation on every merge-PR task, the English-only response rule, the exact spelling of the GitHub account, and the machine bootstrap contract. Future fleet-wide changes are made **once** in that file, never by editing every repo, and where the two files disagree the fleet file wins *unless the repo file is more restrictive*.

```mermaid
flowchart TD
    F["~/.agents/AGENTS.md<br/>fleet rules (synced 3x/day)"] -->|wins on conflict| R["AGENTS.md<br/>repo rules"]
    F -.->|more restrictive repo rule wins| R
    R --> M["Misfire rule<br/>(hardcoded top rule)"]
    R --> P["Pool PR rule"]
    R --> D["Dependency rule"]
    R --> C["/tmp clone rule"]
    R --> L["Local CI + concurrency + bump rules"]
```

The practical consequence for a contributor: if a rule you remember seems missing here, check the fleet file before assuming the repository is unruled — and never "fix" a fleet rule by patching this repo's copy.

Sources: [AGENTS.md](AGENTS.md#L1-L16), [AGENTS.md](AGENTS.md#L19-L22)

## The Misfire Rule: Stop, Report, Work Around, Annotate

The single highest-priority rule in the file is the **Zuraffa misfire rule**, marked `HARD, NON-NEGOTIABLE — HARDCODED TOP RULE`, and it takes precedence over everything else on this page. On *any* misfire — a test failure, a compilation error, a runtime crash, unexpected output — the agent stops immediately on the **first** misfire, reports it to the relevant GitHub repository with the failing command, expected versus actual output, and root cause, continues with an explicit workaround so the task can pass, and leaves a code comment naming the workaround and linking the issue. The rule is symmetric: a zuraffa-related misfire goes to `arrrrny/zuraffa`, a repository-related misfire goes to this repo's issue tracker.

| Misfire class | Report target | Required artifacts |
| --- | --- | --- |
| Related to zuraffa | `arrrrny/zuraffa` | Command, expected vs actual, root cause, workaround comment + issue link |
| Related to this repo | This repository's GitHub | Command, expected vs actual, root cause, workaround comment |

The rule's closing sentence is the part most often skipped: never skip a misfire and never rationalize it away. A rationalized misfire is precisely the failure mode that a red CI check would otherwise have caught — which is why the next rule exists.

Sources: [AGENTS.md](AGENTS.md#L19-L37)

## The Forklift Pool Owns the PR

Every pull request in these repositories is reviewed by the **forklift pool** (`arrrrny/forklift`, the local PR-review pipeline). The pool mints exactly three tasks, in this order, and that chain is the *only* sanctioned path from "PR opened" to "PR merged":

1. `PR review <repo>#<n>` — the automated review; it posts actionable findings on the PR.
2. `Apply review fixes <repo>#<n>` — one fixes round, pushed onto the PR's branch.
3. `Merge PR <repo>#<n>` — the merge itself; the task **refuses** while reviewer findings are still unaddressed.

```mermaid
flowchart LR
    O["PR opened"] --> T1["PR review<br/>(posts findings)"]
    T1 --> T2["Apply review fixes<br/>(one round, pushed)"]
    T2 --> T3["Merge PR<br/>(refuses if findings open)"]
    T3 --> M["merged"]
    O -.->|"hand merge"| X["fixes task killed:<br/>'#n is closed — cancelled'"]
    X -.->|"findings dropped"| Y["no owner"]
```

**Never merge or close a PR by hand, and never merge one because it "looks finished."** The failure mode is specific and worth internalizing: a hand merge lands the code while findings are still open, the pool's fixes task is then killed by its closed-PR guard — the dispatcher log reads `…#<n> is closed — cancelled, no agent started` — and every finding the review posted is dropped with nobody to own it. That is not a review; it is a race the pipeline cannot win.

### Reading the pool instead of the PR page

The three task rows are the source of truth, not the GitHub PR page. The board is a loopback HTTP endpoint, **IPv4-only** — never `localhost`:

```bash
curl -s http://127.0.0.1:8888/tasks \
  | jq -r '.[] | select(.title | test("PR review|Apply review fixes|Merge PR")) \
          | [.title, .status, .id] | @tsv'
```

| `status` value | Meaning for your PR |
| --- | --- |
| `queued` | Waiting for a lane; the only state a claim CAS can win |
| `running` | An agent is on it |
| `done` | Stage complete — the PR is done when the `Merge PR` row reads `done` |
| `failed` | Read the row's `errorMessage`, fix the cause, then requeue by relabelling (`POST /tasks/<id>/label`) |
| `needsInput` | The pool is blocked on a human decision |
| `cancelled` | The PR was **not** reviewed-and-fixed; treat as `failed` for diagnosis |
| `paused` | Deliberately held |

An agent's correct posture is to **wait** — poll the board until the `Merge PR` row is terminal. Everything else is the pool's job: it drives the review, the fixes round, and the merge.

Sources: [AGENTS.md](AGENTS.md#L39-L81)

## Waiting Is a Status: `locked`

Some work cannot start until other work lands, and the pool models that wait as a **status**, not as a retry loop. A task whose declared dependencies have not departed their last stops sits in **`locked`**. It is born locked when the hold already exists at mint; otherwise the pool's **30-second dependency sweep** locks it and stores the reason on the row as `dependency lock: …`.

The lock is **structural**, which is the part agents most often try to defeat. The claim CAS wins `queued` rows only, so no agent decision, no force-start marker, and no settings row can put a locked row on a lane. Exactly two things move it:

- the sweep's release (`locked -> queued`), one cycle after the dependency departs its last stop;
- the operator's `POST /tasks/<id>/dependencies` — an **empty list clears the set and releases at once**.

| Transition | Trigger | Who may do it |
| --- | --- | --- |
| `→ locked` (at mint) | `Depends on:` in the issue body, `--depends-on`, or `dependencies` on `POST /tasks` | Whoever files the issue |
| `→ locked` (after mint) | 30s dependency sweep detects an unmet hold | The pool |
| `locked → queued` | Dependency departs its last stop, next sweep cycle | The pool |
| `locked → queued` (immediate) | `POST /tasks/<id>/dependencies` with an empty list | The operator |

So: never try to "just start" a locked task, and never cancel one because it looks stuck. Waiting is the pool's decision and the row is doing exactly what it was told.

### Declare the dependency at issue time

The declaration is a single line in the issue body — `Depends on: owner/repo#123` — or `./ingest.sh --depends-on "owner/repo#123, owner/other#9"`, or the `dependencies` field on `POST /tasks`. Any of these makes the minted task **born locked**, closing the window in which an agent could claim work whose prerequisite has not landed. When you file the issue that unblocks another, say so in the blocker's body *and* in the dependent's `Depends on:` line.

Sources: [AGENTS.md](AGENTS.md#L83-L115)

## Fix It Once, at the Package Level

**We own this ecosystem.** A defect in a shared package is fixed **in the package**, once — never patched around in each consumer. If a `zuraffa_*` package needs a capability, the capability lands in the framework package; if a bug reproduces in a base package, the fix belongs there and the dependents simply consume the release. Two corollaries make the rule operational: a fix that lands only in one app is an **incomplete fix** and must be ported down to the package that owns the behaviour; and when a change spans repositories, the cross-repo edge is expressed as a `Depends on:` declaration so the consumer's task stays `locked` until the package's PR merges.

This is the same discipline the monorepo already enforces structurally. In-family dependencies point in one direction only, and `scripts/check_fleet_versions.sh` fails the build — naming the offending member — unless every member's version equals the fleet version, every in-family constraint reads `^<fleet version>`, and the README install guide shows that version. A consumer-side patch would be invisible to that gate; a package-level fix is exactly what it validates.

Sources: [AGENTS.md](AGENTS.md#L117-L133), [check_fleet_versions.sh](scripts/check_fleet_versions.sh#L1-L13)

## Work in a `/tmp` Clone — Never in `~/Developer`

Every piece of work on a PR or an issue happens in **its own clone under `/tmp`**, and that clone dies with the task:

```bash
git clone https://github.com/<owner>/<repo>.git /tmp/<repo>-<pr-or-issue>
```

Two prohibitions carry the rule. Never clone into `~/Developer`: a clone left there is indistinguishable from the primary checkout, and the next agent cannot tell which tree is authoritative. Never clone into the forklift checkout: a bare repository slug as the clone target is how a stray checkout ends up nested inside the repo root. The pool's own lanes already mint their clones this way — `/tmp/fix-pr-<n>`, `/tmp/review-pr-<n>`, `/tmp/issue-<n>`, … — and remove them when the task settles.

```mermaid
flowchart TD
    A["Task starts"] --> B{"Own clone under /tmp?"}
    B -- "no: ~/Developer" --> X1["indistinguishable from<br/>primary checkout"]
    B -- "no: forklift checkout" --> X2["stray checkout nested<br/>inside repo root"]
    B -- "yes" --> C["/tmp/&lt;repo&gt;-&lt;pr-or-issue&gt;"]
    C --> D["branch / fix / verify"]
    D --> E["PR opened → pool owns it"]
    E --> F["task settles → clone removed"]
```

### The worktree trap

The Spec Kit `bug` and `chore` extensions both offer branch isolation, and their **worktree** mode resolves a *sibling* path: `git worktree add ../<repo>-<BUG_SLUG> -b <prefix>/<BUG_SLUG>` (and the `chore` equivalent with `<CHORE_SLUG>`). Run from a primary checkout in `~/Developer`, that lands the isolated tree right beside the primary checkout — the exact condition the `/tmp` rule forbids. The resolution is ordering, not a different tool: **make the `/tmp` clone first, then run the extension inside it**, so `../<repo>-<slug>` resolves under `/tmp`. Prefer `--branch` when you only need isolation; the repo's `.gitignore` already ignores a `worktrees/` directory, which tells you worktrees are an anticipated but contained mechanism.

| Isolation mode | Command shape | Resolves to | Verdict under fleet rules |
| --- | --- | --- | --- |
| `--branch` (bug/chore) | `git checkout -b fix/<slug>` | Current clone | Safe in a `/tmp` clone |
| `--worktree` (bug/chore) | `git worktree add ../<repo>-<slug>` | Sibling of cwd | Safe **only** if cwd is the `/tmp` clone |
| Feature branch (git ext.) | `create-new-feature-branch.sh --json --short-name …` | Current clone | Required before `speckit.specify` (non-optional hook) |

Local CI reinforces the same boundary from the other side: a workflow step that would `git clone` over an existing checkout *outside* the repository root is **skipped loudly** rather than run, because cloning over a sibling would move someone else's `HEAD`. `--allow-outside-clone` overrides that guard, and under the fleet rules you should never need to.

Sources: [AGENTS.md](AGENTS.md#L135-L151), [speckit.bug.fix.md](.specify/extensions/bug/commands/speckit.bug.fix.md#L76-L83), [speckit.chore.implement.md](.specify/extensions/chore/commands/speckit.chore.implement.md#L51-L58), [local_ci.sh](scripts/local_ci.sh#L1263-L1274), [.gitignore](.gitignore#L9-L9)

## The Remaining Fleet Guards

Three further rules in the same block are short enough to state together, and each one closes a gap the PR rules leave open.

**Test concurrency is capped at 2.** One un-capped `flutter test` fan once starved the shared host's services (load 260; `arrrrny/forklift#176`). There is **no config-file knob** for `flutter test` — it ignores `dart_test.yaml` entirely, its only test-config file being the `flutter_test_config.dart` execution hook — so the flag is the only lever and must be passed every time: `flutter test --concurrency=2` or `dart test -j 2`. The repository's workflow carries the same flags in its `test` steps, and a repo whose `dart_test.yaml` sets `concurrency: 2` should still pass the flag when overriding.

**Publishing without a dependency bump is a no-op.** Before any release, resolve the lockfile and align the *declared* constraints to what actually resolved — a `pubspec.yaml` saying `^7.3.8` next to a resolved `7.4.2` only guarantees the next machine resolves differently. Then run `dart pub outdated`: any package that *could* be upgraded but was not is **chore material**, and the publish continues while you file a GitHub chore issue naming the package, current and available versions, and whether a constraint or a transitive pin holds it. A `dart pub upgrade` that changes nothing is a signal, not a success.

**CI red means nothing here.** GitHub Actions is billing-blocked on the private remotes — every run ends in roughly three seconds with zero steps executed — so the real gate is `./scripts/local_ci.sh`, covered in full by [Verifying Changes Locally Without GitHub Actions](8-verifying-changes-locally-without-github-actions).

| Guard | Failure it prevents | Where it is enforced |
| --- | --- | --- |
| Misfire rule | Silent workarounds with no issue and no trace | `AGENTS.md`, top of file |
| Pool PR chain | Hand merges that orphan review findings | Forklift pool + `127.0.0.1:8888` |
| `locked` status | Claiming work whose prerequisite has not landed | Pool dependency sweep (30s) + claim CAS |
| Package-level fix | Consumer-side patches that leave the base broken | `check_fleet_versions.sh` + review |
| `/tmp` clone | Stray or ambiguous checkouts | Agent rule + `local_ci.sh` clone guard |
| Concurrency = 2 | Host starvation on the shared machine | Workflow steps + `dart_test.yaml` |

Sources: [AGENTS.md](AGENTS.md#L217-L237), [AGENTS.md](AGENTS.md#L239-L279), [test.yml](.github/workflows/test.yml#L81-L92), [local_ci.sh](scripts/local_ci.sh#L1-L8)

## Putting It Together: One Task, End to End

The rules compose into a single loop. The diagram below is the path a change actually takes in this repository, with the rule that governs each hop.

```mermaid
flowchart TD
    S["Issue filed<br/>(+ 'Depends on:' if blocked)"] --> L{"dependencies met?"}
    L -- "no" --> LK["task: locked<br/>(do not force-start)"]
    LK -->|"sweep releases"| L
    L -- "yes" --> CL["clone to /tmp/&lt;repo&gt;-&lt;issue&gt;"]
    CL --> BR["feature branch<br/>(non-optional pre-specify hook)"]
    BR --> SP["specify → plan → tasks"]
    SP --> TD["tdd.run: red → green → refactor<br/>(non-optional pre-implement hook)"]
    TD --> CI["./scripts/local_ci.sh"]
    CI -->|"red"| MS["misfire rule:<br/>stop, report, workaround"]
    MS --> CI
    CI -->|"green"| PR["open PR (gh pr create)"]
    PR --> P1["pool: PR review"]
    P1 --> P2["pool: Apply review fixes"]
    P2 --> P3["pool: Merge PR"]
    P3 --> CLN["clone removed"]
```

Note where the hard rules sit: the `before_specify` hook (`speckit.git.feature`) and the `before_implement` hook (`speckit.tdd.run`) are both `optional: false`, so spec-kit blocks on them rather than printing an offer. The TDD loop's own hard rule 5 — never push, merge, or commit to a shared branch — is the in-loop expression of the pool rule, and the constitution's `PRINCIPLE_III (Test-First, NON-NEGOTIABLE)` is what makes the red-before-green requirement binding rather than advisory.

Sources: [extensions.yml](.specify/extensions.yml#L29-L40), [extensions.yml](.specify/extensions.yml#L85-L93), [speckit.tdd.run.md](.specify/extensions/tdd/commands/speckit.tdd.run.md#L70-L73), [constitution.md](.specify/memory/constitution.md#L16-L31), [speckit.bug.pr.md](.specify/extensions/bug/commands/speckit.bug.pr.md#L57-L64)

## Where to Go Next

With the ground rules in hand, the natural next step is to see the machinery they protect. To understand how a specification becomes an evidence trail before any of this runs, read [Spec-Driven Development: Specs, Tasks, and TDD Records](9-spec-driven-development-specs-tasks-and-tdd-records). To see the local gate that a PR must pass, read [Verifying Changes Locally Without GitHub Actions](8-verifying-changes-locally-without-github-actions), and for the CI job matrix that gate reproduces, [CI Anatomy: Member Matrix, Dry Runs, and Override Stripping](27-ci-anatomy-member-matrix-dry-runs-and-override-stripping). Because the package-level fix rule and the release flow are two views of the same fleet structure, follow with [Mono Versioning and Fleet Parity Enforcement](25-mono-versioning-and-fleet-parity-enforcement) and [Release Pipeline: Preparation, Publish Order, and Post-Publish Steps](26-release-pipeline-preparation-publish-order-and-post-publish-steps) — the latter documents `push_to_master.sh`, which is the *release* merge path and is entirely separate from the pool's PR merge.