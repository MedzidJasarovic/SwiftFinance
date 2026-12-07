import SwiftUI

struct EditExpenseSheet: View {
    @ObservedObject var viewModel: DashboardViewModel
    let expense: Expense
    @Environment(\.dismiss) private var dismiss
    
    @State private var amountText: String
    @State private var description: String
    @State private var date: Date
    @State private var selectedCategoryId: Int?
    @State private var selectedMonthRecordId: Int?
    
    @State private var isSaving = false
    @State private var isDeleting = false
    @State private var showDeleteConfirmation = false
    @State private var errorMessage: String?
    
    init(viewModel: DashboardViewModel, expense: Expense) {
        self.viewModel = viewModel
        self.expense = expense
        
        // Initialize state with existing values
        _amountText = State(initialValue: String(expense.amount))
        _description = State(initialValue: expense.description)
        
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let expenseDate = formatter.date(from: expense.date) ?? Date()
        _date = State(initialValue: expenseDate)
        
        _selectedCategoryId = State(initialValue: expense.category)
        _selectedMonthRecordId = State(initialValue: expense.monthRecord)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("Amount", text: $amountText)
                        .keyboardType(.numberPad)
                    
                    TextField("Description (optional)", text: $description)
                        .autocapitalization(.sentences)
                    
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                } header: {
                    Text("Expense Details")
                }
                
                Section {
                    Picker("Category", selection: $selectedCategoryId) {
                        ForEach(viewModel.expenseCategories.filter { $0.name != "Goal" }) { category in
                            Text(category.name).tag(category.id as Int?)
                        }
                    }
                } header: {
                    Text("Category")
                }
                
                Section {
                    Picker("Month Record", selection: $selectedMonthRecordId) {
                        ForEach(viewModel.monthRecords) { record in
                            Text("\(record.month)/\(record.year)").tag(record.id as Int?)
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
                    Button(action: saveExpense) {
                        HStack {
                            Spacer()
                            if isSaving {
                                ProgressView().padding(.trailing, 8)
                            }
                            Text("Save Changes")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(!isFormValid || isSaving || isDeleting)
                    .listRowBackground(isFormValid ? Color.yellow : Color.yellow.opacity(0.4))
                    .foregroundColor(.black)
                    
                    Button(action: { showDeleteConfirmation = true }) {
                        HStack {
                            Spacer()
                            if isDeleting {
                                ProgressView().padding(.trailing, 8)
                            }
                            Text("Delete Expense")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(isSaving || isDeleting)
                    .foregroundColor(.red)
                }
            }
            .navigationTitle("Edit Expense")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
            .alert("Delete Expense?", isPresented: $showDeleteConfirmation) {
                Button("Delete", role: .destructive) { deleteExpense() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Are you sure you want to delete this expense? This action cannot be undone.")
            }
        }
    }
    
    private var isFormValid: Bool {
        guard let amount = Int(amountText), amount > 0 else { return false }
        guard selectedCategoryId != nil else { return false }
        guard selectedMonthRecordId != nil else { return false }
        return true
    }
    
    private func saveExpense() {
        guard let amount = Int(amountText),
              let categoryId = selectedCategoryId,
              let monthRecordId = selectedMonthRecordId else { return }
        
        isSaving = true
        errorMessage = nil
        
        Task {
            do {
                try await viewModel.updateExpense(
                    id: expense.id,
                    amount: amount,
                    description: description,
                    date: date,
                    categoryId: categoryId,
                    monthRecordId: monthRecordId
                )
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                isSaving = false
            }
        }
    }
    
    private func deleteExpense() {
        isDeleting = true
        errorMessage = nil
        
        Task {
            do {
                try await viewModel.deleteExpense(id: expense.id)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                isDeleting = false
            }
        }
    }
}
