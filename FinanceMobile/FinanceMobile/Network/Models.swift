import Foundation

struct BalanceResponse: Codable {
    let currency: String
    let totalIncome: Int
    let totalExpense: Int
    let totalSavingsPending: Int
    let balance: Int
    let asOf: String
    
    enum CodingKeys: String, CodingKey {
        case currency
        case balance
        case totalIncome = "total_income"
        case totalExpense = "total_expense"
        case totalSavingsPending = "total_savings_pending"
        case asOf = "as_of"
    }
}

struct FinancialGoal: Codable, Identifiable {
    let id: Int
    let name: String
    let targetAmount: Int
    let currentAmount: Int
    let deadline: String?
    let isCompleted: Bool
    let createdAt: String
    let completedAt: String?
    
    enum CodingKeys: String, CodingKey {
        case id, name, deadline
        case targetAmount = "target_amount"
        case currentAmount = "current_amount"
        case isCompleted = "is_completed"
        case createdAt = "created_at"
        case completedAt = "completed_at"
    }
}

struct IncomeSource: Codable, Identifiable {
    let id: Int
    let name: String
    let type: String
}

struct ExpenseCategory: Codable, Identifiable {
    let id: Int
    let name: String
}

struct MonthRecord: Codable, Identifiable {
    let id: Int
    let year: Int
    let month: Int
}



struct Expense: Codable, Identifiable {
    let id: Int
    let amount: Int
    let description: String
    let date: String
    let category: Int
    let monthRecord: Int
    
    enum CodingKeys: String, CodingKey {
        case id, amount, description, date, category
        case monthRecord = "month_record"
    }
}

struct MonthlyIncome: Codable, Identifiable {
    let id: Int
    let amount: Int
    let notes: String
    let source: Int
    let monthRecord: Int
    let hourlyRate: Double?
    let hoursWorked: Double?
    
    enum CodingKeys: String, CodingKey {
        case id, amount, notes, source
        case monthRecord = "month_record"
        case hourlyRate = "hourly_rate"
        case hoursWorked = "hours_worked"
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        amount = try container.decode(Int.self, forKey: .amount)
        notes = try container.decodeIfPresent(String.self, forKey: .notes) ?? ""
        source = try container.decode(Int.self, forKey: .source)
        monthRecord = try container.decode(Int.self, forKey: .monthRecord)
        
        // Django DecimalField is serialized as a string like "25.00"
        if let stringVal = try? container.decodeIfPresent(String.self, forKey: .hourlyRate) {
            hourlyRate = Double(stringVal)
        } else {
            hourlyRate = try container.decodeIfPresent(Double.self, forKey: .hourlyRate)
        }
        
        if let stringVal = try? container.decodeIfPresent(String.self, forKey: .hoursWorked) {
            hoursWorked = Double(stringVal)
        } else {
            hoursWorked = try container.decodeIfPresent(Double.self, forKey: .hoursWorked)
        }
    }
}

struct TransactionItem: Identifiable {
    let id: String
    let title: String
    let amount: Int
    let date: String
    let type: TransactionType
}

enum TransactionType {
    case income, expense
}

struct StatisticsResponse: Codable {
    let year: String
    let period: String
    let totalIncome: Int
    let totalExpense: Int
    let byCategory: [String: Int]
    let bySource: [String: Int]
    let monthlyBreakdown: [MonthlyBreakdown]
    
    enum CodingKeys: String, CodingKey {
        case year, period
        case totalIncome = "total_income"
        case totalExpense = "total_expense"
        case byCategory = "by_category"
        case bySource = "by_source"
        case monthlyBreakdown = "monthly_breakdown"
    }
}

struct MonthlyBreakdown: Codable, Identifiable {
    let month: Int
    let year: Int
    let income: Int
    let expense: Int
    let isPredicted: Bool
    let incomes: [StatIncome]
    let expenses: [StatExpense]
    
    var id: Int { year * 100 + month }
    
    enum CodingKeys: String, CodingKey {
        case month, year, income, expense
        case isPredicted = "is_predicted"
        case incomes, expenses
    }
}

struct StatIncome: Codable, Identifiable {
    var id: String { source + "\(amount)" }
    let source: String
    let amount: Int
}

struct StatExpense: Codable, Identifiable {
    var id: String { description + "\(amount)" }
    let description: String
    let amount: Int
}

struct TaskItem: Codable, Identifiable {
    let id: Int
    let title: String
    let notes: String
    let dueDate: String?
    let priority: String
    let isCompleted: Bool
    let createdAt: String
    
    enum CodingKeys: String, CodingKey {
        case id, title, notes, priority
        case dueDate = "due_date"
        case isCompleted = "is_completed"
        case createdAt = "created_at"
    }
}

struct EmptyResponse: Codable {}
