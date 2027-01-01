# Workaround: pin zuraffa_codegen to 8.0.0-dev.70 (self_host world broken in dev.51 / dev.71–74)

- **Why**: the `zfa proof check` CI gate fails because the pinned
  `zuraffa_codegen 8.0.0-dev.51` ships a broken self-host world —
  `lib/src/self_host/testing_factory*.dart` pull `Field` from both
  `package:code_builder/src/specs/field.dart` and
  `package:zorphy_annotation/src/query/field.dart`, making `Field` ambiguous,
  so the CLI cannot compile and `zfa proof check` exits 1. The same collision
  breaks `pub global activate` for 8.0.0-dev.71/72/73/74. `8.0.0-dev.70` is
  the newest clean version (activates; `zfa proof check` passes 0/0).
- **What**: `.github/workflows/ci.yml` `zfa proof check` step pins
  `zuraffa_codegen 8.0.0-dev.70` instead of the broken `8.0.0-dev.51`.
- **Tracking issue**: https://github.com/arrrrny/zuraffa_codegen/issues/2670
- **Proper implementation plan**: once zuraffa_codegen fixes the duplicate
  `Field` import (alias one import / fully-qualified references) and publishes
  a clean 8.0.0-dev.71+, re-pin the CI step to that version and remove this
  workaround. Until then the pin to the newest clean release is the standing
  fix.
- **Exit criteria**: a zuraffa_codegen release with a compiling self-host
  world (≥ 8.0.0-dev.71 fixed, or any version where `pub global activate`
  succeeds and `zfa proof check` passes) is available; re-pin to it, verify
  `zfa proof check` green, and delete this file plus the `WORKAROUND`
  marker in `.github/workflows/ci.yml`.