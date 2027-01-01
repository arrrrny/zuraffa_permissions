# Workaround: zuraffa_codegen ambiguous-Field import blocks the proof/tdd pins (dev.51/71+ do not compile)

- Issue: https://github.com/arrrrny/zuraffa_codegen/issues/2654
- Reported: 2027-01-01

## Why
`zuraffa_codegen` 8.0.0-dev.51 (and 8.0.0-dev.71+) fail to compile with a
duplicate `Field` import in their own `lib/src/self_host/testing_factory.dart`
— `package:code_builder/src/specs/field.dart` vs
`package:zorphy_annotation/src/query/field.dart`. The workspace gate pins the
CLI for `zfa proof check` / `zfa tdd verify`, so pinning to a version that
carries this error turns the gate red with no repo change. dev.70 is the
newest compiling proof version and dev.71 the newest compiling version that
ships the `tdd verify` entrypoint; the ambiguity itself is tracked upstream
in #2654 (OPEN).

## What
`.github/workflows/ci.yml` pins `zfa proof check` to 8.0.0-dev.70 and
`zfa tdd verify` to 8.0.0-dev.71 (explicit activation per step). Those pins
are the workaround; the upstream bug remains open in #2654.

## Proper implementation plan
When zuraffa_codegen ships a release with the `Field` ambiguity resolved
(#2654 closed), bump both pins to that release and drop this workaround.

## Exit criteria
`zfa proof check` and `zfa tdd verify` green on a zuraffa_codegen release that
fixes #2654, at which point the pins move to that release and this entry is
removed.