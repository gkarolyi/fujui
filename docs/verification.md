# Verification — connected-camera rehearsal

Environment: Xcode 27.2 (27B52), macOS 27.2.1, Apple Silicon. Minimum deployment target: macOS 15.

## Executed

- XcodeGen 2.48.0 generated both shared schemes successfully.
- `make build`: BUILD SUCCEEDED.
- `make test`: TEST SUCCEEDED, **13 tests, 0 failures**.
  - Latest result: `.build/TestResults-20261204-162345.xcresult` (local, ignored by git).
- `xcodebuild -project fujui.xcodeproj -scheme fujui-UI -destination 'platform=macOS' -derivedDataPath .build/DerivedData build-for-testing`: TEST BUILD SUCCEEDED. Compiled UI tests without executing them.
- `git diff --check`: no whitespace errors.
- Independent read-only review checked async guards, confirmation/uncertainty semantics, reconnect and mock-only construction; no high-signal defects found.

## Coverage

The two original cancellation/variant tests still pass. Eleven additional non-visual tests cover:

1. Real SDK mock connection, seeding all seven slots, cancellation without changing mock contents.
2. Apply requires connection and review.
3. Targeted C3 write, unchanged other six slots, pre-write C3 snapshot with original Provia.
4. Reconnect preserves confirmed contents and unsaved draft, without reseeding.
5. SDK no-camera and wrong-USB-mode failures.
6. SDK rejected-property report retains draft/baseline and marks uncertainty, even though SDK mock memory contains the requested recipe; cancel does not clear uncertainty.
7. SDK unplug during C3 write retains draft and backup and disables apply until reconnect; reconnect does not clear uncertainty.
8. A later confirmed retry clears uncertainty.
9. An empty report cannot confirm a write, even if an underlying mock write landed.
10. Cancellation of the async write task cannot confirm it or discard its draft.
11. Reentrant apply, selection, cancellation and disconnect are guarded while writing.

Concurrency tests use an explicit async gate rather than wall-clock sleeps/polling. They resume into the actual SDK mock operation. This gate is test-only.

## Test-first evidence

Before session implementation, tests failed to compile against missing API. After adding no-op async method shells, the 10 then-existing tests executed with **22 assertion failures**, while the two old tests passed. Implementing connection and apply made all ten pass. Three additional boundary/regression tests brought the suite to 13; all pass.

## What this evidence means

The success path uses a single real `MockCameraLink` instance end to end. It tests FujiKit's connection, recipe encoding, explicit slot targeting, backup callback and confirmation reporting—not only our in-memory editor.

SDK failure scenarios cannot be changed after construction, and unplug scenarios prevent seeding all seven slots. A test-only bridge therefore seeds a successful mock and forwards targeted writes to an actual SDK failure-scenario mock. These tests validate error/report handling, not continuous simulated camera memory or backup fidelity between the two instances. The README documents this limitation.

Mock successes do not prove real-camera compatibility. The app has no real transport construction, slot-read integration, capability negotiation or durable pre-write backup. Its pre-write snapshot is in memory only. Actual macOS 15 runtime compatibility is also untested.

## Deferred / not claimed

No visual/native UI test execution, app-window inspection, screenshot capture or recording occurred in this milestone, per the user's request. The existing UI tests only compile; clipping, focus behavior and accessibility queries remain unverified.

During the initial A/B milestone, the UI runner stopped at macOS's authentication prompt before any test executed. The user then deferred all visual testing. That remains in effect.

## Environment notes

Xcode emitted AppIntents metadata-extraction warnings (the app does not use AppIntents), and the unit-test host logged an unavailable `com.apple.linkd.autoShortcut` service. Neither failed builds or tests.

The initial `make generate` invocation triggered the existing mise auto-prune behavior, removing older installed croc 11.6.6, claude-code 2.1.332 and Rust 1.100.0 versions. No project code requested those removals. Subsequent project generation invoked the installed XcodeGen 2.48.0 binary directly to avoid further unrelated environment changes.
