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
                Label(store.isDirty ? "Unsaved changes" : "No unsaved changes",
                      systemImage: store.isDirty ? "circle.fill" : "minus.circle")
                    .font(.callout)
                    .foregroundStyle(store.isDirty ? Color.orange : Color.secondary)
                if store.unverifiedSlots.contains(store.selectedIndex + 1) {
                    Label("Camera state unverified · Showing last confirmed recipe", systemImage: "exclamationmark.triangle")
                        .font(.caption).foregroundStyle(.orange)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 18)

            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    operationFeedback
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
                            .disabled(store.isBusy)
                        }
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Text(store.isReviewing ? "Other requested settings (unchanged)" : "Recipe settings")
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
                Text(footerMessage)
                    .font(.caption).foregroundStyle(.secondary)
                HStack {
                    Button("Cancel", action: cancel)
                        .accessibilityIdentifier("cancel-changes")
                        .disabled(!store.isDirty || store.isBusy)
                        .keyboardShortcut(.cancelAction)
                        .focused($focus, equals: .cancel)
                    Spacer()
                    if store.isReviewing {
                        Button("Back to editing") {
                            store.isReviewing = false
                            focus = .simulation
                        }
                        .disabled(store.isBusy)
                        Button("Apply to simulator") {
                            Task {
                                await store.apply()
                                if !store.isReviewing { focus = .simulation }
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(!store.canApply)
                        .accessibilityIdentifier("apply-to-simulator")
                    } else {
                        Button("Review change") {
                            store.isReviewing = true
                            focus = .cancel
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(!store.isDirty || store.isBusy)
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

    private var footerMessage: String {
        if case .applying(let slot) = store.operation { return "Applying C\(slot) to simulator…" }
        if store.unverifiedSlots.contains(store.selectedIndex + 1) {
            return "Cancel discards the local draft only; it does not undo camera changes."
        }
        if store.isReviewing && store.connection != .connected {
            return "Connect the simulator to apply. Your draft stays local until then."
        }
        return store.isDirty ? "Cancel discards this local draft. Apply changes only the simulated slot." : "Choose a film simulation to compare a change."
    }

    @ViewBuilder
    private var operationFeedback: some View {
        switch store.operation {
        case .applying(let slot):
            ProgressView("Applying C\(slot)…").controlSize(.small)
        case .confirmed(let slot) where slot == store.selectedIndex + 1 && !store.isDirty:
            Label("C\(slot) confirmed by simulator", systemImage: "checkmark.circle")
                .font(.callout).foregroundStyle(.green)
        case .partial(let slot, let details) where slot == store.selectedIndex + 1:
            VStack(alignment: .leading, spacing: 4) {
                Text("C\(slot) apply was only partially confirmed.").fontWeight(.semibold)
                Text(details.joined(separator: "\n"))
            }
            .font(.callout).foregroundStyle(.orange)
        case .failed(let slot, let message) where slot == store.selectedIndex + 1:
            VStack(alignment: .leading, spacing: 4) {
                Text("C\(slot) apply failed. Camera contents are unverified.").fontWeight(.semibold)
                Text(message)
            }
            .font(.callout).foregroundStyle(.red)
        default:
            EmptyView()
        }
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
                    Text("BEFORE · LAST CONFIRMED").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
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
