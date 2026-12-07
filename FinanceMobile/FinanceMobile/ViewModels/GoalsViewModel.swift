import Foundation
import Combine

class GoalsViewModel: ObservableObject {
    @Published var goals: [FinancialGoal] = []
    @Published var balance: BalanceResponse?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    var pendingGoals: [FinancialGoal] {
        goals.filter { !$0.isCompleted }
            .sorted { ($0.createdAt) > ($1.createdAt) }
    }
    
    var completedGoals: [FinancialGoal] {
        goals.filter { $0.isCompleted }
            .sorted { ($0.completedAt ?? "") > ($1.completedAt ?? "") }
    }
    
    @MainActor
    func fetchGoals() async {
        isLoading = true
        errorMessage = nil
        
        let token = AuthService.shared.getAccessToken()
        
        do {
            async let goalsTask: [FinancialGoal] = APIClient.shared.request(endpoint: "/api/finance/goals/", method: "GET", token: token)
            async let balanceTask: BalanceResponse = APIClient.shared.request(endpoint: "/api/finance/balance/", method: "GET", token: token)
            
            let (fetchedGoals, fetchedBalance) = try await (goalsTask, balanceTask)
            self.goals = fetchedGoals
            self.balance = fetchedBalance
        } catch is CancellationError {
            // Ignore Swift concurrency cancellation
        } catch let error as URLError where error.code == .cancelled {
            // Ignore URLSession cancellation
        } catch {
            self.errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    @MainActor
    func addGoal(name: String, targetAmount: Int, deadline: Date?) async throws {
        var body: [String: Any] = [
            "name": name,
            "target_amount": targetAmount
        ]
        
        if let deadline = deadline {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            body["deadline"] = formatter.string(from: deadline)
        }
        
        let bodyData = try JSONSerialization.data(withJSONObject: body)
        let _: FinancialGoal = try await APIClient.shared.request(
            endpoint: "/api/finance/goals/",
            method: "POST",
            body: bodyData,
            token: AuthService.shared.getAccessToken()
        )
        await fetchGoals()
    }
    
    @MainActor
    func commitMoney(goalId: Int, amount: Int) async throws {
        let body: [String: Any] = ["amount": amount]
        let bodyData = try JSONSerialization.data(withJSONObject: body)
        
        let _: FinancialGoal = try await APIClient.shared.request(
            endpoint: "/api/finance/goals/\(goalId)/commit_money/",
            method: "POST",
            body: bodyData,
            token: AuthService.shared.getAccessToken()
        )
        await fetchGoals()
    }
    
    @MainActor
    func deductMoney(goalId: Int, amount: Int) async throws {
        let body: [String: Any] = ["amount": amount]
        let bodyData = try JSONSerialization.data(withJSONObject: body)
        
        let _: FinancialGoal = try await APIClient.shared.request(
            endpoint: "/api/finance/goals/\(goalId)/deduct_money/",
            method: "POST",
            body: bodyData,
            token: AuthService.shared.getAccessToken()
        )
        await fetchGoals()
    }
    
    @MainActor
    func completeGoal(goalId: Int) async throws {
        let _: FinancialGoal = try await APIClient.shared.request(
            endpoint: "/api/finance/goals/\(goalId)/complete_goal/",
            method: "POST",
            token: AuthService.shared.getAccessToken()
        )
        await fetchGoals()
    }
    
    @MainActor
    func deleteGoal(goalId: Int) async throws {
        let _: EmptyResponse = try await APIClient.shared.request(
            endpoint: "/api/finance/goals/\(goalId)/",
            method: "DELETE",
            token: AuthService.shared.getAccessToken()
        )
        await fetchGoals()
    }
}
