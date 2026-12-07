import Foundation

enum NetworkError: Error, LocalizedError {
    case invalidURL
    case noData
    case decodingError(String)
    case serverError(Int, String)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid URL"
        case .noData: return "No data received"
        case .decodingError(let msg): return "Decoding error: \(msg)"
        case .serverError(let code, let msg): 
            if code == 400 {
                return msg // Just return the clean message for bad requests
            }
            return "Server error \(code): \(msg)"
        }
    }
}

class APIClient {
    static let shared = APIClient()
    private let baseURL = "http://127.0.0.1:8000"
    
    private init() {}
    
    private func parseErrorMessage(from data: Data) -> String? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        
        // Try to find the first error message
        // DRF usually returns {"field": ["msg"]} or {"non_field_errors": ["msg"]}
        for value in json.values {
            if let messages = value as? [String], let first = messages.first {
                return first
            } else if let message = value as? String {
                return message
            }
        }
        
        return nil
    }
    
    func request<T: Decodable>(
        endpoint: String,
        method: String = "GET",
        body: Data? = nil,
        token: String? = nil
    ) async throws -> T {
        guard let url = URL(string: baseURL + endpoint) else {
            throw NetworkError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        if let body = body {
            request.httpBody = body
        }
        
        if let token = token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
        
        if statusCode == 204 {
            // No Content: Return empty JSON data to satisfy the decoder if needed
            let emptyJsonData = "{}".data(using: .utf8)!
            let decoded = try JSONDecoder().decode(T.self, from: emptyJsonData)
            return decoded
        }
        
        guard (200...299).contains(statusCode) else {
            let errorMsg = parseErrorMessage(from: data) ?? String(data: data, encoding: .utf8) ?? "Unknown Error"
            
            if statusCode == 401 {
                // Global session invalidation
                Task { @MainActor in
                    AuthService.shared.logout()
                }
            }
            
            throw NetworkError.serverError(statusCode, errorMsg)
        }
        
        do {
            let decoded = try JSONDecoder().decode(T.self, from: data)
            return decoded
        } catch {
            throw NetworkError.decodingError(error.localizedDescription)
        }
    }
}
