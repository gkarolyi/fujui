import SwiftUI

struct CameraConnectionView: View {
    let store: RecipeStore

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                if store.connection == .searching || store.connection == .disconnecting {
                    ProgressView().controlSize(.small)
                } else {
                    Image(systemName: store.connection == .connected ? "camera.fill" : "camera")
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.callout.weight(.semibold))
                    Text("Seeded recipe fixtures · No hardware access")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Button(store.connection == .connected ? "Disconnect" : "Connect simulator") {
                    Task {
                        if store.connection == .connected {
                            await store.disconnect()
                        } else {
                            await store.connect()
                        }
                    }
                }
                .disabled(store.isBusy)
                .accessibilityIdentifier("camera-connection")
            }
            if let issue = store.connectionIssue {
                Text(issue).font(.callout).foregroundStyle(.red)
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .background(.quaternary.opacity(0.5))
    }

    private var title: String {
        switch store.connection {
        case .disconnected: "Disconnected · Simulated camera"
        case .searching: "Connecting · Simulated camera"
        case .connected: "\(store.cameraModel) · Simulated camera"
        case .disconnecting: "Disconnecting · Simulated camera"
        }
    }
}
