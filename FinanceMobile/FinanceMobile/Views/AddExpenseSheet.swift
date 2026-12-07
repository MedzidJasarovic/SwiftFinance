import SwiftUI

struct AddExpenseSheet: View {
    @ObservedObject var viewModel: DashboardViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var amountText = ""
    @State private var description = ""
    @State private var date = Date()
    @State private var selectedCategoryId: Int?
    @State private var selectedMonthRecordId: Int?
    @State private var showAddCategory = false
    @State private var isAdding = false
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("Amount", text: $amountText)
                        .keyboardType(.numberPad)
                        .onChange(of: amountText) {
                            // Only allow digits
                            let filtered = amountText.filter { $0.isNumber }
                            if filtered != amountText {
                                amountText = filtered
                            }
                        }
                    
                    TextField("Description (optional)", text: $description)
                        .autocapitalization(.sentences)
                    
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                } header: {
                    Text("Expense Details")
                }
                
                Section {
                    if viewModel.expenseCategories.isEmpty {
                        Text("No categories yet. Create one first!")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    } else {
                        Picker("Category", selection: $selectedCategoryId) {
                            Text("Select a category").tag(nil as Int?)
                            ForEach(viewModel.expenseCategories.filter { $0.name != "Goal" }) { category in
                                Text(category.name).tag(category.id as Int?)
                            }
                        }
                    }
                } header: {
                    HStack {
                        Text("Category")
                        Spacer()
                        Button(action: { showAddCategory = true }) {
                            Text("New Category")
                                .font(.caption)
                                .foregroundColor(.blue)
                        }
                    }
                }
                
                Section {
                    if viewModel.monthRecords.isEmpty {
                        Text("No month records yet. Create one first!")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    } else {
                        Picker("Month Record", selection: $selectedMonthRecordId) {
                            Text("Select a month").tag(nil as Int?)
                            ForEach(viewModel.monthRecords) { record in
                                Text("\(record.month)/\(record.year)").tag(record.id as Int?)
                            }
                        }
                    }
                } header: {
                    Text("Month Record")
                }
                
                if let error = errorMessage {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
                
                Section {
                    Button(action: addExpense) {
                        HStack {
                            Spacer()
                            if isAdding {
                                ProgressView()
                                    .padding(.trailing, 8)
                            }
                            Text("Add Expense")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(!isFormValid || isAdding)
                    .listRowBackground(isFormValid ? Color.yellow : Color.yellow.opacity(0.4))
                    .foregroundColor(.black)
                }
            }
            .navigationTitle("Add Expense")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                // Pre-select the currently selected month record from dashboard
                selectedMonthRecordId = viewModel.selectedMonthRecordId
            }
            .sheet(isPresented: $showAddCategory) {
                AddExpenseCategorySheet(viewModel: viewModel)
            }
        }
    }
    
    private var isFormValid: Bool {
        guard let amount = Int(amountText), amount > 0 else { return false }
        guard selectedCategoryId != nil else { return false }
        guard selectedMonthRecordId != nil else { return false }
        return true
    }
    
    private func addExpense() {
        guard let amount = Int(amountText),
              let categoryId = selectedCategoryId,
              let monthRecordId = selectedMonthRecordId else { return }
        
        isAdding = true
        errorMessage = nil
        
        Task {
            do {
                try await viewModel.addExpense(
                    amount: amount,
                    description: description,
                    date: date,
                    categoryId: categoryId,
                    monthRecordId: monthRecordId
                )
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                isAdding = false
            }
        }
    }
}
