import Foundation
import Combine

struct LoginRequest: Codable {
    let email: String
    let password: String
}

struct RegisterRequest: Codable {
    let email: String
    let password: String
}

struct ProfileUpdateRequest: Codable {
    let first_name: String?
    let last_name: String?
    let currency: String?
    let gender: String?
    let date_of_birth: String?
    let savings_goal: Int?
}

struct TokenResponse: Codable {
    let access: String
    let refresh: String
}

struct UserProfile: Codable {
    let id: Int
    let email: String
    let first_name: String
    let last_name: String
    let currency: String
    let gender: String?
    let date_of_birth: String?
    let savings_goal: Int?
}

class AuthService: ObservableObject {
    static let shared = AuthService()
    @Published var isAuthenticated: Bool = false
    @Published var isOnboarding: Bool = false
    
    private init() {
        self.isAuthenticated = KeychainHelper.shared.read(service: "access-token", account: "finance") != nil
    }
    
    func login(email: String, password: String) async throws {
        let loginRequest = LoginRequest(email: email, password: password)
        let bodyData = try JSONEncoder().encode(loginRequest)
        
        let response: TokenResponse = try await APIClient.shared.request(
            endpoint: "/api/auth/token/",
            method: "POST",
            body: bodyData
        )
        
        if let accessData = response.access.data(using: .utf8) {
            KeychainHelper.shared.save(accessData, service: "access-token", account: "finance")
            self.isAuthenticated = true
        }
    }
    
    func register(email: String, password: String) async throws {
        let registerRequest = RegisterRequest(email: email, password: password)
        let bodyData = try JSONEncoder().encode(registerRequest)
        
        // Register the user
        let _: UserProfile = try await APIClient.shared.request(
            endpoint: "/api/users/register/",
            method: "POST",
            body: bodyData
        )
        
        // Get a token but DON'T set isAuthenticated yet (onboarding still in progress)
        let loginRequest = LoginRequest(email: email, password: password)
        let loginBody = try JSONEncoder().encode(loginRequest)
        let response: TokenResponse = try await APIClient.shared.request(
            endpoint: "/api/auth/token/",
            method: "POST",
            body: loginBody
        )
        
        if let accessData = response.access.data(using: .utf8) {
            KeychainHelper.shared.save(accessData, service: "access-token", account: "finance")
            // Note: NOT setting isAuthenticated here so the RegisterView stays alive
        }
    }
    
    func updateProfile(firstName: String?, lastName: String?, currency: String?, gender: String?, dateOfBirth: Date?, savingsGoal: Int?) async throws {
        guard let token = getAccessToken() else { return }
        
        var dobString: String? = nil
        if let dob = dateOfBirth {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            dobString = formatter.string(from: dob)
        }
        
        let profileUpdate = ProfileUpdateRequest(
            first_name: firstName,
            last_name: lastName,
            currency: currency,
            gender: gender,
            date_of_birth: dobString,
            savings_goal: savingsGoal
        )
        
        let bodyData = try JSONEncoder().encode(profileUpdate)
        
        let _: UserProfile = try await APIClient.shared.request(
            endpoint: "/api/users/me/",
            method: "PUT",
            body: bodyData,
            token: token
        )
    }
    
    func logout() {
        KeychainHelper.shared.delete(service: "access-token", account: "finance")
        self.isAuthenticated = false
        self.isOnboarding = false
    }
    
    func completeOnboarding() {
        self.isOnboarding = false
        self.isAuthenticated = true
    }
    
    func getAccessToken() -> String? {
        guard let data = KeychainHelper.shared.read(service: "access-token", account: "finance") else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
