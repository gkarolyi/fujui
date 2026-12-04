import Foundation
import Observation
import FujiKit

enum LayoutVariant: String, CaseIterable {
    case sidebar = "A"
    case library = "B"
}

@MainActor @Observable
final class RecipeStore {
    let recipes: [Recipe]
    private(set) var selectedIndex = 0
    var draft: Recipe
    var variant: LayoutVariant
    var isReviewing = false

    var original: Recipe { recipes[selectedIndex] }
    var isDirty: Bool { draft != original }
    var slotTitle: String { "C\(selectedIndex + 1) · \(original.name)" }

    init(variant: LayoutVariant = .sidebar) {
        self.variant = variant
        recipes = Self.fixtures
        draft = Self.fixtures[0]
    }

    func select(_ index: Int) {
        guard !isDirty, recipes.indices.contains(index) else { return }
        selectedIndex = index
        draft = original
        isReviewing = false
    }

    func cancel() {
        draft = original
        isReviewing = false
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
