# fujui mock comparison — approved design

Native macOS 15+ SwiftUI application, developed in this repository with git.

## Scope
A small A/B shell selects A (slot sidebar) or B (recipe library). Separate presentation views share one in-memory store of seven FujiKit Recipe values, a selected slot, and an isolated draft. Switching variants preserves selection, draft, and review state. Slot changes are disabled during a dirty edit to prevent accidental draft loss. No persistence, hardware discovery, transport construction, or camera writes.

C3 is Everyday Provia. The milestone changes only film simulation from Provia to Classic Chrome, reviews the original and draft values, and cancels. The entire original recipe remains unchanged. Slot number, name, and unsaved status remain visible in editor and review. Mock status is always explicit. Recipes are plausible illustrative fixtures, not official film emulations.

## Layouts
A: compact slot sidebar with recipe names and simulations; shared editor on the right.
B: adaptive recipe-card library above the same editor. No duplicate recipe collection or editor logic.
An unobtrusive A/B segmented control is the comparison shell, not a product feature commitment.
At 1000×760 and 680×760, controls must stay reachable, text wrap, and recipe details scroll. No modal review: inline comparison retains context and avoids focus jumping to a new window.

## Scope update
The user subsequently requested no visual tests for now. Native UI execution, screenshot/recording delivery and normal/narrow visual inspection are deferred. Keep the UI tests authored and compile-checked in a separate opt-in scheme; run only builds and non-visual unit tests by default.

## Implementation and verification (original target; visual portion deferred)
FujiKit SPM dependency pinned to a revision and resolved lockfile committed. Use FujiKit Recipe and FilmSimulation directly, without constructing any transport. XcodeGen defines app, unit tests and XCUITests. Make targets wrap xcodebuild build/test and mock launch with variant/width arguments.
Unit tests compare all seven originals before and after cancellation. XCUITest selects C3, changes simulation, reviews before/after, cancels, navigates away/back, and checks original values for both variants at both widths. Native window screenshots attached at each stage and exported as a labeled frame sequence. A variant-switch test checks preservation of draft and selection. Inspect captured pixels and correct observed issues before delivery.
