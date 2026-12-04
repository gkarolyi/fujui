# fujui

Native SwiftUI recipe workspace for **macOS 15+**, using [FujiKit](https://github.com/maam00/fujikit) through Swift Package Manager. First milestone: mock-only A/B layout comparison.

## Run

Xcode must be selected (`xcode-select -p`). The generated Xcode project and SPM lockfile are committed; no project generator is required to build.

```sh
make build
make launch VARIANT=A WIDTH=1000  # slot sidebar
make launch VARIANT=B WIDTH=680  # recipe library, narrow
make test                       # non-visual unit tests only
```

Launch opens a fresh process with `--mock --variant A|B --width <points>`. Close the previous instance when comparing separate launches, or use the in-app A/B control. Default size is 1000×760 points; minimum content size is 680×700. Width describes content, excluding window decoration.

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

`make test` additionally creates a timestamped `.xcresult` under `.build/`, so successive runs do not conflict. Override `RESULT` with a **new** path if desired.

To regenerate after editing `project.yml`, use `make generate` (requires [mise](https://mise.jdx.dev/); pins XcodeGen 2.48.0). Ordinary builds do not need mise.

## Compare the same flow

1. Select **C3 · Everyday** from either layout.
2. Change **Film simulation** from **Provia** to **Classic Chrome**.
3. Choose **Review change** to see original and draft side by side.
4. Choose **Cancel**. Provia and the entire original recipe are restored.

The slot identity and clean/unsaved state stay in the editor header. Review is inline, not a sheet. While a draft is dirty, changing slots is disabled; A/B switching remains available and preserves the selection, draft, and review. There is deliberately no save/apply-to-camera action.

- **A · Slots:** all seven slots in a vertical rail, with more vertical space for editing.
- **B · Library:** adaptive cards emphasize browsing the recipe collection, with less vertical editor space.

These are two presentations of the **same seven recipes**, not separate datasets. Recipes are illustrative fixtures, not official Fuji recipes or verified film emulations.

## Structure and safety

- `fujui/RecipeStore.swift`: FujiKit `Recipe` values, immutable originals, isolated draft and cancellation.
- `fujui/ComparisonView.swift`: small A/B shell; shared state lives above both presentations.
- `fujui/SlotLayouts.swift`: independent sidebar and library presentations.
- `fujui/RecipeEditor.swift`: shared editing, review, status and cancellation UI.
- `fujuiTests/`: non-visual state tests, including full recipe equality after cancellation.
- `fujuiUITests/`: deferred native interaction tests for A/B × normal/narrow plus switching variants mid-review.

FujiKit is pinned to `114c619ada6543d0ee6f701762207d8ce04f544f`. The app imports its recipe types only. No USB, Bluetooth, network or camera transport is constructed. App Sandbox is enabled with no hardware/network entitlements. **All launches are mock-only**, even without `--mock`; there is no real mode. Drafts are not persisted.

## Verification status

Build and two non-visual unit tests pass on Xcode 27.2 / macOS 27.2.1. Tests cover full C3 restoration, all-seven originals unchanged, dirty selection protection, and A/B draft/review preservation. Deployment target is macOS 15; an actual macOS 15 runtime has not been tested.

**Visual/native UI verification is deferred at the user's request.** No screenshots or recording of the implemented app are delivered. Normal/narrow clipping, focus behavior and UI accessibility queries are not yet verified. Before that request, an initial UI runner attempt stopped at macOS's UI Automation authentication prompt, before any UI test executed.

For later, explicit opt-in only:

```sh
make ui-test RESULT=.build/UI-FirstRun.xcresult
make evidence RESULT=.build/UI-FirstRun.xcresult
```

The separate `fujui-UI` scheme requires an unlocked graphical Mac session and macOS approval of XCTest UI Automation. Tests are authored to select C3, change simulation, review, cancel and navigate away/back; attachments are named by variant, width and step (original → draft → review → cancelled). Exported attachments form a frame sequence under `evidence/captures`. These tests compile but are **not yet validated by execution**. The default `fujui` scheme and `make test` exclude them.
