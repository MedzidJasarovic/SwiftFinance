import Foundation
import Combine

class RegisterViewModel: ObservableObject {
    // Step tracking
    @Published var currentStep = 1
    let totalSteps = 5
    
    // Step 1: Account
    @Published var email = ""
    @Published var password = ""
    @Published var confirmPassword = ""
    
    // Step 2: Name
    @Published var firstName = ""
    @Published var lastName = ""
    
    // Step 3: About You
    @Published var selectedGender = ""
    @Published var dateOfBirth = Calendar.current.date(byAdding: .year, value: -20, to: Date()) ?? Date()
    @Published var hasSetDateOfBirth = false
    
    // Step 4: Financial Setup
    @Published var selectedCurrency = "USD"
    @Published var savingsGoal = ""
    
    let genderOptions = ["male", "female","prefer_not_to_say"]
    let genderLabels = ["Male", "Female", "Prefer not to say"]
    let currencies = ["USD", "EUR","RSD","GBP", "BAM", "CHF", "CAD", "AUD", "JPY", "CNY", "INR"]
    
    // State
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var registrationComplete = false
    
    // MARK: - Validation
    
    var isStep1Valid: Bool {
        !email.isEmpty && !password.isEmpty && password == confirmPassword && password.count >= 8
    }
    
    var step1Error: String? {
        if email.isEmpty || password.isEmpty || confirmPassword.isEmpty { return nil }
        if password.count < 8 { return "Password must be at least 8 characters." }
        if password != confirmPassword { return "Passwords do not match." }
        return nil
    }
    
    var isStep2Valid: Bool {
        !firstName.isEmpty
    }
    
    // MARK: - Actions
    
    func nextStep() {
        if currentStep == 1 {
            createAccount()
        } else if currentStep < totalSteps {
            currentStep += 1
        }
    }
    
    func finishOnboarding() {
        updateProfileAndFinish()
    }
    
    private func createAccount() {
        isLoading = true
        errorMessage = nil
        
        Task { @MainActor in
            do {
                try await AuthService.shared.register(email: email, password: password)
                self.isLoading = false
                self.currentStep = 2
            } catch {
                self.isLoading = false
                self.errorMessage = error.localizedDescription
            }
        }
    }
    
    private func updateProfileAndFinish() {
        isLoading = true
        errorMessage = nil
        
        let goal = Int(savingsGoal)
        
        Task { @MainActor in
            do {
                try await AuthService.shared.updateProfile(
                    firstName: firstName.isEmpty ? nil : firstName,
                    lastName: lastName.isEmpty ? nil : lastName,
                    currency: selectedCurrency,
                    gender: selectedGender.isEmpty ? nil : selectedGender,
                    dateOfBirth: hasSetDateOfBirth ? dateOfBirth : nil,
                    savingsGoal: goal
                )
                self.isLoading = false
                self.registrationComplete = true
                self.currentStep = 5
                
                // After showing the success screen for 2 seconds, transition to Dashboard
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                    AuthService.shared.completeOnboarding()
                }
            } catch {
                self.isLoading = false
                self.errorMessage = error.localizedDescription
            }
        }
    }
}
