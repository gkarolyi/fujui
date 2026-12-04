import XCTest
import FujiKit
import Synchronization
@testable import fujui

@MainActor
final class CameraRehearsalTests: XCTestCase {
    private func mock(_ scenario: MockCameraLink.Scenario = .success,
                      perSlot: Duration = .zero) -> MockCameraLink {
        MockCameraLink(scenario: scenario, searchDelay: .zero, perSlot: perSlot)
    }

    private func reviewC3(_ store: RecipeStore) {
        store.select(2)
        store.draft.filmSim = .classicChrome
        store.isReviewing = true
    }

    func testConnectSeedsSevenSlotsAndCancelNeverWrites() async {
        let camera = mock()
        let store = RecipeStore(camera: camera)
        XCTAssertEqual(store.connection, .disconnected)
        XCTAssertTrue(camera.slots.isEmpty)
        await store.connect()
        XCTAssertEqual(store.connection, .connected)
        XCTAssertEqual(store.cameraModel, "X100VI")
        XCTAssertEqual(camera.slots, Dictionary(uniqueKeysWithValues: store.recipes.enumerated().map { ($0.offset + 1, $0.element) }))
        let before = camera.slots
        reviewC3(store)
        XCTAssertTrue(store.canApply)
        store.cancel()
        XCTAssertEqual(camera.slots, before)
        XCTAssertEqual(store.draft, before[3])
        XCTAssertNil(store.latestBackup)
    }

    func testApplyRequiresConnectionAndReview() async {
        let camera = mock()
        let store = RecipeStore(camera: camera)
        reviewC3(store)
        await store.apply()
        XCTAssertTrue(camera.slots.isEmpty)
        XCTAssertFalse(store.canApply)
        await store.connect()
        store.isReviewing = false
        await store.apply()
        XCTAssertEqual(camera.slots[3]?.filmSim, .provia)
        XCTAssertTrue(store.isDirty)
    }

    func testTargetedApplyChangesOnlyC3AndCapturesOriginalBackup() async {
        let camera = mock()
        let store = RecipeStore(camera: camera)
        await store.connect()
        let before = camera.slots
        reviewC3(store)
        let sent = store.draft
        await store.apply()
        XCTAssertEqual(store.operation, .confirmed(slot: 3))
        XCTAssertFalse(store.isDirty)
        XCTAssertFalse(store.isReviewing)
        XCTAssertEqual(store.recipes[2], sent)
        XCTAssertEqual(camera.slots[3], sent)
        for slot in [1, 2, 4, 5, 6, 7] {
            XCTAssertEqual(camera.slots[slot], before[slot])
        }
        XCTAssertEqual(store.latestBackup?.slots.map(\.slot), [3])
        XCTAssertEqual(store.latestBackup?.slots.first?.recipe?.filmSim, .provia)
        XCTAssertEqual(store.latestBackup?.slots.first?.name, "Everyday")
        XCTAssertTrue(store.unverifiedSlots.isEmpty)
    }

    func testReconnectDoesNotReseedOrDiscardDraft() async {
        let camera = mock()
        let store = RecipeStore(camera: camera)
        await store.connect()
        reviewC3(store)
        await store.apply()
        store.draft.filmSim = .astia
        let draft = store.draft
        await store.disconnect()
        XCTAssertEqual(store.connection, .disconnected)
        XCTAssertFalse(store.canApply)
        await store.connect()
        XCTAssertEqual(camera.slots[3]?.filmSim, .classicChrome)
        XCTAssertEqual(store.draft, draft)
        XCTAssertTrue(store.isDirty)
    }

    func testConnectionFailuresRemainDisconnectedAndKeepDraft() async {
        for scenario in [MockCameraLink.Scenario.noCamera, .needsUSBMode] {
            let camera = mock(scenario)
            let store = RecipeStore(camera: camera)
            reviewC3(store)
            let draft = store.draft
            await store.connect()
            XCTAssertEqual(store.connection, .disconnected)
            XCTAssertNotNil(store.connectionIssue)
            XCTAssertEqual(store.draft, draft)
            XCTAssertTrue(camera.slots.isEmpty)
            XCTAssertFalse(store.isBusy)
        }
    }

    func testPartialReportDoesNotPromoteMockRequestedRecipeToConfirmed() async {
        let fault = mock(.rejects(propID: 0xD192))
        let camera = OperationScenarioCamera(operation: fault)
        let store = RecipeStore(camera: camera)
        await store.connect()
        let originals = store.recipes
        reviewC3(store)
        let draft = store.draft
        await store.apply()
        guard case .partial(slot: 3, details: let details) = store.operation else {
            return XCTFail("Expected actual FujiKit partial report, got \(store.operation)")
        }
        XCTAssertFalse(details.isEmpty)
        // FujiKit's mock stores the requested recipe even when its report rejects the property.
        XCTAssertEqual(fault.slots[3]?.filmSim, .classicChrome)
        XCTAssertEqual(store.recipes, originals)
        XCTAssertEqual(store.draft, draft)
        XCTAssertTrue(store.isDirty)
        XCTAssertTrue(store.isReviewing)
        XCTAssertEqual(store.unverifiedSlots, [3])
        store.cancel()
        XCTAssertEqual(store.draft, originals[2])
        XCTAssertEqual(store.unverifiedSlots, [3], "Discarding a draft cannot establish camera state")
    }

    func testUnplugDuringApplyPreservesDraftAndBackupAndMarksUncertainty() async {
        let camera = OperationScenarioCamera(operation: mock(.unplugged(atSlot: 3)))
        let store = RecipeStore(camera: camera)
        await store.connect()
        let originals = store.recipes
        reviewC3(store)
        let draft = store.draft
        await store.apply()
        guard case .failed(slot: 3, message: _) = store.operation else {
            return XCTFail("Expected failed result")
        }
        XCTAssertEqual(store.connection, .disconnected)
        XCTAssertFalse(store.canApply)
        XCTAssertEqual(store.draft, draft)
        XCTAssertEqual(store.recipes, originals)
        XCTAssertEqual(store.unverifiedSlots, [3])
        XCTAssertNotNil(store.latestBackup, "Backup must survive thrown write failure")
        await store.connect()
        XCTAssertEqual(store.unverifiedSlots, [3], "Reconnect isn't readback")
        XCTAssertEqual(store.draft, draft)
    }

    func testConfirmedRetryClearsUncertainty() async {
        let camera = OperationScenarioCamera(operation: mock(.unplugged(atSlot: 3)))
        let store = RecipeStore(camera: camera)
        await store.connect()
        reviewC3(store)
        let sent = store.draft
        await store.apply()
        XCTAssertEqual(store.unverifiedSlots, [3])
        camera.recover()
        await store.connect()
        await store.apply()
        XCTAssertEqual(store.operation, .confirmed(slot: 3))
        XCTAssertTrue(store.unverifiedSlots.isEmpty)
        XCTAssertEqual(store.recipes[2], sent)
        XCTAssertEqual(camera.setup.slots[3], sent)
        XCTAssertFalse(store.isDirty)
    }

    func testEmptyReportIsNotConfirmationEvenWhenSDKWriteLanded() async {
        let camera = OperationScenarioCamera(operation: mock(), returnsEmptyReport: true)
        let store = RecipeStore(camera: camera)
        await store.connect()
        reviewC3(store)
        let original = store.original
        await store.apply()
        guard case .failed(slot: 3, message: _) = store.operation else {
            return XCTFail("An empty report cannot confirm a write")
        }
        XCTAssertEqual(store.original, original)
        XCTAssertTrue(store.isDirty)
        XCTAssertEqual(store.unverifiedSlots, [3])
    }

    func testCancellingInFlightTaskRetainsDraftAndDoesNotConfirmWrite() async {
        let gate = WriteGate()
        let camera = OperationScenarioCamera(gate: gate)
        let store = RecipeStore(camera: camera)
        await store.connect()
        reviewC3(store)
        let draft = store.draft
        let operation = Task { await store.apply() }
        await gate.waitForWrite()
        XCTAssertTrue(store.isBusy)
        operation.cancel()
        await gate.release()
        await operation.value
        guard case .failed(slot: 3, message: _) = store.operation else {
            return XCTFail("A cancelled write must not be confirmed")
        }
        XCTAssertEqual(store.draft, draft)
        XCTAssertEqual(camera.setup.slots[3]?.filmSim, .provia)
        XCTAssertEqual(store.unverifiedSlots, [3])
        XCTAssertFalse(store.isBusy)
    }

    func testBusyWriteGuardsReentrantActions() async {
        let gate = WriteGate()
        let camera = OperationScenarioCamera(gate: gate)
        let store = RecipeStore(camera: camera)
        await store.connect()
        reviewC3(store)
        let draft = store.draft
        let operation = Task { await store.apply() }
        await gate.waitForWrite()
        XCTAssertTrue(store.isBusy)
        XCTAssertFalse(store.canApply)
        store.select(0)
        store.cancel()
        await store.apply()
        await store.disconnect()
        XCTAssertEqual(store.selectedIndex, 2)
        XCTAssertEqual(store.draft, draft)
        await gate.release()
        await operation.value
        XCTAssertEqual(store.operation, .confirmed(slot: 3))
        XCTAssertEqual(store.connection, .connected)
    }
}

/// Test-only bridge: seed a successful SDK mock, then exercise the SDK's immutable
/// failure scenario on targeted writes. Failure-mock memory is not a camera readback.
private final class OperationScenarioCamera: CameraLinking, Sendable {
    let setup = MockCameraLink(searchDelay: .zero, perSlot: .zero)
    let operation: MockCameraLink?
    let returnsEmptyReport: Bool
    let gate: WriteGate?
    private let recovered = Mutex(false)
    init(operation: MockCameraLink? = nil, returnsEmptyReport: Bool = false, gate: WriteGate? = nil) {
        self.operation = operation
        self.returnsEmptyReport = returnsEmptyReport
        self.gate = gate
    }
    func recover() { recovered.withLock { $0 = true } }
    var state: AsyncStream<CameraLinkState> { setup.state }
    var currentState: CameraLinkState { setup.currentState }
    func connect() async throws { try await setup.connect() }
    func disconnect() async {
        await setup.disconnect()
        await operation?.disconnect()
    }
    func load(looks: [Recipe]) async throws -> LoadReport { try await setup.load(looks: looks) }
    func load(looks: [Recipe], onSlot: @Sendable (SlotReport) -> Void) async throws -> LoadReport {
        try await setup.load(looks: looks, onSlot: onSlot)
    }
    func load(placements: [FujiSettingsFile.LookPlacement], protectedSlots: Set<Int>,
              onBackup: @Sendable (SlotBackup) throws -> Void,
              onSlot: @Sendable (SlotReport) -> Void) async throws -> LoadReport {
        await gate?.pauseWrite()
        let link = recovered.withLock { $0 } ? setup : (operation ?? setup)
        let report = try await link.load(placements: placements, protectedSlots: protectedSlots,
                                         onBackup: onBackup, onSlot: onSlot)
        return returnsEmptyReport ? LoadReport(slots: [], backup: report.backup) : report
    }
}

/// Holds a real SDK operation at its boundary, without wall-clock sleeps or polling.
private actor WriteGate {
    private var entered = false
    private var observer: CheckedContinuation<Void, Never>?
    private var writer: CheckedContinuation<Void, Never>?

    func pauseWrite() async {
        entered = true
        observer?.resume()
        observer = nil
        await withCheckedContinuation { writer = $0 }
    }

    func waitForWrite() async {
        if entered { return }
        await withCheckedContinuation { observer = $0 }
    }

    func release() {
        writer?.resume()
        writer = nil
    }
}
