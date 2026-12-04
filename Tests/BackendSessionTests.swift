import XCTest
@testable import OpenChat

final class FakeBackendSessionStorage: BackendSessionStorage {
    let deviceID = UUID()
    var saved: BackendCredentials?
    var archived: [BackendCredentials] = []
    var saveError: Error?
    var saves = 0
    var clears = 0
    private let suite = "Neon.BackendSessionTests.\(UUID().uuidString)"
    private let defaults: UserDefaults
    init() { defaults = UserDefaults(suiteName: suite)! }
    deinit { defaults.removePersistentDomain(forName: suite) }
    func connection() throws -> BackendCredentials? { saved }
    func saveConnection(_ credentials: BackendCredentials) throws {
        if let saveError { throw saveError }
        if let saved, saved.url != credentials.url || saved.serverID != credentials.serverID { archived.append(saved) }
        saved = credentials; saves += 1
    }
    func clearConnection() throws { saved = nil; clears += 1 }
    @MainActor func pushCoordinator() -> PushCoordinator { PushCoordinator(defaults: defaults) }
}

private final class RequestLog: @unchecked Sendable {
    private let lock = NSLock()
    private var values: [URLRequest] = []
    var requests: [URLRequest] { lock.lock(); defer { lock.unlock() }; return values }
    func append(_ request: URLRequest) {
        var request = request
        if request.httpBody == nil, let stream = request.httpBodyStream {
            stream.open()
            defer { stream.close() }
            var data = Data()
            var bytes = [UInt8](repeating: 0, count: 1024)
            while stream.hasBytesAvailable {
                let count = stream.read(&bytes, maxLength: bytes.count)
                if count <= 0 { break }
                data.append(contentsOf: bytes.prefix(count))
            }
            request.httpBody = data
        }
        lock.lock(); defer { lock.unlock() }; values.append(request)
    }
}
private final class SessionURLProtocol: URLProtocol {
    static var respond: ((URLRequest) throws -> (Int, Data))?
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        do {
            guard let respond = Self.respond else { throw URLError(.notConnectedToInternet) }
            let (status, data) = try respond(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": "application/json"])!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch { client?.urlProtocol(self, didFailWithError: error) }
    }
    override func stopLoading() {}
}

@MainActor final class BackendSessionTests: XCTestCase {
    func testForbiddenPairingClientReportsPrivateNetworkGuidance() async throws {
        SessionURLProtocol.respond = { _ in (403, Data("Forbidden".utf8)) }
        do {
            _ = try await BackendSessionClient(session: session).create(
                endpoint: URL(string: "https://example.test")!, accessToken: "test-token", deviceID: UUID()
            )
            XCTFail("Expected pairing to be blocked")
        } catch let failure as BackendFailure {
            XCTAssertEqual(failure.status, 403)
            XCTAssertTrue(failure.localizedDescription.contains("Tailscale"))
        }
    }

    private var directory: URL!
    private var session: URLSession!
    private var stores: [ChatStore] = []
    override func setUp() async throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [SessionURLProtocol.self]
        session = URLSession(configuration: configuration)
    }
    override func tearDown() async throws {
        stores.forEach { $0.background() }; stores.removeAll()
        await Task.yield()
        session.invalidateAndCancel()
        SessionURLProtocol.respond = nil
        try? FileManager.default.removeItem(at: directory)
    }
    private func credentials(address: String = NeonBackend.address, pin: UUID = UUID(),
                             token: String = String(repeating: "issued-session-", count: 4)) throws -> BackendCredentials {
        var result = try BackendCredentials(address: address, token: token)
        result.serverID = pin
        return result
    }
    private func makeStore(_ storage: FakeBackendSessionStorage, ollama: DirectChatStore? = nil,
                           create: ((URL, String, UUID) async throws -> BackendCredentials)? = nil,
                           restored: ((BackendCredentials) -> Void)? = nil) throws -> ChatStore {
        let session = session!
        let root = directory!
        let client = BackendSessionClient(session: session)
        let store = ChatStore(sessions: storage, push: storage.pushCoordinator(), ollama: ollama, makeRemote: { credentials in
            restored?(credentials)
            let namespace = RemoteChatStore.namespace(credentials.url, serverID: credentials.serverID)
            return try RemoteChatStore(client: BackendClient(credentials, session: session), directory: root.appendingPathComponent(namespace))
        }, createSession: create ?? { try await client.create(endpoint: $0, accessToken: $1, deviceID: $2) },
           fetchOpenRouterModels: { try await OpenRouterCatalog(session: session).models() })
        stores.append(store)
        return store
    }
    private func response(_ credentials: BackendCredentials) throws -> Data {
        try JSONSerialization.data(withJSONObject: ["token": credentials.token, "serverId": credentials.serverID!.uuidString])
    }
    private func eventually(_ predicate: () -> Bool) async {
        for _ in 0..<100 {
            if predicate() { return }
            try? await Task.sleep(for: .milliseconds(5))
        }
        XCTFail("Expected session state did not arrive")
    }
    func testCatalogFailureReachesFacadeWithoutLiveRequests() async throws {
        let store = try makeStore(FakeBackendSessionStorage())
        SessionURLProtocol.respond = { _ in throw URLError(.notConnectedToInternet) }
        await store.loadModels()
        XCTAssertNotNil(store.error)
    }
    func testHostedTestsUseInertAppEntry() { XCTAssertTrue(AppRuntime.isTestHost) }

    func testForbiddenPairingSuggestsConnectingToThePrivateNetwork() async throws {
        SessionURLProtocol.respond = { _ in (403, Data("Forbidden".utf8)) }
        let storage = FakeBackendSessionStorage()
        let store = try makeStore(storage)
        let connected = await store.connect(to: "https://example.test", accessToken: String(repeating: "t", count: 32))
        XCTAssertFalse(connected)
        guard case .failed(let message) = store.bootstrap else { return XCTFail("Expected a connection error") }
        XCTAssertTrue(message.contains("Tailscale"))
        XCTAssertEqual(storage.saves, 0)
    }

    func testFreshInstallHasNoDirectComposerOrConfiguredProviderKey() throws {
        let storage = FakeBackendSessionStorage()
        let store = try makeStore(storage)
        XCTAssertTrue(store.needsBackendConnection)
        XCTAssertFalse(store.hasKey)
        XCTAssertFalse(store.isRemote)
        XCTAssertNil(store.selectedID)
        store.newChat()
        XCTAssertTrue(store.conversations.isEmpty)
        XCTAssertEqual(storage.saves, 0)
    }
    func testCustomBaseURLPairsDeviceAndRestoresPinnedSessionAfterRelaunch() async throws {
        let storage = FakeBackendSessionStorage()
        let address = "https://neon.example.test/neon"
        let issued = try credentials(address: address)
        let data = try response(issued)
        let log = RequestLog()
        SessionURLProtocol.respond = { request in log.append(request); return (200, data) }
        let store = try makeStore(storage)
        let connected = await store.connect(to: " \(address)///\n", accessToken: " synthetic-access-token\n")
        XCTAssertTrue(connected)
        XCTAssertFalse(store.hasKey)
        XCTAssertEqual(store.serverAddress, address)
        XCTAssertEqual(storage.saved, issued)
        XCTAssertNotEqual(storage.saved?.token, "synthetic-access-token")
        let request = try XCTUnwrap(log.requests.first)
        XCTAssertEqual(request.url?.absoluteString, address + "/v1/device-sessions")
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer synthetic-access-token")
        XCTAssertNil(request.value(forHTTPHeaderField: "X-OpenChat-Server-ID"))
        let body = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(request.httpBody)) as? [String: String])
        XCTAssertEqual(body, ["deviceId": storage.deviceID.pathID])
        store.newChat(); let id = try XCTUnwrap(store.selectedID)
        store.setDraft(id, text: "Keep my unfinished thought")
        store.background()
        let restored = try makeStore(storage)
        XCTAssertTrue(restored.isRemote)
        XCTAssertFalse(restored.needsBackendConnection)
        XCTAssertEqual(restored.serverAddress, address)
        XCTAssertEqual(restored.chat(id)?.draft, "Keep my unfinished thought")
        XCTAssertEqual(log.requests.count, 1)

        let capabilities = try JSONSerialization.data(withJSONObject: [
            "serverId": XCTUnwrap(issued.serverID).pathID, "push": false, "backgroundJobs": true
        ])
        SessionURLProtocol.respond = { request in
            switch request.url?.path {
            case "/neon/v1/capabilities": return (200, capabilities)
            case "/neon/v1/settings/openrouter-key":
                log.append(request)
                return (200, Data("{\"configured\":true}".utf8))
            case "/neon/v1/threads": return (200, Data("[]".utf8))
            default: throw URLError(.unsupportedURL)
            }
        }
        restored.activate()
        await eventually { restored.hasKey }
        let configurationRequest = try XCTUnwrap(log.requests.last)
        XCTAssertEqual(configurationRequest.httpMethod, "GET")
        XCTAssertEqual(configurationRequest.value(forHTTPHeaderField: "Authorization"), "Bearer \(issued.token)")
    }
    func testUncertainSessionRetryKeepsStableDeviceID() async throws {
        let storage = FakeBackendSessionStorage()
        let log = RequestLog()
        SessionURLProtocol.respond = { request in log.append(request); throw URLError(.networkConnectionLost) }
        let store = try makeStore(storage)
        let first = await store.connect(to: NeonBackend.address, accessToken: "synthetic-access-token")
        XCTAssertFalse(first)
        XCTAssertNil(storage.saved)
        let data = try response(credentials())
        SessionURLProtocol.respond = { request in log.append(request); return (200, data) }
        let second = await store.connect(to: NeonBackend.address, accessToken: "synthetic-access-token")
        XCTAssertTrue(second)
        XCTAssertEqual(log.requests.count, 2)
        let expected = ["deviceId": storage.deviceID.pathID]
        for request in log.requests {
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer synthetic-access-token")
            let body = try JSONDecoder().decode([String: String].self, from: XCTUnwrap(request.httpBody))
            XCTAssertEqual(body, expected)
        }
    }
    func testPastedOpenRouterKeyIsRejectedBeforeAnyRequest() async throws {
        let storage = FakeBackendSessionStorage()
        let log = RequestLog()
        SessionURLProtocol.respond = { request in log.append(request); throw URLError(.notConnectedToInternet) }
        let store = try makeStore(storage)
        let providerKey = "sk-or-v1-" + String(repeating: "a", count: 64)

        let connected = await store.connect(to: "https://neon.example.test", accessToken: " \(providerKey)\n")

        XCTAssertFalse(connected)
        XCTAssertTrue(log.requests.isEmpty)
        XCTAssertNil(storage.saved)
        XCTAssertTrue(store.needsBackendConnection)
        guard case .failed(let message) = store.bootstrap else { return XCTFail("Expected access token error") }
        XCTAssertFalse(message.contains(providerKey))
    }
    func testRejectedAccessTokenDoesNotPersistOrEchoInput() async throws {
        let storage = FakeBackendSessionStorage()
        let accessToken = "synthetic-private-input"
        let data = try JSONSerialization.data(withJSONObject: ["error": accessToken])
        SessionURLProtocol.respond = { _ in (401, data) }
        let store = try makeStore(storage)
        let connected = await store.connect(to: NeonBackend.address, accessToken: accessToken)
        XCTAssertFalse(connected)
        XCTAssertNil(storage.saved)
        guard case .failed(let message) = store.bootstrap else { return XCTFail("Expected access token error") }
        XCTAssertFalse(message.contains(accessToken))
        XCTAssertTrue(message.localizedCaseInsensitiveContains("access token"))
    }
    func testRejectedFirstAccessTokenFromOllamaIsVisibleInSettings() async throws {
        let storage = FakeBackendSessionStorage()
        let disk = try ConversationDisk(directory: directory.appendingPathComponent("ollama"))
        let ollama = DirectChatStore(storage: disk)
        let store = try makeStore(storage, ollama: ollama)
        store.useOllama()
        SessionURLProtocol.respond = { _ in (401, Data("{}".utf8)) }

        let saved = await store.connect(to: NeonBackend.address, accessToken: "synthetic-access-token")

        XCTAssertFalse(saved)
        XCTAssertTrue(store.isLocalConversation)
        XCTAssertTrue(store.error?.localizedCaseInsensitiveContains("access token") == true)
        XCTAssertNil(storage.saved)
    }
    func testLegacyNeonOwnerConnectionRestoresOriginalPin() throws {
        let storage = FakeBackendSessionStorage()
        let legacy = try credentials()
        storage.saved = legacy
        var restored: BackendCredentials?
        let store = try makeStore(storage, restored: { restored = $0 })
        XCTAssertTrue(store.isRemote)
        XCTAssertFalse(store.needsBackendConnection)
        XCTAssertEqual(storage.saves, 0)
        XCTAssertEqual(restored?.serverID, legacy.serverID)
        XCTAssertEqual(restored?.token, legacy.token)
    }
    func testSavedCustomConnectionRestoresWithoutNetworkOrEnrollment() throws {
        let storage = FakeBackendSessionStorage()
        let legacy = try credentials(address: "https://old.example.test")
        storage.saved = legacy
        let log = RequestLog()
        SessionURLProtocol.respond = { request in log.append(request); throw URLError(.notConnectedToInternet) }
        var restored: BackendCredentials?
        let store = try makeStore(storage, restored: { restored = $0 })
        XCTAssertFalse(store.needsBackendConnection)
        XCTAssertTrue(store.isRemote)
        XCTAssertEqual(store.serverAddress, legacy.url.absoluteString)
        XCTAssertEqual(restored, legacy)
        XCTAssertEqual(storage.saved, legacy)
        XCTAssertEqual(storage.saves, 0)
        XCTAssertTrue(log.requests.isEmpty)
    }
    func testInvalidServerAddressesNeverEnroll() async throws {
        let storage = FakeBackendSessionStorage()
        let log = RequestLog()
        SessionURLProtocol.respond = { request in log.append(request); throw URLError(.notConnectedToInternet) }
        let store = try makeStore(storage)
        for address in ["neon.example.test", "http://neon.example.test", "https://user@neon.example.test",
                        "https://neon.example.test?mode=test", "https://neon.example.test#fragment"] {
            let connected = await store.connect(to: address, accessToken: "synthetic-access-token")
            XCTAssertFalse(connected, address)
        }
        XCTAssertTrue(log.requests.isEmpty)
        XCTAssertNil(storage.saved)
        XCTAssertFalse(store.isRemote)
    }
    func testFailedServerSwitchPreservesConnectionSelectionAndOutbox() async throws {
        let storage = FakeBackendSessionStorage()
        let original = try credentials(address: "https://old.example.test")
        storage.saved = original
        let store = try makeStore(storage)
        store.newChat()
        let id = try XCTUnwrap(store.selectedID)
        store.setDraft(id, text: "Queued here")
        store.send(id)
        store.setDraft(id, text: "Still typing here")
        let namespace = RemoteChatStore.namespace(original.url, serverID: original.serverID)
        let outbox = directory.appendingPathComponent(namespace).appendingPathComponent("outbox.data")
        let queued = try Data(contentsOf: outbox)
        let log = RequestLog()
        SessionURLProtocol.respond = { request in log.append(request); return (401, Data("{}".utf8)) }

        let connected = await store.connect(to: "https://new.example.test", accessToken: "synthetic-access-token")

        XCTAssertFalse(connected)
        XCTAssertTrue(store.isRemote)
        XCTAssertFalse(store.needsBackendConnection)
        XCTAssertEqual(store.serverAddress, original.url.absoluteString)
        XCTAssertEqual(store.selectedID, id)
        XCTAssertEqual(store.chat(id)?.draft, "Still typing here")
        XCTAssertEqual(try Data(contentsOf: outbox), queued)
        XCTAssertEqual(storage.saved, original)
        XCTAssertEqual(storage.saves, 0)
        XCTAssertTrue(storage.archived.isEmpty)
        XCTAssertEqual(log.requests.map { $0.url?.absoluteString }, ["https://new.example.test/v1/device-sessions"])
        XCTAssertEqual(log.requests.first?.value(forHTTPHeaderField: "Authorization"), "Bearer synthetic-access-token")
    }
    func testServerSwitchWithKeychainFailureKeepsCurrentConnection() async throws {
        let storage = FakeBackendSessionStorage()
        let original = try credentials(address: "https://old.example.test")
        storage.saved = original
        storage.saveError = CocoaError(.fileWriteNoPermission)
        let store = try makeStore(storage)
        let replacement = try credentials(address: "https://new.example.test")
        let data = try response(replacement)
        SessionURLProtocol.respond = { _ in (200, data) }

        let connected = await store.connect(to: replacement.url.absoluteString, accessToken: "synthetic-access-token")

        XCTAssertFalse(connected)
        XCTAssertEqual(store.serverAddress, original.url.absoluteString)
        XCTAssertEqual(storage.saved, original)
        XCTAssertTrue(store.isRemote)
        XCTAssertFalse(store.needsBackendConnection)
        XCTAssertTrue(store.error?.contains("Keychain") == true)
    }
    func testDifferentServerPersistsAcrossRelaunchAndSwitchingBackReopensOriginalCache() async throws {
        let storage = FakeBackendSessionStorage()
        let original = try credentials(address: "https://old.example.test/neon")
        let replacement = try credentials(address: "https://new.example.test/neon", pin: try XCTUnwrap(original.serverID),
                                          token: String(repeating: "replacement-session-", count: 4))
        storage.saved = original
        let store = try makeStore(storage)
        store.newChat()
        let oldID = try XCTUnwrap(store.selectedID)
        store.setDraft(oldID, text: "Queued on the old server")
        store.send(oldID)
        store.setDraft(oldID, text: "Old server draft")
        store.background()
        let oldResponse = try response(original), newResponse = try response(replacement)
        let log = RequestLog()
        SessionURLProtocol.respond = { request in
            log.append(request)
            if request.httpMethod == "DELETE" { return (204, Data()) }
            guard request.httpMethod == "POST", request.url?.path == "/neon/v1/device-sessions" else {
                throw URLError(.unsupportedURL)
            }
            return (200, request.url?.host == replacement.url.host ? newResponse : oldResponse)
        }
        let accessToken = "synthetic-token-for-both-servers"
        let withoutToken = await store.connect(to: replacement.url.absoluteString, accessToken: " ")
        XCTAssertFalse(withoutToken)
        XCTAssertTrue(log.requests.isEmpty)
        let connected = await store.connect(to: replacement.url.absoluteString, accessToken: accessToken)
        XCTAssertTrue(connected)
        XCTAssertEqual(storage.saved, replacement)
        XCTAssertEqual(storage.archived, [original])
        XCTAssertNil(store.chat(oldID))
        store.newChat()
        let newID = try XCTUnwrap(store.selectedID)
        store.setDraft(newID, text: "New server draft")
        store.background()

        let restored = try makeStore(storage)
        XCTAssertEqual(restored.serverAddress, replacement.url.absoluteString)
        XCTAssertEqual(restored.chat(newID)?.draft, "New server draft")
        XCTAssertNil(restored.chat(oldID))
        let switchedBack = await restored.connect(to: original.url.absoluteString, accessToken: accessToken)
        XCTAssertTrue(switchedBack)
        XCTAssertEqual(storage.saved, original)
        XCTAssertEqual(storage.archived, [original, replacement])
        XCTAssertEqual(restored.chat(oldID)?.draft, "Old server draft")
        XCTAssertTrue(restored.chat(oldID)?.messages.contains {
            $0.content == "Queued on the old server" && $0.status == .sending
        } == true)
        XCTAssertNil(restored.chat(newID))

        let enrollments = log.requests.filter { $0.httpMethod == "POST" }
        XCTAssertEqual(enrollments.map { $0.url?.host }, [replacement.url.host, original.url.host])
        for request in enrollments {
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer \(accessToken)")
            XCTAssertNil(request.value(forHTTPHeaderField: "X-OpenChat-Server-ID"))
            let body = try JSONDecoder().decode([String: String].self, from: XCTUnwrap(request.httpBody))
            XCTAssertEqual(body, ["deviceId": storage.deviceID.pathID])
        }
    }
    func testEnrollmentCannotAdoptCredentialsForAnotherAddress() async throws {
        let storage = FakeBackendSessionStorage()
        let issued = try credentials(address: "https://other.example.test")
        let store = try makeStore(storage, create: { _, _, _ in issued })
        let connected = await store.connect(to: "https://requested.example.test", accessToken: "synthetic-access-token")
        XCTAssertFalse(connected)
        XCTAssertFalse(store.isRemote)
        XCTAssertNil(storage.saved)
    }
    func testLateBootstrapCannotAdoptAfterBackgroundCancellation() async throws {
        let storage = FakeBackendSessionStorage()
        var pending: CheckedContinuation<BackendCredentials, Error>?
        let address = "https://neon.example.test"
        let store = try makeStore(storage, create: { _, _, _ in try await withCheckedThrowingContinuation { pending = $0 } })
        let task = Task { await store.connect(to: address, accessToken: "synthetic-access-token") }
        await eventually { pending != nil }
        store.background()
        pending?.resume(returning: try credentials(address: address))
        let connected = await task.value
        XCTAssertFalse(connected)
        XCTAssertNil(storage.saved)
        XCTAssertTrue(store.needsBackendConnection)
    }
    func testUnauthorizedSessionPreservesOutboxAndDraftForReauthentication() async throws {
        let issued = try credentials()
        let root = directory.appendingPathComponent("expired")
        let remote = try RemoteChatStore(client: BackendClient(issued, session: session), directory: root)
        remote.newChat(); let id = try XCTUnwrap(remote.selectedID)
        remote.setDraft(id, text: "Queued message"); remote.enqueue(id)
        remote.setDraft(id, text: "Next unsent draft")
        let before = try Data(contentsOf: root.appendingPathComponent("outbox.data"))
        SessionURLProtocol.respond = { _ in (401, Data("{\"error\":\"Unauthorized\"}".utf8)) }
        remote.start()
        await eventually { remote.requiresAuthentication }
        XCTAssertEqual(try Data(contentsOf: root.appendingPathComponent("outbox.data")), before)
        XCTAssertEqual(remote.chat(id)?.draft, "Next unsent draft")
        XCTAssertTrue(remote.connectionStatus.contains("Reconnect"))
        remote.suspend()
    }
    func testReauthenticationPreservesCurrentWorkspaceAndRejectsAnotherWorkspace() async throws {
        let storage = FakeBackendSessionStorage()
        let address = "https://neon.example.test"
        let previous = try credentials(address: address)
        storage.saved = previous
        let store = try makeStore(storage)
        store.newChat(); let id = try XCTUnwrap(store.selectedID)
        store.setDraft(id, text: "Keep my existing workspace draft")

        let log = RequestLog()
        SessionURLProtocol.respond = { request in
            guard request.httpMethod == "GET", request.url?.path == "/v1/capabilities" else {
                throw URLError(.unsupportedURL)
            }
            log.append(request)
            return (401, Data("{}".utf8))
        }
        store.activate()
        await eventually { store.authenticationRequired }
        store.background()
        XCTAssertEqual(log.requests.first?.value(forHTTPHeaderField: "Authorization"), "Bearer \(previous.token)")
        XCTAssertTrue(store.needsBackendConnection)

        let other = try credentials(address: address)
        let renewed = try credentials(address: address, pin: XCTUnwrap(previous.serverID),
                                      token: String(repeating: "renewed-session-", count: 4))
        let otherResponse = try response(other), renewedResponse = try response(renewed)
        SessionURLProtocol.respond = { request in
            guard request.httpMethod == "POST", request.url?.path == "/v1/device-sessions" else {
                throw URLError(.unsupportedURL)
            }
            switch request.value(forHTTPHeaderField: "Authorization") {
            case "Bearer synthetic-other-workspace-token": return (200, otherResponse)
            case "Bearer synthetic-current-workspace-token": return (200, renewedResponse)
            default: return (401, Data("{}".utf8))
            }
        }
        let switched = await store.connect(to: previous.url.absoluteString, accessToken: "synthetic-other-workspace-token")
        XCTAssertFalse(switched)
        XCTAssertEqual(storage.saved, previous)
        XCTAssertEqual(store.chat(id)?.draft, "Keep my existing workspace draft")
        XCTAssertTrue(store.needsBackendConnection)
        guard case .failed(let message) = store.bootstrap else { return XCTFail("Expected workspace mismatch") }
        XCTAssertTrue(message.contains("different workspace"))

        let reconnected = await store.connect(to: previous.url.absoluteString, accessToken: "synthetic-current-workspace-token")
        XCTAssertTrue(reconnected)
        XCTAssertEqual(storage.saved, renewed)
        XCTAssertTrue(storage.archived.isEmpty)
        XCTAssertEqual(store.chat(id)?.draft, "Keep my existing workspace draft")
        XCTAssertFalse(store.authenticationRequired)
        XCTAssertFalse(store.needsBackendConnection)
    }
    func testSessionDeviceIDPersistsAndIsIndependentOfPushRotation() throws {
        let suite = "Neon.SessionIdentityTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let first = SystemBackendSessionStorage(defaults: defaults).deviceID
        _ = PushCoordinator(defaults: defaults).rotateRegistration()
        XCTAssertEqual(SystemBackendSessionStorage(defaults: defaults).deviceID, first)
    }
    func testPushRegistrationDoesNotReuseAnotherWorkspaceSignature() async throws {
        let storage = FakeBackendSessionStorage()
        let push = storage.pushCoordinator()
        let one = try credentials(), two = try credentials()
        let log = RequestLog()
        SessionURLProtocol.respond = { request in
            log.append(request)
            if request.value(forHTTPHeaderField: "X-OpenChat-Server-ID") == one.serverID?.pathID { return (200, Data("{}".utf8)) }
            return (409, Data("{\"error\":\"Device token belongs to another workspace\"}".utf8))
        }
        try await push.registerDevice(token: "synthetic-apns-token", with: BackendClient(one, session: session))
        do {
            try await push.registerDevice(token: "synthetic-apns-token", with: BackendClient(two, session: session))
            XCTFail("A different workspace must not reuse the previous registration signature")
        } catch let failure as BackendFailure { XCTAssertEqual(failure.status, 409) }
        XCTAssertEqual(log.requests.count, 2)
        XCTAssertEqual(log.requests.map { $0.value(forHTTPHeaderField: "X-OpenChat-Server-ID") }, [one.serverID?.pathID, two.serverID?.pathID])
    }
}
