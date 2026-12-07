import Foundation
import Combine

class DashboardViewModel: ObservableObject {
    @Published var balance: BalanceResponse?
    @Published var userProfile: UserProfile?
    
    @Published var allIncomes: [MonthlyIncome] = []
    @Published var allExpenses: [Expense] = []
    
    @Published var monthRecords: [MonthRecord] = []
    @Published var selectedMonthRecordId: Int?
    
    @Published var incomeSources: [IncomeSource] = []
    @Published var expenseCategories: [ExpenseCategory] = []
    
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // MARK: - Month-Filtered Data
    
    var isAllTime: Bool {
        selectedMonthRecordId == nil
    }
    
    var selectedMonthIncomes: [MonthlyIncome] {
        if isAllTime { return allIncomes }
        return allIncomes.filter { $0.monthRecord == selectedMonthRecordId }
    }
    
    var selectedMonthExpenses: [Expense] {
        if isAllTime { return allExpenses }
        return allExpenses.filter { $0.monthRecord == selectedMonthRecordId }
    }
    
    var displayIncomeTotal: Int {
        selectedMonthIncomes.reduce(0) { $0 + $1.amount }
    }
    
    var displayExpenseTotal: Int {
        selectedMonthExpenses.reduce(0) { $0 + $1.amount }
    }
    
    func incomeSourceName(for sourceId: Int) -> String {
        incomeSources.first(where: { $0.id == sourceId })?.name ?? "Unknown"
    }
    
    func incomeSourceType(for sourceId: Int) -> String {
        incomeSources.first(where: { $0.id == sourceId })?.type ?? "variable"
    }
    
    func expenseCategoryName(for categoryId: Int) -> String {
        expenseCategories.first(where: { $0.id == categoryId })?.name ?? "Unknown"
    }
    
    // MARK: - Fetch
    
    @MainActor
    func fetchDashboardData() async {
        isLoading = true
        errorMessage = nil
        
        let token = AuthService.shared.getAccessToken()
        
        do {
            async let balanceTask: BalanceResponse = APIClient.shared.request(endpoint: "/api/finance/balance/", method: "GET", token: token)
            async let incomeTask: [MonthlyIncome] = APIClient.shared.request(endpoint: "/api/finance/incomes/", method: "GET", token: token)
            async let expenseTask: [Expense] = APIClient.shared.request(endpoint: "/api/finance/expenses/", method: "GET", token: token)
            async let profileTask: UserProfile = APIClient.shared.request(endpoint: "/api/users/me/", method: "GET", token: token)
            async let recordsTask: [MonthRecord] = APIClient.shared.request(endpoint: "/api/finance/month-records/", method: "GET", token: token)
            async let sourcesTask: [IncomeSource] = APIClient.shared.request(endpoint: "/api/finance/income-sources/", method: "GET", token: token)
            async let categoriesTask: [ExpenseCategory] = APIClient.shared.request(endpoint: "/api/finance/expense-categories/", method: "GET", token: token)
            
            let (balanceRes, incomes, expenses, profile, records, sources, categories) = try await (balanceTask, incomeTask, expenseTask, profileTask, recordsTask, sourcesTask, categoriesTask)
            
            self.balance = balanceRes
            self.userProfile = profile
            self.monthRecords = records
            self.incomeSources = sources
            self.expenseCategories = categories
            self.allIncomes = incomes
            self.allExpenses = expenses
            
        } catch is CancellationError {
            // Ignore Swift concurrency cancellation
        } catch let error as URLError where error.code == .cancelled {
            // Ignore URLSession cancellation
        } catch {
            self.errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    // MARK: - Actions
    
    @MainActor
    func addIncomeSource(name: String, type: String) async throws {
        let body: [String: String] = ["name": name, "type": type]
        let bodyData = try JSONEncoder().encode(body)
        let _: IncomeSource = try await APIClient.shared.request(
            endpoint: "/api/finance/income-sources/",
            method: "POST",
            body: bodyData,
            token: AuthService.shared.getAccessToken()
        )
        await fetchDashboardData()
    }
    
    @MainActor
    func addExpenseCategory(name: String) async throws {
        let body: [String: String] = ["name": name]
        let bodyData = try JSONEncoder().encode(body)
        let _: ExpenseCategory = try await APIClient.shared.request(
            endpoint: "/api/finance/expense-categories/",
            method: "POST",
            body: bodyData,
            token: AuthService.shared.getAccessToken()
        )
        await fetchDashboardData()
    }
    
    @MainActor
    func createMonthRecord(year: Int, month: Int) async throws {
        let body: [String: Int] = ["year": year, "month": month]
        let bodyData = try JSONEncoder().encode(body)
        let record: MonthRecord = try await APIClient.shared.request(
            endpoint: "/api/finance/month-records/",
            method: "POST",
            body: bodyData,
            token: AuthService.shared.getAccessToken()
        )
        self.selectedMonthRecordId = record.id
        await fetchDashboardData()
    }
    
    @MainActor
    func addExpense(amount: Int, description: String, date: Date, categoryId: Int, monthRecordId: Int) async throws {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateString = formatter.string(from: date)
        
        let body: [String: Any] = [
            "amount": amount,
            "description": description,
            "date": dateString,
            "category": categoryId,
            "month_record": monthRecordId
        ]
        let bodyData = try JSONSerialization.data(withJSONObject: body)
        let _: Expense = try await APIClient.shared.request(
            endpoint: "/api/finance/expenses/",
            method: "POST",
            body: bodyData,
            token: AuthService.shared.getAccessToken()
        )
        await fetchDashboardData()
    }
    
    @MainActor
    func addMonthlyIncome(sourceId: Int, monthRecordId: Int, amount: Int?, hourlyRate: Double?, hoursWorked: Double?, notes: String) async throws {
        var body: [String: Any] = [
            "source": sourceId,
            "month_record": monthRecordId,
            "notes": notes
        ]
        
        if let amount = amount {
            body["amount"] = amount
        }
        if let rate = hourlyRate {
            body["hourly_rate"] = rate
        }
        if let hours = hoursWorked {
            body["hours_worked"] = hours
        }
        
        let bodyData = try JSONSerialization.data(withJSONObject: body)
        let _: MonthlyIncome = try await APIClient.shared.request(
            endpoint: "/api/finance/incomes/",
            method: "POST",
            body: bodyData,
            token: AuthService.shared.getAccessToken()
        )
        await fetchDashboardData()
    }
    
    @MainActor
    func updateExpense(id: Int, amount: Int, description: String, date: Date, categoryId: Int, monthRecordId: Int) async throws {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateString = formatter.string(from: date)
        
        let body: [String: Any] = [
            "amount": amount,
            "description": description,
            "date": dateString,
            "category": categoryId,
            "month_record": monthRecordId
        ]
        let bodyData = try JSONSerialization.data(withJSONObject: body)
        let _: Expense = try await APIClient.shared.request(
            endpoint: "/api/finance/expenses/\(id)/",
            method: "PUT",
            body: bodyData,
            token: AuthService.shared.getAccessToken()
        )
        await fetchDashboardData()
    }
    
    @MainActor
    func deleteExpense(id: Int) async throws {
        let _: EmptyResponse = try await APIClient.shared.request(
            endpoint: "/api/finance/expenses/\(id)/",
            method: "DELETE",
            token: AuthService.shared.getAccessToken()
        )
        await fetchDashboardData()
    }
    
    @MainActor
    func updateMonthlyIncome(id: Int, sourceId: Int, monthRecordId: Int, amount: Int?, hourlyRate: Double?, hoursWorked: Double?, notes: String) async throws {
        var body: [String: Any] = [
            "source": sourceId,
            "month_record": monthRecordId,
            "notes": notes
        ]
        
        if let amount = amount {
            body["amount"] = amount
        }
        if let rate = hourlyRate {
            body["hourly_rate"] = rate
        }
        if let hours = hoursWorked {
            body["hours_worked"] = hours
        }
        
        let bodyData = try JSONSerialization.data(withJSONObject: body)
        let _: MonthlyIncome = try await APIClient.shared.request(
            endpoint: "/api/finance/incomes/\(id)/",
            method: "PUT",
            body: bodyData,
            token: AuthService.shared.getAccessToken()
        )
        await fetchDashboardData()
    }
    
    @MainActor
    func deleteMonthlyIncome(id: Int) async throws {
        let _: EmptyResponse = try await APIClient.shared.request(
            endpoint: "/api/finance/incomes/\(id)/",
            method: "DELETE",
            token: AuthService.shared.getAccessToken()
        )
        await fetchDashboardData()
    }
}
