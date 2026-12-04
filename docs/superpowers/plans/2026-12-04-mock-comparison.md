# fujui Mock Comparison Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build and visually verify two native mock-only recipe layouts with cancellable C3 edits.

**Architecture:** One observable store owns immutable originals, selection and draft. A/B presentation views consume the same store and shared editor. FujiKit supplies recipe types only; there is no transport or hardware code.

**Tech Stack:** SwiftUI, Swift 6, macOS 15+, FujiKit SPM, XcodeGen, XCTest/XCUITest, xcodebuild.

---

### 1. Reproducible project and failing tests
- [ ] Create `project.yml`, `.gitignore`, and `Makefile`; pin FujiKit revision `114c619ada6543d0ee6f701762207d8ce04f544f`.
- [ ] Create `fujuiTests/RecipeStoreTests.swift`: assert seven fixtures, C3 Provia, draft change leaves originals unchanged, cancel restores full equality.
- [ ] Create `fujuiUITests/ComparisonTests.swift`: native interaction at A/B × normal/narrow, screenshot attachments at original/draft/review/cancelled, assert C3 identity and status throughout.
- [ ] Generate with `mise x aqua:yonaskolb/XcodeGen@2.48.0 -- xcodegen generate`; run `make test` to observe missing implementation failures.

### 2. Shared model and native views
- [ ] Create `fujui/RecipeStore.swift` with seven realistic FujiKit Recipe fixtures and isolated draft. Selection cannot change while dirty; cancellation restores selected original.
- [ ] Create `fujui/FujuiApp.swift` and `fujui/ComparisonView.swift`: stable A/B shell, mock banner, A sidebar, B adaptive cards, shared editor and inline before/after review. Minimum content width 680, default 1000; accept `--variant` and `--width` launch flags.
- [ ] Run `make test`; fix implementation until unit and UI tests pass.

### 3. Actual-window verification and evidence
- [ ] Export XCUITest screenshot attachments with `xcrun xcresulttool export attachments`; inspect original, draft, review and cancelled images at both widths and variants using image reads.
- [ ] Fix clipping/focus issues; rerun tests and regenerate evidence from final build.
- [ ] Add `README.md` with build/launch/test commands, mock safety boundaries, evidence index and A/B tradeoffs. Commit source, dependency lock, evidence, and verification results.

No real hardware or additional product features in this milestone.
