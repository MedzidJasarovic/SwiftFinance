import SwiftUI
import Charts

struct StatisticsView: View {
    @StateObject private var viewModel = StatisticsViewModel()
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 25) {
                    
                    if viewModel.isLoading && viewModel.statistics == nil {
                        ProgressView("Analyzing your finances...")
                            .padding(.top, 50)
                    } else if let error = viewModel.errorMessage {
                        VStack(spacing: 15) {
                            Text("Oops!")
                                .font(.headline)
                            Text(error)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                            Button("Try Again") {
                                Task { await viewModel.fetchStatistics() }
                            }
                            .padding()
                            .background(Color.yellow)
                            .foregroundColor(.black)
                            .cornerRadius(10)
                        }
                        .padding()
                    } else if let stats = viewModel.statistics {
                        if stats.totalIncome == 0 && stats.totalExpense == 0 {
                            VStack(spacing: 20) {
                                Image(systemName: "chart.pie.fill")
                                    .font(.system(size: 50))
                                    .foregroundColor(.gray.opacity(0.5))
                                
                                Text("No Data Statistics Available")
                                    .font(.headline)
                                
                                Text("Create some month records first, before we can check the stats.")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 40)
                                
                                Button("Go to Home") {
                                    // Normally we would navigate, but for now just a call to action
                                }
                                .padding()
                                .background(Color.yellow.opacity(0.2))
                                .foregroundColor(.yellow)
                                .cornerRadius(10)
                            }
                            .padding(.top, 100)
                        } else {
                            // Summary Section
                            // Range and Type Filters
                        VStack(spacing: 12) {
                            Picker("Range", selection: $viewModel.selectedRange) {
                                ForEach(StatisticsViewModel.StatRange.allCases, id: \.self) { range in
                                    Text(range.rawValue).tag(range)
                                }
                            }
                            .pickerStyle(.segmented)
                            .onChange(of: viewModel.selectedRange) { _ in
                                Task { await viewModel.fetchStatistics() }
                            }
                            
                            Picker("Filter", selection: $viewModel.filterType) {
                                ForEach(StatisticsViewModel.StatFilterType.allCases, id: \.self) { type in
                                    Text(type.rawValue).tag(type)
                                }
                            }
                            .pickerStyle(.segmented)
                        }
                        .padding(.horizontal)
                        
                            HStack(spacing: 15) {
                                summaryCard(title: "Period Total Income", amount: stats.totalIncome, color: .green)
                                summaryCard(title: "Period Total Expense", amount: stats.totalExpense, color: .red)
                            }
                            .padding(.horizontal)
                            
                            // Monthly Bar Chart Section
                            VStack(alignment: .leading, spacing: 15) {
                                Text("Monthly Breakdown")
                                    .font(.headline)
                                
                                Chart {
                                    ForEach(stats.monthlyBreakdown) { monthData in
                                        let monthLabel = viewModel.monthName(for: monthData.month, year: "\(monthData.year)")
                                        
                                        if viewModel.filterType == .income || viewModel.filterType == .both {
                                            BarMark(
                                                x: .value("Month", monthLabel),
                                                y: .value("Amount", monthData.income)
                                            )
                                            .foregroundStyle(Color.green.gradient)
                                            .position(by: .value("Type", "Income"))
                                            .opacity(viewModel.selectedBreakdown?.id == monthData.id && viewModel.selectedType == .income ? 1.0 : (viewModel.selectedBreakdown == nil ? (monthData.isPredicted ? 0.5 : 1.0) : 0.3))
                                        }
                                        
                                        if viewModel.filterType == .expense || viewModel.filterType == .both {
                                            BarMark(
                                                x: .value("Month", monthLabel),
                                                y: .value("Amount", monthData.expense)
                                            )
                                            .foregroundStyle(Color.red.gradient)
                                            .position(by: .value("Type", "Expense"))
                                            .opacity(viewModel.selectedBreakdown?.id == monthData.id && viewModel.selectedType == .expense ? 1.0 : (viewModel.selectedBreakdown == nil ? (monthData.isPredicted ? 0.5 : 1.0) : 0.3))
                                        }
                                    }
                                }
                                .frame(height: 250)
                                .chartForegroundStyleScale([
                                    "Income": Color.green,
                                    "Expense": Color.red
                                ])
                                .chartOverlay { proxy in
                                    GeometryReader { geometry in
                                        Rectangle().fill(.clear).contentShape(Rectangle())
                                            .onTapGesture { location in
                                                let x = location.x - geometry[proxy.plotAreaFrame].origin.x
                                                let y = location.y - geometry[proxy.plotAreaFrame].origin.y
                                                
                                                if let monthLabel: String = proxy.value(atX: x) {
                                                    if let breakdown = stats.monthlyBreakdown.first(where: { viewModel.monthName(for: $0.month, year: "\($0.year)") == monthLabel }) {
                                                        var type: TransactionType = .income
                                                        if viewModel.filterType == .both {
                                                            if let xPos = proxy.position(forX: monthLabel) {
                                                                type = x < xPos ? .income : .expense
                                                            }
                                                        } else if viewModel.filterType == .expense {
                                                            type = .expense
                                                        }
                                                        
                                                        withAnimation(.spring()) {
                                                            if viewModel.selectedBreakdown?.id == breakdown.id && viewModel.selectedType == type {
                                                                viewModel.deselect()
                                                            } else {
                                                                viewModel.select(breakdown: breakdown, type: type)
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                    }
                                }
                                
                                HStack {
                                    Circle().fill(Color.gray.opacity(0.3)).frame(width: 10, height: 10)
                                    Text("Semi-transparent columns represent predicted data")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding()
                            .background(Color(.secondarySystemBackground))
                            .cornerRadius(20)
                            .padding(.horizontal)
                            
                            // Distribution Charts Section
                            VStack(spacing: 25) {
                                distributionSection(
                                    title: "Income Distribution",
                                    data: stats.bySource.map { DistributionData(name: $0.key, amount: $0.value) }.sortedByAmount(),
                                    baseColor: .green
                                )
                                
                                distributionSection(
                                    title: "Expense Distribution",
                                    data: stats.byCategory.map { DistributionData(name: $0.key, amount: $0.value) }.sortedByAmount(),
                                    baseColor: .red
                                )
                            }
                            .padding(.horizontal)
                        }
                    }
                    
                    Spacer(minLength: 120)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                viewModel.deselect()
            }
            .navigationTitle("Finance Stats")
            .overlay {
                if let breakdown = viewModel.selectedBreakdown, let type = viewModel.selectedType {
                    detailPopup(for: breakdown, type: type)
                }
            }
            .onAppear {
                Task { await viewModel.fetchStatistics() }
            }
            .refreshable {
                await viewModel.fetchStatistics()
            }
        }
    }
    
    @ViewBuilder
    private func detailPopup(for breakdown: MonthlyBreakdown, type: TransactionType) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text("\(viewModel.monthName(for: breakdown.month)) \(type == .income ? "Incomes" : "Expenses")")
                    .font(.caption.bold())
                Spacer()
                Button(action: { viewModel.deselect() }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.gray)
                }
            }
            .padding(.bottom, 8)
            
            Divider()
                .padding(.bottom, 8)
            
            ScrollView {
                VStack(spacing: 8) {
                    if type == .income {
                        ForEach(breakdown.incomes) { income in
                            HStack {
                                Text(income.source)
                                    .font(.caption)
                                Spacer()
                                Text("\(income.amount)")
                                    .font(.caption.bold())
                                    .foregroundColor(.green)
                            }
                        }
                        if breakdown.incomes.isEmpty {
                            Text("No incomes recorded")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    } else {
                        ForEach(breakdown.expenses) { expense in
                            HStack {
                                Text(expense.description)
                                    .font(.caption)
                                Spacer()
                                Text("\(expense.amount)")
                                    .font(.caption.bold())
                                    .foregroundColor(.red)
                            }
                        }
                        if breakdown.expenses.isEmpty {
                            Text("No expenses recorded")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
        }
        .padding()
        .frame(width: 200, height: 180)
        .background(Color(.systemBackground))
        .cornerRadius(15)
        .shadow(color: Color.black.opacity(0.2), radius: 10, x: 0, y: 5)
        .overlay(
            RoundedRectangle(cornerRadius: 15)
                .stroke(type == .income ? Color.green.opacity(0.3) : Color.red.opacity(0.3), lineWidth: 1)
        )
        .transition(.scale.combined(with: .opacity))
        .zIndex(10)
    }
    
    
    private func summaryCard(title: String, amount: Int, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text("\(amount)")
                .font(.headline)
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(15)
    }
    
    @ViewBuilder
    private func distributionSection(title: String, data: [DistributionData], baseColor: Color) -> some View {
        VStack(alignment: .leading, spacing: 15) {
            Text(title)
                .font(.headline)
            
            if data.isEmpty {
                Text("No data for this period")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            } else {
                HStack(spacing: 20) {
                    Chart {
                        ForEach(Array(data.enumerated()), id: \.offset) { index, item in
                            SectorMark(
                                angle: .value("Amount", item.amount),
                                innerRadius: .ratio(0.6),
                                angularInset: 1.5
                            )
                            .cornerRadius(5)
                            .foregroundStyle(chartColor(for: index))
                        }
                    }
                    .frame(width: 150, height: 150)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(Array(data.enumerated()), id: \.offset) { index, item in
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(chartColor(for: index))
                                    .frame(width: 8, height: 8)
                                
                                Text(item.name)
                                    .font(.caption)
                                    .lineLimit(1)
                                
                                Spacer()
                                
                                Text("\(item.amount)")
                                    .font(.caption.bold())
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(20)
    }
    
    private func chartColor(for index: Int) -> Color {
        let colors: [Color] = [
            .blue, .purple, .orange, .cyan, .indigo, .mint, .pink, .teal, .yellow, .gray
        ]
        return colors[index % colors.count]
    }
}

struct DistributionData: Identifiable {
    let id = UUID()
    let name: String
    let amount: Int
}

extension Array where Element == DistributionData {
    func sortedByAmount() -> [DistributionData] {
        self.sorted { $0.amount > $1.amount }
    }
}
