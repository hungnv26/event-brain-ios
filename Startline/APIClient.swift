import Foundation

/// Thin client over the Startline AI server (running on the Mac,
/// reached over Tailscale). Base URL is user-configurable in Settings.
struct APIClient {
    /// Set your server in the Settings tab on first launch. This placeholder
    /// is intentionally not a real address — use your Mac's Tailscale IP
    /// (`tailscale ip -4`) or LAN address, e.g. http://100.x.y.z:8095
    static let defaultBaseURL = "http://your-server:8095"

    static var baseURL: String {
        UserDefaults.standard.string(forKey: "serverURL") ?? defaultBaseURL
    }

    static func get<T: Decodable>(_ path: String,
                                  _ query: [String: String] = [:],
                                  timeout: TimeInterval = 30) async throws -> T {
        guard var comps = URLComponents(string: baseURL + path) else {
            throw URLError(.badURL)
        }
        if !query.isEmpty {
            comps.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        guard let url = comps.url else { throw URLError(.badURL) }
        var req = URLRequest(url: url)
        req.timeoutInterval = timeout
        let (data, _) = try await URLSession.shared.data(for: req)
        return try JSONDecoder().decode(T.self, from: data)
    }

    static func events() async throws -> [EventInfo] {
        try await get("/api/events")
    }

    static func schedule(day: String, event: String) async throws -> ScheduleResponse {
        try await get("/api/schedule", ["day": day, "event": event])
    }

    static func diff(slug: String, event: String) async throws -> DiffResponse {
        try await get("/api/diff", ["slug": slug, "event": event], timeout: 60)
    }

    static func ask(_ question: String, event: String?) async throws -> AskResponse {
        var q = ["q": question]
        if let event { q["event"] = event }
        return try await get("/ask", q, timeout: 90)
    }

    static func docs(event: String) async throws -> DocsResponse {
        try await get("/api/docs", ["event": event])
    }

    static func faq(event: String) async throws -> FAQResponse {
        try await get("/api/faq", ["event": event])
    }

    /// URL for streaming one source document (PDF/image) from the server.
    static func fileURL(event: String, path: String) -> URL? {
        guard var comps = URLComponents(string: baseURL + "/api/file") else { return nil }
        comps.queryItems = [
            URLQueryItem(name: "event", value: event),
            URLQueryItem(name: "path", value: path),
        ]
        return comps.url
    }

    static func healthy() async -> Bool {
        struct Health: Decodable { let ok: Bool }
        let h: Health? = try? await get("/health", timeout: 5)
        return h?.ok ?? false
    }
}
