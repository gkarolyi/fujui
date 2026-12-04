# Connected-camera Rehearsal Implementation Plan

> **For agentic workers:** Use executing-plans to implement this approved milestone task-by-task. No visual or hardware tests.

**Goal:** Exercise real FujiKit MockCameraLink connection and targeted-write APIs through the slots UI.

**Architecture:** RecipeStore owns a CameraLinking dependency whose production construction is exclusively MockCameraLink. Its recipes become last-confirmed simulated contents, separate from draft. Connection bootstraps seven fixtures exactly once through the successful mock; reconnect preserves session contents. Mock disconnect state is tracked explicitly because its disconnect method emits no state event. No generic hardware factory is added.

**Tech Stack:** SwiftUI, Observation, Swift 6, FujiKit pinned SPM, XCTest.

## Approved scope and decisions

- A is the normal presentation. The existing comparison shell is visible only with `--compare-layouts` (or explicit `--variant B`).
- Initially disconnected; Connect shows searching, seeds C1–C7 once, then shows `X100VI · Simulated camera`. Fixtures are explicitly labeled seeded, not read from hardware.
- Connect/disconnect, apply and fixture bootstrap are serialized. Selection, draft editing and cancellation are disabled while busy. Drafts survive disconnect/reconnect.
- Apply is available only in review, when connected and dirty. Use `load(placements: [.init(slot: selectedIndex + 1, recipe: draft)], protectedSlots: [], onBackup: ..., onSlot: ...)`, never sequential `load(looks:)` for a user edit.
- Preserve the returned pre-write SlotBackup in memory only; file backup/restore is out of scope. This session is not safe to use with a real transport.
- Only a clean report for the exact requested slot confirms an update. Partial or failed operations preserve the draft and last-confirmed baseline, marking the slot unverified. Cancel discards the local draft but does not erase uncertainty or undo a write. Reconnect does not erase uncertainty. A later confirmed write clears it.
- FujiKit's rejecting mock stores the requested recipe even when it reports rejection. Never treat its slots dictionary as successful readback after an operation; use reports. The dictionary is used by tests to inspect the successful mock only.
- Integration failure tests may use a test-only CameraLinking wrapper: successful mock for bootstrap, real scenario-configured MockCameraLink for the targeted operation. This is necessary because its immutable failure scenarios prevent seeding an unplugged mock. Those tests validate error/report handling, not faithful camera-memory simulation.

## 1. Non-visual integration tests
Files: `fujuiTests/CameraRehearsalTests.swift`, existing `RecipeStoreTests.swift`.

- [x] Add tests before implementation. Expected interface: `RecipeStore(camera:)`, `await connect()`, `await disconnect()`, `await apply()`, `connection`, `operation`, `isBusy`, `canApply`, `unverifiedSlots`, `latestBackup`.
- [x] Assert disconnected apply performs no write; successful connect seeds all seven actual mock slots; C3 cancel leaves all seven mock slots unchanged; targeted apply updates only slot 3 and captures its pre-write backup.
- [x] Assert reconnect retains confirmed changes and a dirty local draft. Guard duplicate/in-flight requests, selection, cancellation and disconnect during a write.
- [x] Exercise actual `.noCamera`, `.needsUSBMode`, `.rejects(propID:)`, `.unplugged(atSlot: 3)` scenarios. Partial/failure must preserve draft and mark C3 unverified. Cancel must not falsely clear uncertainty.
- [x] Run `make test` to record missing API failures, then run behavioral tests against no-op async method shells before filling them in.

## 2. Session implementation
Files: `fujui/RecipeStore.swift`, new `fujui/CameraRehearsal.swift`.

- [x] Add explicit disconnected/searching/connected presentation state, operation result, and guarded async methods to the store.
- [x] Seed via `camera.load(looks: recipes)` once after connect; require clean, complete slot reports. Hide bootstrap's write states from user operation results. On failed bootstrap remain disconnected.
- [x] In apply snapshot selected index/draft before await, keep a synchronous thread-safe backup capture, and only update baseline after a clean exact-slot report. Partial and thrown errors retain the draft. No UI state mutation in Sendable callbacks.
- [x] Run `make test`; require old cancellation tests and all new integration tests to pass.

## 3. Slots UI and documentation
Files: `fujui/FujuiApp.swift`, `ComparisonView.swift`, `RecipeEditor.swift`, `SlotLayouts.swift`, `Makefile`, `README.md`, `docs/verification.md`.

- [x] Gate A/B shell behind development launch options. Add connection status and connect/disconnect action; label all states simulated.
- [x] Add apply in review, progress/result text and persistent unverified-state warning. Disable mutable controls during async operations. Preserve explicit cancel meaning.
- [x] Keep existing UI tests authored only; opt into comparison shell for their development checks. Do not execute them.
- [x] Run `make build`, `make test` and UI `build-for-testing` only; inspect diffs and document actual verification and mock limitations. Commit changes in current directory.

Future file backup/restore, clipboard import, base inheritance, real transport and visual inspection remain deferred.
