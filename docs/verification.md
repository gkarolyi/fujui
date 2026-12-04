# Verification — mock comparison

Environment: Xcode 27.2 (27B52), macOS 27.2.1, Apple Silicon. Minimum deployment target: macOS 15.

## Executed

- `make generate`: XcodeGen 2.48.0 generated both shared schemes successfully.
- `make build`: BUILD SUCCEEDED.
- `make test`: TEST SUCCEEDED, 2 tests, 0 failures.
  - Result: `.build/TestResults-20261204-134200.xcresult` (local, ignored by git).
  - Full equality checks cover the entire selected FujiKit Recipe and all seven original recipes, not just film simulation.
  - Dirty drafts prevent switching slots; A/B change preserves draft and review.
- `xcodebuild -project fujui.xcodeproj -scheme fujui-UI -destination 'platform=macOS' -derivedDataPath .build/DerivedData build-for-testing`: TEST BUILD SUCCEEDED. This compiled the UI tests without executing them.
- `git diff --check`: no whitespace errors.
- Source inspection: no camera transports, discovery or connection calls in app source.

## Test-first evidence

The first model test run with a deliberately no-op `cancel()` failed both tests (five assertions), including full-recipe inequality after cancellation and slot selection remaining locked. Implementing draft reset and clearing review made both tests pass.

## Deferred / not claimed

The initial native UI runner attempt timed out at macOS's “XCTest is trying to Enable UI Automation” authentication prompt, before any UI test executed. The user then requested no visual tests for now. No subsequent UI execution, app screenshot capture or visual inspection was performed. Only the system prompt was inspected to diagnose the earlier timeout; it is not included as app evidence.

The A/B normal/narrow interaction tests are authored and compile successfully, but their accessibility queries and behavior are unverified. No app screenshots, recording or frame sequence are delivered yet. No claim is made about absence of clipping or focus glitches. Actual macOS 15 runtime compatibility is also untested.

Xcode emitted AppIntents metadata-extraction warnings (the app does not use AppIntents) and the test-host logged an unavailable `com.apple.linkd.autoShortcut` service. These did not fail the build or tests; they are not application feature errors.
