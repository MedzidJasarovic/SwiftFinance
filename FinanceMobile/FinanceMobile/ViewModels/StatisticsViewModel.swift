import Foundation
import Combine

class StatisticsViewModel: ObservableObject {
    @Published var statistics: StatisticsResponse?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var filterType: StatFilterType = .both
    
    enum StatFilterType: String, CaseIterable {
        case income = "Income"
        case expense = "Expense"
        case both = "Both"
    }
    
    enum StatRange: String, CaseIterable {
        case last6Months = "Last 6 Months"
        case last12Months = "Last 12 Months"
        case currentYear = "Current Year"
        case allTime = "All Time"
    }
    
    @Published var selectedRange: StatRange = .currentYear
    
    // Selection state for interactivity
    @Published var selectedBreakdown: MonthlyBreakdown?
    @Published var selectedType: TransactionType?
    
    func select(breakdown: MonthlyBreakdown, type: TransactionType) {
        selectedBreakdown = breakdown
        selectedType = type
    }
    
    func deselect() {
        selectedBreakdown = nil
        selectedType = nil
    }
    
    @MainActor
    func fetchStatistics() async {
        isLoading = true
        errorMessage = nil
        
        let token = AuthService.shared.getAccessToken()
        
        var endpoint = "/api/finance/statistics/"
        switch selectedRange {
        case .last6Months:
            endpoint += "?months=6"
        case .last12Months:
            endpoint += "?months=12"
        case .currentYear:
            let year = Calendar.current.component(.year, from: Date())
            endpoint += "?year=\(year)"
        case .allTime:
            // Backend currently handles this by sending high number or just all
            endpoint += "?months=120" // 10 years
        }
        
        do {
            let response: StatisticsResponse = try await APIClient.shared.request(
                endpoint: endpoint,
                method: "GET",
                token: token
            )
            // Backend now returns sorted by year and month
            self.statistics = response
        } catch is CancellationError {
            // Ignore
        } catch let error as URLError where error.code == .cancelled {
            // Ignore
        } catch {
            self.errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    func monthName(for month: Int, year: String? = nil) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "MMM"
        let date = Calendar.current.date(from: DateComponents(year: 2024, month: month, day: 1)) ?? Date()
        let name = fmt.string(from: date)
        
        if selectedRange != .currentYear, let yearStr = year {
            // Include year if multi-year range
            let shortYear = String(yearStr.suffix(2))
            return "\(name) '\(shortYear)"
        }
        return name
    }
}
