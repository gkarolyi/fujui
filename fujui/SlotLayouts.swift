import SwiftUI

struct SlotSidebar: View {
    let store: RecipeStore

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("CAMERA SLOTS")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
            ForEach(store.recipes.indices, id: \.self) { index in
                SlotButton(store: store, index: index, isCard: false)
            }
            Spacer(minLength: 12)
            Text("7 seeded recipes\nSimulated camera only.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(12)
        }
        .padding(10)
    }
}

struct RecipeLibrary: View {
    let store: RecipeStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Recipe library").font(.headline)
                Spacer()
                Text("7 recipes · C1–C7").foregroundStyle(.secondary).font(.callout)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 190), spacing: 8)], spacing: 8) {
                ForEach(store.recipes.indices, id: \.self) { index in
                    SlotButton(store: store, index: index, isCard: true)
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(.background.secondary)
    }
}

private struct SlotButton: View {
    let store: RecipeStore
    let index: Int
    let isCard: Bool
    private var isSelected: Bool { store.selectedIndex == index }

    var body: some View {
        Button {
            store.select(index)
        } label: {
            HStack(alignment: .top, spacing: 10) {
                Text("C\(index + 1)")
                    .font(.system(.caption, design: .monospaced).weight(.bold))
                    .padding(.vertical, 5)
                    .padding(.horizontal, 6)
                    .background(isSelected ? Color.accentColor.opacity(0.16) : Color.secondary.opacity(0.10),
                                in: RoundedRectangle(cornerRadius: 5))
                VStack(alignment: .leading, spacing: 4) {
                    Text(store.recipes[index].name)
                        .font(.callout.weight(.medium))
                    Text(store.recipes[index].filmSim.rawValue)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if store.unverifiedSlots.contains(index + 1) {
                        Label("Unverified", systemImage: "exclamationmark.triangle")
                            .font(.caption2).foregroundStyle(.orange)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(isCard ? 10 : 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isSelected ? Color.accentColor.opacity(0.10) : Color.clear,
                        in: RoundedRectangle(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(isSelected ? Color.accentColor.opacity(0.65) : Color.secondary.opacity(isCard ? 0.2 : 0), lineWidth: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(store.isDirty || store.isBusy)
        .accessibilityIdentifier("slot-\(index + 1)")
        .accessibilityLabel("C\(index + 1), \(store.recipes[index].name), \(store.recipes[index].filmSim.rawValue)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
