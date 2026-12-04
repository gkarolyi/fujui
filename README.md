# fujui

Native SwiftUI recipe workspace for **macOS 15+**, using [FujiKit](https://github.com/maam00/fujikit) through Swift Package Manager. Current milestone: **connected-camera rehearsal**, exclusively simulated.

## Run

Xcode must be selected (`xcode-select -p`). The generated project and SPM lockfile are committed; no project generator is required to build.

```sh
make build
make launch                     # slots workspace, 1000×760
make launch WIDTH=680            # narrow window
make test                       # non-visual tests only
```

The commands wrap:

```sh
xcodebuild -project fujui.xcodeproj -scheme fujui \
  -destination 'platform=macOS' -derivedDataPath .build/DerivedData build
open -n .build/DerivedData/Build/Products/Debug/fujui.app \
  --args --mock --variant A --width 1000
xcodebuild -project fujui.xcodeproj -scheme fujui \
  -destination 'platform=macOS' -derivedDataPath .build/DerivedData \
  test -only-testing:fujuiTests -parallel-testing-enabled NO
```

`make test` additionally creates a timestamped `.xcresult` under `.build/`, so successive runs do not conflict. Override `RESULT` with a **new** path if desired. Launch opens a fresh process; close the previous instance before relaunching. Each process has its own ephemeral simulated camera.

To regenerate after editing `project.yml`, use `make generate` (requires [mise](https://mise.jdx.dev/); pins XcodeGen 2.48.0), or `xcodegen generate` with that version installed. Ordinary builds do not need mise.

## Rehearse a camera edit

1. Choose **Connect simulator**. FujiKit's `MockCameraLink` connects as an **X100VI · Simulated camera**. The first connection seeds C1–C7 with illustrative recipes; these are not settings read from hardware.
2. Select **C3 · Everyday** and change **Provia** to **Classic Chrome**.
3. Choose **Review change** to compare the last-confirmed recipe with the local draft.
4. Choose **Cancel** to discard the draft without writing, or **Apply to simulator** to write **only C3** using FujiKit's targeted-placement API.
5. A confirmed result updates the local baseline; partial/failed results retain the draft and label the slot **unverified**.

Applying requires a connection, a changed draft and review. During connection/write operations mutable controls are disabled. Reconnecting preserves simulated contents and unsaved drafts; it does not reseed or establish readback of an uncertain slot. Cancel after a partial/failed write only discards the local draft—it cannot undo a camera write or clear uncertainty. A later confirmed apply clears that uncertainty.

The shipped simulator uses the success scenario. No-camera, wrong-USB-mode, property-rejection and unplugged-write scenarios are exercised by non-visual integration tests, not exposed as product settings.

## A/B development shell

Slots (A) is the chosen default. B remains available for development comparisons without cluttering the normal UI:

```sh
make launch COMPARE=1                 # expose A/B switch
make launch VARIANT=B WIDTH=680       # opt into library and comparison switch
```

`--compare-layouts` enables the switch; explicit `--variant B` also enables it. Both presentations share the same store, editor, selection, draft and review. Default size is 1000×760 points; minimum content size is 680×700. Width describes content, excluding window decoration.

## Structure and safety

- `fujui/RecipeStore.swift`: last-confirmed FujiKit recipes, draft, guarded asynchronous connection/apply, uncertainty and in-memory pre-write snapshot.
- `fujui/CameraRehearsal.swift`: connection/operation presentation states.
- `fujui/CameraConnectionView.swift`: explicitly simulated connection status and actions.
- `fujui/ComparisonView.swift`, `SlotLayouts.swift`: slots UI and opt-in A/B shell.
- `fujui/RecipeEditor.swift`: shared editing, review, result feedback and cancellation.
- `fujuiTests/`: non-visual state and SDK integration tests.
- `fujuiUITests/`: deferred native interaction tests, compile-checked only.

FujiKit is pinned to `114c619ada6543d0ee6f701762207d8ce04f544f`. Production construction uses **only `MockCameraLink`**. No USB, Bluetooth, network or real-camera transport is constructed. App Sandbox is enabled without hardware/network entitlements. All launches are simulated, even without `--mock`; there is no real mode.

FujiKit calls the pre-write backup callback before applying a slot. This rehearsal retains that snapshot **in memory only**, including on thrown write failure. It is not a durable backup feature. **Do not substitute a real CameraLink**: file backup persistence, hardware capabilities, real slot reads and recovery have not been implemented. File backup/restore, clipboard import and base-slot inheritance are future milestones.

### What the mock proves—and does not

Tests exercise the pinned SDK's actual connection, encoding, targeted load, backup callback and result semantics. They do not establish physical-camera compatibility. In particular:

- `CameraLinking` has no slot-reading API; initial recipes are seeded fixtures.
- `MockCameraLink.disconnect()` does not publish a disconnected state, so fujui tracks its own explicit lifecycle.
- The rejection mock records the requested recipe even when its report says a property was rejected. fujui trusts confirmation reports, not that dictionary, when advancing its baseline.
- SDK failure scenarios are immutable and can prevent initial seeding. A test-only bridge uses a successful SDK mock for bootstrap and a scenario-configured SDK mock for targeted operations. Those tests verify result/error handling, **not faithful continuity of camera memory or backup contents across the two mocks**. Success/backup tests use a single seeded mock end to end.
- Recipes and the latest backup are ephemeral. Relaunch starts a new rehearsal.

## Verification

See [`docs/verification.md`](docs/verification.md) for executed checks and limitations. Build and non-visual tests run locally; macOS 15 is the deployment target, not a separately tested runtime.

**No visual/native UI testing or captures are being performed**, as requested. Layout clipping, focus behavior and accessibility queries remain unverified. For later, explicit opt-in only:

```sh
make ui-test RESULT=.build/UI-FirstRun.xcresult
make evidence RESULT=.build/UI-FirstRun.xcresult
```

The separate `fujui-UI` scheme requires an unlocked graphical Mac session and approval of XCTest UI Automation. Its existing cancellation/comparison tests are authored and compile-checked but unvalidated by execution. The default scheme and `make test` exclude them.
