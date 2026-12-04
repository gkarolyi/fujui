import Foundation
import Observation
import Synchronization
import FujiKit

enum LayoutVariant: String, CaseIterable {
    case sidebar = "A"
    case library = "B"
}

@MainActor @Observable
final class RecipeStore {
    private(set) var recipes: [Recipe]
    private let camera: any CameraLinking
    private var hasSeededCamera = false
    private(set) var connection: RehearsalConnection = .disconnected
    private(set) var operation: RehearsalOperation = .idle
    private(set) var cameraModel = "X100VI"
    private(set) var connectionIssue: String?
    private(set) var unverifiedSlots: Set<Int> = []
    private(set) var latestBackup: SlotBackup?

    var isBusy: Bool {
        if case .applying = operation { return true }
        return connection == .searching || connection == .disconnecting
    }
    var canApply: Bool { connection == .connected && isDirty && isReviewing && !isBusy }
    private(set) var selectedIndex = 0
    var draft: Recipe
    var variant: LayoutVariant
    var isReviewing = false

    var original: Recipe { recipes[selectedIndex] }
    var isDirty: Bool { draft != original }
    var slotTitle: String { "C\(selectedIndex + 1) · \(original.name)" }

    init(variant: LayoutVariant = .sidebar, camera: any CameraLinking = MockCameraLink()) {
        self.camera = camera
        self.variant = variant
        recipes = Self.fixtures
        draft = Self.fixtures[0]
    }

    func select(_ index: Int) {
        guard !isDirty, !isBusy, recipes.indices.contains(index) else { return }
        selectedIndex = index
        draft = original
        isReviewing = false
    }

    func cancel() {
        guard !isBusy else { return }
        draft = original
        isReviewing = false
    }

    func connect() async {
        guard connection == .disconnected, !isBusy else { return }
        connection = .searching
        connectionIssue = nil
        do {
            try await camera.connect()
            if case .connected(let model) = camera.currentState { cameraModel = model }
            if !hasSeededCamera {
                // Rehearsal initialization, not a hardware read or a user write.
                let report = try await camera.load(looks: recipes)
                guard report.isClean, report.slotReports.map(\.slot) == Array(1...7) else {
                    throw CameraError.invalid("Could not initialize all seven simulated slots.")
                }
                hasSeededCamera = true
            }
            connection = .connected
        } catch {
            await camera.disconnect()
            connectionIssue = Self.message(for: error)
            connection = .disconnected
        }
    }

    func disconnect() async {
        guard connection == .connected, !isBusy else { return }
        connection = .disconnecting
        await camera.disconnect()
        // MockCameraLink.disconnect() doesn't publish a disconnected state.
        connection = .disconnected
    }

    func apply() async {
        guard canApply else { return }
        let index = selectedIndex
        let slot = index + 1
        let sent = draft
        let backup = Mutex<SlotBackup?>(nil)
        operation = .applying(slot: slot)
        latestBackup = nil
        defer { latestBackup = backup.withLock { $0 } }
        do {
            let report = try await camera.load(
                placements: [.init(slot: slot, recipe: sent)], protectedSlots: [],
                onBackup: { snapshot in backup.withLock { $0 = snapshot } },
                onSlot: { _ in }
            )
            guard report.slotReports.count == 1, let result = report.slotReports.first,
                  result.slot == slot else {
                throw CameraError.invalid("The camera did not confirm the requested slot.")
            }
            switch result.verdict {
            case .confirmed:
                recipes[index] = sent
                unverifiedSlots.remove(slot)
                operation = .confirmed(slot: slot)
                if draft == sent { isReviewing = false }
            case .partial(let notes):
                unverifiedSlots.insert(slot)
                operation = .partial(slot: slot, details: notes)
            case .failed(let reason):
                throw CameraError.invalid(reason)
            }
        } catch {
            // A failed operation may already have changed some properties. Never
            // imply that keeping the old baseline establishes current camera state.
            unverifiedSlots.insert(slot)
            await camera.disconnect()
            connection = .disconnected
            operation = .failed(slot: slot, message: Self.message(for: error))
        }
    }

    private static func message(for error: any Error) -> String {
        if let cameraError = error as? CameraError { return cameraError.reason }
        return error.localizedDescription
    }

    static let fixtures: [Recipe] = [
        Recipe(name: "Soft Portrait", filmSim: .astia, grain: .weakSmall,
               whiteBalance: .auto, wbShiftR: 1, wbShiftB: -1, dynamicRange: .dr200,
               highlight: -1, shadow: -1, color: -1, sharpness: -2, noiseReduction: -4,
               why: "Gentle contrast and warm skin tones in open shade."),
        Recipe(name: "Alpine Color", filmSim: .velvia, colorChrome: .strong,
               colorChromeFxBlue: .weak, whiteBalance: .daylight, dynamicRange: .dr200,
               highlight: -1, shadow: 1, color: 1, sharpness: 1, noiseReduction: -4,
               why: "Crisp greens and saturated skies for daylight landscapes."),
        Recipe(name: "Everyday", filmSim: .provia, grain: .weakSmall, colorChrome: .weak,
               whiteBalance: .daylight, wbShiftR: 2, wbShiftB: -2, dynamicRange: .dr200,
               highlight: -1, shadow: 1, color: 1, sharpness: -1, noiseReduction: -4,
               why: "Balanced daylight color with a little warmth and texture."),
        Recipe(name: "City Chrome", filmSim: .classicChrome, grain: .strongSmall,
               colorChrome: .strong, colorChromeFxBlue: .weak, whiteBalance: .auto,
               wbShiftR: 2, wbShiftB: -3, dynamicRange: .dr400, highlight: -2,
               shadow: 1, color: -1, sharpness: -1, noiseReduction: -4,
               why: "Muted street colors, textured shadows and protected highlights."),
        Recipe(name: "Evening Neg", filmSim: .classicNeg, grain: .weakLarge,
               colorChrome: .weak, whiteBalance: .daylight, wbShiftR: 3, wbShiftB: -4,
               dynamicRange: .dr400, highlight: -1, shadow: 0, color: 2,
               sharpness: -2, noiseReduction: -4,
               why: "Warm late light and nostalgic color for neighborhood walks."),
        Recipe(name: "Quiet Cinema", filmSim: .eterna, grain: .weakSmall,
               whiteBalance: .auto, dynamicRange: .dr400, highlight: -2, shadow: -1,
               color: 2, sharpness: -2, noiseReduction: -4,
               why: "Soft, restrained color for overcast days and quiet interiors."),
        Recipe(name: "Silver Street", filmSim: .acrosR, grain: .strongSmall,
               whiteBalance: .auto, dynamicRange: .dr200, highlight: -1, shadow: 2,
               sharpness: 1, noiseReduction: -4,
               why: "Deep monochrome skies and tactile contrast in hard light.")
    ]
}
