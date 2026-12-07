import Foundation
import Combine

class AccountViewModel: ObservableObject {
    @Published var userProfile: UserProfile?
    @Published var balance: BalanceResponse?
    
    @Published var firstName = ""
    @Published var lastName = ""
    @Published var currency = ""
    @Published var oldPassword = ""
    @Published var newPassword = ""
    @Published var confirmPassword = ""
    
    let supportedCurrencies = ["USD", "EUR", "RSD", "GBP", "BAM", "CHF", "CAD", "AUD", "JPY", "CNY", "INR"]

    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var successMessage: String?
    
    @Published var monthRecordsCount: Int = 0
    
    var averageMonthlyIncome: Int {
        guard monthRecordsCount > 0 else { return balance?.totalIncome ?? 0 }
        return (balance?.totalIncome ?? 0) / monthRecordsCount
    }
    
    var averageMonthlyExpenses: Int {
        guard monthRecordsCount > 0 else { return balance?.totalExpense ?? 0 }
        return (balance?.totalExpense ?? 0) / monthRecordsCount
    }

    @MainActor
    func fetchProfileData() async {
        isLoading = true
        errorMessage = nil
        
        do {
            let token = AuthService.shared.getAccessToken()
            
            // Fetch profile
            async let profileTask: UserProfile = APIClient.shared.request(
                endpoint: "/api/users/me/",
                method: "GET",
                token: token
            )
            
            // Fetch balance
            async let balanceTask: BalanceResponse = APIClient.shared.request(
                endpoint: "/api/finance/balance/",
                method: "GET",
                token: token
            )
            
            // Fetch month records for averaging
            async let recordsTask: [MonthRecord] = APIClient.shared.request(
                endpoint: "/api/finance/month-records/",
                method: "GET",
                token: token
            )
            
            let (profile, balanceResponse, records) = try await (profileTask, balanceTask, recordsTask)
            
            self.userProfile = profile
            self.firstName = profile.first_name
            self.lastName = profile.last_name
            self.currency = profile.currency
            self.balance = balanceResponse
            self.monthRecordsCount = records.count
            
            isLoading = false
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
        }
    }
    
    @MainActor
    func updateProfile() async {
        isLoading = true
        errorMessage = nil
        successMessage = nil
        
        do {
            try await AuthService.shared.updateProfile(
                firstName: firstName,
                lastName: lastName,
                currency: currency,
                gender: userProfile?.gender,
                dateOfBirth: nil,
                savingsGoal: userProfile?.savings_goal
            )
            
            successMessage = "Profile updated successfully!"
            await fetchProfileData()
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
        }
    }
    
    @MainActor
    func changePassword() async {
        guard !oldPassword.isEmpty && !newPassword.isEmpty && !confirmPassword.isEmpty else {
            errorMessage = "Please fill in all password fields."
            return
        }
        
        guard newPassword == confirmPassword else {
            errorMessage = "New passwords do not match."
            return
        }
        
        isLoading = true
        errorMessage = nil
        successMessage = nil
        
        do {
            let requestBody: [String: String] = [
                "old_password": oldPassword,
                "new_password": newPassword
            ]
            let bodyData = try JSONEncoder().encode(requestBody)
            
            let _: [String: String] = try await APIClient.shared.request(
                endpoint: "/api/users/change-password/",
                method: "PUT",
                body: bodyData,
                token: AuthService.shared.getAccessToken()
            )
            
            // Password changed successfully - clear fields and log out for security
            oldPassword = ""
            newPassword = ""
            confirmPassword = ""
            
            // Allow success message to be seen briefly before logout? 
            // Better to logout immediately and show a message on login screen if possible.
            // For now, logout immediately as requested for robustness.
            AuthService.shared.logout()
            
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
            // Clear passwords on error too for safety
            newPassword = ""
            confirmPassword = ""
        }
    }
}
