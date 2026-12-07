import Foundation
import Combine

class LoginViewModel: ObservableObject {
    @Published var email = ""
    @Published var password = ""
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    func login() {
        guard !email.isEmpty && !password.isEmpty else {
            errorMessage = "Please enter both email and password."
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        Task {
            do {
                try await AuthService.shared.login(email: email, password: password)
                self.isLoading = false
            } catch {
                self.isLoading = false
                if error.localizedDescription.contains("401") {
                    self.errorMessage = "Credentials don't match."
                } else {
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }
}
