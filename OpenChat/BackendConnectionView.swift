import SwiftUI

struct BackendConnectionView: View {
    @Bindable var store: ChatStore
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var address: String
    @State private var accessToken = ""

    init(store: ChatStore) {
        self.store = store
        _address = State(initialValue: store.serverAddress)
    }
    private var canConnect: Bool {
        !address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !accessToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !store.isConnecting
    }
    private var actionsLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 16))
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                form
                    .padding(28).frame(maxWidth: 520)
                    .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .font(ChatAppearance.body)
        .background(ChatBackdrop())
    }
    private var form: some View {
        VStack(alignment: .leading, spacing: 20) {
            WelcomeBrandMark().frame(maxWidth: .infinity)
            Text("Your chats, on every device").font(.title2.weight(.semibold))
            Text("Connect to your Neon server to share chats across devices and finish replies in the background. OpenRouter credentials are configured on the server.")
                .foregroundStyle(.secondary)
            BackendServerURLField(address: $address).disabled(store.isConnecting)
            VStack(alignment: .leading, spacing: 8) {
                Text("Server access token").font(ChatAppearance.headline)
                SecureField("Server access token", text: $accessToken)
                    .labelsHidden().textFieldStyle(.roundedBorder).autocorrectionDisabled()
                    .controlSize(.large).frame(minHeight: 44)
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    #endif
                    .accessibilityLabel("Server access token")
                Text("Use the API_TOKEN from your Neon server.")
                    .font(ChatAppearance.caption).foregroundStyle(.secondary)
            }.disabled(store.isConnecting)
            if case .failed(let message) = store.bootstrap {
                Text(message).foregroundStyle(.secondary)
            } else if store.authenticationRequired {
                Text("Reconnect with your server access token. Your saved chats and unsent messages stay on this device.")
                    .foregroundStyle(.secondary)
            }
            #if os(macOS)
            Button("Use Ollama on this Mac") { store.useOllama() }
                .buttonStyle(.bordered).disabled(store.isConnecting)
            Text("Ollama chats stay on this Mac. Start Ollama and install a model before sending. You can connect OpenRouter later in Settings.")
                .font(ChatAppearance.caption).foregroundStyle(.secondary)
            #endif
            actionsLayout {
                Button {
                    Task {
                        if await store.connect(to: address, accessToken: accessToken) {
                            accessToken = ""
                        }
                    }
                } label: {
                    Text(store.isConnecting ? "Connecting…" : "Connect")
                }
                .buttonStyle(.borderedProminent).controlSize(.large)
                .foregroundStyle(canConnect ? ChatAppearance.canvas : ChatAppearance.muted)
                .disabled(!canConnect)
                if store.isConnecting { ProgressView().controlSize(.small) }
            }
        }
    }
}

struct BackendServerURLField: View {
    @Binding var address: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Server URL").font(ChatAppearance.headline)
            TextField("https://neon.example.com", text: $address)
                .textFieldStyle(.roundedBorder).autocorrectionDisabled()
                .controlSize(.large).frame(minHeight: 44)
                #if os(iOS)
                .keyboardType(.URL).textInputAutocapitalization(.never)
                #endif
                .accessibilityLabel("Server URL")
                .accessibilityIdentifier("backend-server-url")
            Text("Use HTTPS, or HTTP on localhost for development.")
                .font(ChatAppearance.caption).foregroundStyle(.secondary)
        }
    }
}
