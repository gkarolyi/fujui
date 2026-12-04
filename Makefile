SHELL := /bin/bash
SCHEME ?= fujui
XCODEBUILD = xcodebuild -project fujui.xcodeproj -scheme $(SCHEME) -destination 'platform=macOS' -derivedDataPath .build/DerivedData
VARIANT ?= A
WIDTH ?= 1000
COMPARE ?= 0
RESULT ?= .build/TestResults-$(shell date +%Y%m%d-%H%M%S).xcresult

.PHONY: generate build launch test unit ui-test evidence

generate:
	mise x aqua:yonaskolb/XcodeGen@2.48.0 -- xcodegen generate

build:
	$(XCODEBUILD) build

launch: build
	open -n .build/DerivedData/Build/Products/Debug/fujui.app --args --mock --variant $(VARIANT) --width $(WIDTH) $(if $(filter 1,$(COMPARE)),--compare-layouts,)

test:
	$(XCODEBUILD) test -only-testing:fujuiTests -resultBundlePath $(RESULT) -parallel-testing-enabled NO

unit:
	$(XCODEBUILD) test -only-testing:fujuiTests -parallel-testing-enabled NO

# Opt-in only: requires macOS UI automation authorization. Deferred for this milestone.
ui-test: SCHEME = fujui-UI
ui-test:
	$(XCODEBUILD) test -only-testing:fujuiUITests -resultBundlePath $(RESULT) -parallel-testing-enabled NO

# Supply RESULT=<path from ui-test output> when visual verification is resumed.
evidence:
	xcrun xcresulttool export attachments --path $(RESULT) --output-path evidence/captures
