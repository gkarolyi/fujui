import SwiftUI
import FujiKit

struct RecipeEditor: View {
    @Bindable var store: RecipeStore
    @FocusState private var focus: Control?
    private enum Control: Hashable { case simulation, cancel }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text(store.slotTitle)
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Label(store.isDirty ? "Unsaved changes" : "Original recipe · No changes",
                      systemImage: store.isDirty ? "circle.fill" : "checkmark.circle")
                    .font(.callout)
                    .foregroundStyle(store.isDirty ? Color.orange : Color.secondary)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 18)

            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if store.isReviewing {
                        review
                    } else {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(store.original.why)
                                .font(.callout).foregroundStyle(.secondary)
                            Picker("Film simulation", selection: $store.draft.filmSim) {
                                ForEach(FilmSimulation.allCases, id: \.self) { simulation in
                                    Text(simulation.rawValue).tag(simulation)
                                }
                            }
                            .pickerStyle(.menu)
                            .accessibilityIdentifier("film-simulation")
                            .focused($focus, equals: .simulation)
                        }
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Text(store.isReviewing ? "Everything else stays the same" : "Recipe settings")
                            .font(.headline)
                        Text(details)
                            .font(.callout.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .lineSpacing(5)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                            .accessibilityIdentifier("recipe-details")
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 10))
                }
                .padding(24)
            }
            Divider()
            VStack(alignment: .leading, spacing: 10) {
                Text(store.isDirty ? "Draft only. Cancel to return to the original recipe." : "Choose a film simulation to compare a change.")
                    .font(.caption).foregroundStyle(.secondary)
                HStack {
                    Button("Cancel", action: cancel)
                        .accessibilityIdentifier("cancel-changes")
                        .disabled(!store.isDirty)
                        .keyboardShortcut(.cancelAction)
                        .focused($focus, equals: .cancel)
                    Spacer()
                    if store.isReviewing {
                        Button("Back to editing") {
                            store.isReviewing = false
                            focus = .simulation
                        }
                    } else {
                        Button("Review change") {
                            store.isReviewing = true
                            focus = .cancel
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(!store.isDirty)
                        .accessibilityIdentifier("review-changes")
                    }
                }
                .controlSize(.large)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
        }
        .background(.background)
    }

    private var review: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Review change").font(.headline)
                Spacer()
                Text("1 changed value").font(.caption).foregroundStyle(.secondary)
            }
            Text("Film simulation").font(.callout.weight(.medium))
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("BEFORE · ORIGINAL").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                    Text(store.original.filmSim.rawValue)
                        .font(.title3.weight(.medium))
                        .accessibilityIdentifier("before-simulation")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "arrow.right").foregroundStyle(.secondary).padding(.top, 18)
                VStack(alignment: .leading, spacing: 6) {
                    Text("AFTER · DRAFT").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                    Text(store.draft.filmSim.rawValue)
                        .font(.title3.weight(.medium))
                        .accessibilityIdentifier("after-simulation")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(16)
            .background(Color.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
        }
    }

    private var details: String {
        let r = store.original
        return """
        White balance  \(r.whiteBalance.rawValue)  ·  R \(r.wbShiftR), B \(r.wbShiftB)
        Dynamic range  \(r.dynamicRange.rawValue)
        Highlight  \(r.highlight.formatted())  ·  Shadow  \(r.shadow.formatted())
        Color  \(r.color)  ·  Sharpness  \(r.sharpness)
        Noise reduction  \(r.noiseReduction)  ·  Clarity  \(r.clarity)
        Grain  \(r.grain.rawValue)
        Color Chrome  \(r.colorChrome.rawValue)  ·  FX Blue  \(r.colorChromeFxBlue.rawValue)
        """
    }

    private func cancel() {
        store.cancel()
        focus = .simulation
    }
}
