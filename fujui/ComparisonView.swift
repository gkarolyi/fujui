import SwiftUI

struct ComparisonView: View {
    @Bindable var store: RecipeStore

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 20) {
                Label("fujui", systemImage: "camera.aperture")
                    .font(.title2.weight(.semibold))
                Spacer()
                Picker("Layout comparison", selection: $store.variant) {
                    Text("A · Slots").tag(LayoutVariant.sidebar)
                    Text("B · Library").tag(LayoutVariant.library)
                }
                .pickerStyle(.segmented)
                .frame(width: 240)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)

            HStack(spacing: 8) {
                Image(systemName: "shield.lefthalf.filled")
                Text("Mock workspace").fontWeight(.semibold)
                Text("·  No camera connected or accessed")
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }
            .font(.callout)
            .padding(.horizontal, 24)
            .padding(.vertical, 10)
            .background(.quaternary.opacity(0.5))
            Divider()

            let layout = store.variant == .sidebar
                ? AnyLayout(HStackLayout(alignment: .top, spacing: 0))
                : AnyLayout(VStackLayout(spacing: 0))
            layout {
                Group {
                    if store.variant == .sidebar {
                        SlotSidebar(store: store)
                            .frame(width: 205)
                            .frame(maxHeight: .infinity, alignment: .top)
                            .background(.background.secondary)
                    } else {
                        RecipeLibrary(store: store)
                    }
                }
                RecipeEditor(store: store)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .tint(Color(red: 0.18, green: 0.43, blue: 0.35))
    }
}
