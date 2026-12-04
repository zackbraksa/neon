import Foundation

struct RouterError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

struct OpenRouterCatalog {
    private let session: URLSession
    init(session: URLSession? = nil) {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 120
        config.timeoutIntervalForResource = 3600
        self.session = session ?? URLSession(configuration: config)
    }
    func models() async throws -> [RouterModel] {
        let (data, response) = try await session.data(from: URL(string: "https://openrouter.ai/api/v1/models")!)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw RouterError(message: "Could not load the model catalog. You can enter a model ID manually.")
        }
        struct Catalog: Decodable { let data: [RouterModel] }
        return try JSONDecoder().decode(Catalog.self, from: data).data.sorted { $0.name < $1.name }
    }
}
