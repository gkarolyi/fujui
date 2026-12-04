import XCTest
import FujiKit
@testable import fujui

@MainActor
final class RecipeStoreTests: XCTestCase {
    func testCancelRestoresEntireRecipeAndAllSevenOriginals() {
        let store = RecipeStore()
        XCTAssertEqual(store.recipes.count, 7)
        store.select(2)
        let originals = store.recipes
        XCTAssertEqual(store.draft.filmSim, .provia)
        store.draft.filmSim = .classicChrome
        XCTAssertTrue(store.isDirty)
        XCTAssertEqual(store.recipes, originals)
        store.isReviewing = true
        store.cancel()
        XCTAssertEqual(store.selectedIndex, 2)
        XCTAssertEqual(store.draft, originals[2])
        XCTAssertEqual(store.recipes, originals)
        XCTAssertFalse(store.isDirty)
        XCTAssertFalse(store.isReviewing)
        store.select(0)
        store.select(2)
        XCTAssertEqual(store.draft, originals[2])
    }

    func testDirtySelectionIsGuardedAndVariantSwitchPreservesDraft() {
        let store = RecipeStore()
        store.select(2)
        store.draft.filmSim = .classicChrome
        store.isReviewing = true
        store.variant = .library
        store.select(4)
        XCTAssertEqual(store.selectedIndex, 2)
        XCTAssertEqual(store.draft.filmSim, .classicChrome)
        XCTAssertTrue(store.isReviewing)
        store.cancel()
        store.select(4)
        XCTAssertEqual(store.selectedIndex, 4)
    }
}
