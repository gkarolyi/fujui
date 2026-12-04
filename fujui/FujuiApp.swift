import SwiftUI

@main
struct FujuiApp: App {
    @State private var store: RecipeStore
    private let initialWidth: CGFloat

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
        initialWidth = max(680, Double(value(after: "--width") ?? "1000") ?? 1000)
    }

    var body: some Scene {
        Window("fujui", id: "main") {
            ComparisonView(store: store)
                .frame(minWidth: 680, minHeight: 700)
        }
        .defaultSize(width: initialWidth, height: 760)
        .windowResizability(.contentMinSize)
        .restorationBehavior(.disabled)
    }
}
