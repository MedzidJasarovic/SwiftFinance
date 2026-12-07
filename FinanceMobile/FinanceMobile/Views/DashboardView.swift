import SwiftUI

struct DashboardView: View {
    @ObservedObject var authService = AuthService.shared
    @StateObject private var viewModel = DashboardViewModel()
    
    @State private var showAddExpense = false
    @State private var showAddIncome = false
    @State private var showCreateMonthRecord = false
    
    @State private var selectedExpense: Expense?
    @State private var selectedIncome: MonthlyIncome?
    
    private let monthNames = Calendar.current.monthSymbols
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 25) {
                    // Welcome Header
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Welcome,")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Text("\(viewModel.userProfile?.first_name ?? "Guest")!")
                                .font(.title.bold())
                        }
                        Spacer()
                    }
                    .padding(.horizontal)
                    
                    if viewModel.isLoading && viewModel.balance == nil {
                        ProgressView("Loading...")
                            .padding()
                    } else if let error = viewModel.errorMessage {
                        Text("Error: \(error)")
                            .foregroundColor(.red)
                            .padding()
                    } else if let balance = viewModel.balance {
                        // Month Selector
                        HStack {
                            Text("Records")
                                .font(.headline)
                            Spacer()
                            Menu {
                                Button("All Time") {
                                    viewModel.selectedMonthRecordId = nil
                                }
                                Divider()
                                ForEach(viewModel.monthRecords) { record in
                                    Button("\(monthNames[record.month - 1]) \(String(record.year))") {
                                        viewModel.selectedMonthRecordId = record.id
                                    }
                                }
                                Divider()
                                Button("Create New...") {
                                    showCreateMonthRecord = true
                                }
                            } label: {
                                HStack {
                                    if let selectedId = viewModel.selectedMonthRecordId,
                                       let selected = viewModel.monthRecords.first(where: { $0.id == selectedId }) {
                                        Text("\(monthNames[selected.month - 1]) \(String(selected.year))")
                                    } else {
                                        Text("All Time")
                                    }
                                    Image(systemName: "chevron.down")
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.yellow.opacity(0.2))
                                .foregroundColor(.orange)
                                .cornerRadius(8)
                            }
                        }
                        .padding(.horizontal)

                        // Summary Card
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Total Balance")
                                .font(.headline)
                                .foregroundColor(.secondary)
                            
                            Text("\(balance.balance) \(balance.currency)")
                                .font(.system(size: 34, weight: .bold, design: .rounded))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(15)
                        .padding(.horizontal)
                        
                        // Income/Expense Row
                        HStack(spacing: 15) {
                            DashboardStatCard(
                                title: viewModel.isAllTime ? "Total Income" : "Month Income",
                                amount: viewModel.displayIncomeTotal,
                                currency: balance.currency,
                                color: .green
                            )
                            
                            DashboardStatCard(
                                title: viewModel.isAllTime ? "Total Expenses" : "Month Expenses",
                                amount: viewModel.displayExpenseTotal,
                                currency: balance.currency,
                                color: .red
                            )
                        }
                        .padding(.horizontal)

                        // Quick Actions
                        VStack(alignment: .leading, spacing: 15) {
                            Text("Quick Actions")
                                .font(.headline)
                            
                            HStack(spacing: 15) {
                                QuickActionItem(icon: "banknote.fill", label: "Incomes", color: .green) {
                                    showAddIncome = true
                                }
                                .frame(maxWidth: .infinity)
                                
                                QuickActionItem(icon: "cart.fill", label: "Expenses", color: .red) {
                                    showAddExpense = true
                                }
                                .frame(maxWidth: .infinity)
                            }
                        }
                        .padding(.horizontal)
                        
                        // Month-Specific Incomes
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Image(systemName: "arrow.down.circle.fill")
                                    .foregroundColor(.green)
                                Text("Incomes")
                                    .font(.headline)
                                Spacer()
                                if !viewModel.selectedMonthIncomes.isEmpty {
                                    let total = viewModel.selectedMonthIncomes.reduce(0) { $0 + $1.amount }
                                    Text("\(total) \(balance.currency)")
                                        .font(.subheadline.bold())
                                        .foregroundColor(.green)
                                }
                            }
                            
                            if viewModel.selectedMonthIncomes.isEmpty {
                                Text("No income recorded for this month")
                                    .foregroundColor(.secondary)
                                    .font(.subheadline)
                                    .padding(.vertical, 8)
                                    .frame(maxWidth: .infinity)
                            } else {
                                ForEach(viewModel.selectedMonthIncomes) { income in
                                    IncomeRow(
                                        income: income,
                                        sourceName: viewModel.incomeSourceName(for: income.source),
                                        sourceType: viewModel.incomeSourceType(for: income.source),
                                        currency: balance.currency
                                    )
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        selectedIncome = income
                                    }
                                }
                            }
                        }
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(15)
                        .padding(.horizontal)
                        
                        // Month-Specific Expenses
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Image(systemName: "arrow.up.circle.fill")
                                    .foregroundColor(.red)
                                Text("Expenses")
                                    .font(.headline)
                                Spacer()
                                if !viewModel.selectedMonthExpenses.isEmpty {
                                    let total = viewModel.selectedMonthExpenses.reduce(0) { $0 + $1.amount }
                                    Text("\(total) \(balance.currency)")
                                        .font(.subheadline.bold())
                                        .foregroundColor(.red)
                                }
                            }
                            
                            if viewModel.selectedMonthExpenses.isEmpty {
                                Text("No expenses recorded for this month")
                                    .foregroundColor(.secondary)
                                    .font(.subheadline)
                                    .padding(.vertical, 8)
                                    .frame(maxWidth: .infinity)
                            } else {
                                ForEach(viewModel.selectedMonthExpenses) { expense in
                                    ExpenseRow(
                                        expense: expense,
                                        categoryName: viewModel.expenseCategoryName(for: expense.category),
                                        currency: balance.currency
                                    )
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        selectedExpense = expense
                                    }
                                }
                            }
                        }
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(15)
                        .padding(.horizontal)
                    }
                    
                    Spacer(minLength: 100)
                }
            }
            .navigationBarHidden(true)
            .task {
                await viewModel.fetchDashboardData()
            }
            .refreshable {
                await viewModel.fetchDashboardData()
            }
            .sheet(isPresented: $showAddExpense) {
                AddExpenseSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $showAddIncome) {
                AddIncomeSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $showCreateMonthRecord) {
                CreateMonthRecordSheet(viewModel: viewModel)
            }
            .sheet(item: $selectedExpense) { expense in
                EditExpenseSheet(viewModel: viewModel, expense: expense)
            }
            .sheet(item: $selectedIncome) { income in
                EditIncomeSheet(viewModel: viewModel, income: income)
            }
        }
    }
}

// MARK: - Income Row

struct IncomeRow: View {
    let income: MonthlyIncome
    let sourceName: String
    let sourceType: String
    let currency: String
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(sourceName)
                    .font(.subheadline.bold())
                
                HStack(spacing: 6) {
                    Text(typeLabel)
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(typeColor.opacity(0.15))
                        .foregroundColor(typeColor)
                        .cornerRadius(4)
                    
                    if sourceType == "hourly", let rate = income.hourlyRate, let hours = income.hoursWorked {
                        Text("\(String(format: "%.1f", rate))/hr × \(String(format: "%.1f", hours))h")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                if !income.notes.isEmpty {
                    Text(income.notes)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
            
            Spacer()
            
            Text("+\(income.amount) \(currency)")
                .font(.subheadline.bold())
                .foregroundColor(.green)
        }
        .padding(.vertical, 6)
    }
    
    private var typeLabel: String {
        switch sourceType {
        case "salary": return "Salary"
        case "hourly": return "Hourly"
        case "variable": return "Variable"
        default: return sourceType
        }
    }
    
    private var typeColor: Color {
        switch sourceType {
        case "salary": return .blue
        case "hourly": return .orange
        case "variable": return .purple
        default: return .gray
        }
    }
}

// MARK: - Expense Row

struct ExpenseRow: View {
    let expense: Expense
    let categoryName: String
    let currency: String
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(expense.description.isEmpty ? categoryName : expense.description)
                    .font(.subheadline.bold())
                
                HStack(spacing: 6) {
                    Text(categoryName)
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.red.opacity(0.1))
                        .foregroundColor(.red)
                        .cornerRadius(4)
                    
                    Text(expense.date)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            Text("-\(expense.amount) \(currency)")
                .font(.subheadline.bold())
                .foregroundColor(.red)
        }
        .padding(.vertical, 6)
    }
}

// MARK: - Supporting Views

struct QuickActionItem: View {
    let icon: String
    let label: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)
                Text(label)
                    .font(.caption)
                    .foregroundColor(.primary)
            }
            .frame(width: 100, height: 80)
            .background(Color(.secondarySystemBackground))
            .cornerRadius(12)
        }
    }
}

struct DashboardStatCard: View {
    let title: String
    let amount: Int
    let currency: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text("\(amount) \(currency)")
                .font(.headline)
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(12)
    }
}

#Preview {
    DashboardView()
}
