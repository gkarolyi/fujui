import SwiftUI

@main
struct FujuiApp: App {
    @State private var store: RecipeStore
    private let initialWidth: CGFloat
    private let showsComparison: Bool

    init() {
        let arguments = ProcessInfo.processInfo.arguments
        func value(after flag: String) -> String? {
            guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else {
                return nil
            }
            return arguments[index + 1]
        }
        let variant = LayoutVariant(rawValue: value(after: "--variant") ?? "A") ?? .sidebar
        _store = State(initialValue: RecipeStore(variant: variant))
        showsComparison = arguments.contains("--compare-layouts") || variant == .library
        initialWidth = max(680, Double(value(after: "--width") ?? "1000") ?? 1000)
    }

    var body: some Scene {
        Window("fujui", id: "main") {
            ComparisonView(store: store, showsComparison: showsComparison)
                .frame(minWidth: 680, minHeight: 700)
        }
        .defaultSize(width: initialWidth, height: 760)
        .windowResizability(.contentMinSize)
        .restorationBehavior(.disabled)
    }
}
