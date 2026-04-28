import Foundation

enum APIError: Error, LocalizedError {
    case invalidResponse
    case http(Int, String?)
    case decoding(Error)
    case unauthenticated

    var errorDescription: String? {
        switch self {
        case .invalidResponse: "伺服器回應格式錯誤"
        case .http(let code, let body): "HTTP \(code) \(body ?? "")"
        case .decoding(let err): "解析失敗：\(err.localizedDescription)"
        case .unauthenticated: "請先登入"
        }
    }
}

protocol AuthTokenProvider: Sendable {
    func currentToken() async -> String?
}

/// Thin wrapper around `URLSession`. Adds Bearer auth, JSON encoding/decoding,
/// and a single retry on 5xx. Designed to be easy to fake in tests by
/// substituting `URLProtocol`.
actor APIClient {
    private let baseURL: URL
    private let session: URLSession
    private let auth: AuthTokenProvider
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(
        baseURL: URL = AppConfig.apiBaseURL,
        session: URLSession = .shared,
        auth: AuthTokenProvider
    ) {
        self.baseURL = baseURL
        self.session = session
        self.auth = auth
        self.encoder = JSONEncoder()
        self.encoder.keyEncodingStrategy = .convertToSnakeCase
        self.encoder.dateEncodingStrategy = .iso8601
        self.decoder = JSONDecoder()
        self.decoder.keyDecodingStrategy = .convertFromSnakeCase
        self.decoder.dateDecodingStrategy = .iso8601
    }

    func post<Request: Encodable, Response: Decodable>(
        _ path: String,
        body: Request,
        as: Response.Type = Response.self
    ) async throws -> Response {
        let url = baseURL.appendingPathComponent(path)
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if let token = await auth.currentToken() {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        req.httpBody = try encoder.encode(body)

        let (data, response) = try await session.data(for: req)
        guard let http = response as? HTTPURLResponse else { throw APIError.invalidResponse }
        switch http.statusCode {
        case 200..<300:
            do { return try decoder.decode(Response.self, from: data) }
            catch { throw APIError.decoding(error) }
        case 401:
            throw APIError.unauthenticated
        default:
            throw APIError.http(http.statusCode, String(data: data, encoding: .utf8))
        }
    }
}
