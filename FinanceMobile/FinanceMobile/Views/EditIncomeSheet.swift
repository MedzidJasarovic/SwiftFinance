import SwiftUI

struct EditIncomeSheet: View {
    @ObservedObject var viewModel: DashboardViewModel
    let income: MonthlyIncome
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedSourceId: Int?
    @State private var selectedMonthRecordId: Int?
    @State private var amountText = ""
    @State private var hourlyRateText = ""
    @State private var hoursWorkedText = ""
    @State private var notes = ""
    
    @State private var isSaving = false
    @State private var isDeleting = false
    @State private var showDeleteConfirmation = false
    @State private var errorMessage: String?
    
    init(viewModel: DashboardViewModel, income: MonthlyIncome) {
        self.viewModel = viewModel
        self.income = income
        
        // Initialize state with existing values
        _selectedSourceId = State(initialValue: income.source)
        _selectedMonthRecordId = State(initialValue: income.monthRecord)
        _amountText = State(initialValue: String(income.amount))
        _notes = State(initialValue: income.notes)
        
        if let rate = income.hourlyRate {
            _hourlyRateText = State(initialValue: String(format: "%.2f", rate))
        }
        if let hours = income.hoursWorked {
            _hoursWorkedText = State(initialValue: String(format: "%.2f", hours))
        }
    }
    
    private var selectedSourceType: String {
        guard let sourceId = selectedSourceId else { return "variable" }
        return viewModel.incomeSourceType(for: sourceId)
    }
    
    private var isHourly: Bool {
        selectedSourceType == "hourly"
    }
    
    private var calculatedAmount: Int? {
        if isHourly {
            guard let rate = Double(hourlyRateText), let hours = Double(hoursWorkedText) else { return nil }
            return Int(rate * hours)
        } else {
            return Int(amountText)
        }
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    Picker("Income Source", selection: $selectedSourceId) {
                        ForEach(viewModel.incomeSources) { source in
                            Text("\(source.name) (\(sourceTypeLabel(source.type)))").tag(source.id as Int?)
                        }
                    }
                } header: {
                    Text("Source")
                }
                
                Section {
                    if isHourly {
                        TextField("Hourly Rate", text: $hourlyRateText)
                            .keyboardType(.decimalPad)
                        
                        TextField("Hours Worked", text: $hoursWorkedText)
                            .keyboardType(.decimalPad)
                        
                        if let amount = calculatedAmount {
                            HStack {
                                Text("Calculated Amount")
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text("\(amount)")
                                    .fontWeight(.semibold)
                                    .foregroundColor(.green)
                            }
                        }
                    } else {
                        TextField("Amount", text: $amountText)
                            .keyboardType(.numberPad)
                    }
                } header: {
                    Text(isHourly ? "Hourly Details" : "Amount")
                }
                
                Section {
                    Picker("Month Record", selection: $selectedMonthRecordId) {
                        ForEach(viewModel.monthRecords) { record in
                            Text("\(record.month)/\(record.year)").tag(record.id as Int?)
                        }
                    }
                } header: {
                    Text("Period")
                }
                
                Section {
                    TextField("Notes (optional)", text: $notes)
                } header: {
                    Text("Notes")
                }
                
                if let error = errorMessage {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
                
                Section {
                    Button(action: saveIncome) {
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
                            Text("Delete Income")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(isSaving || isDeleting)
                    .foregroundColor(.red)
                }
            }
            .navigationTitle("Edit Income")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
            .alert("Delete Income?", isPresented: $showDeleteConfirmation) {
                Button("Delete", role: .destructive) { deleteIncome() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Are you sure you want to delete this income? This action cannot be undone.")
            }
        }
    }
    
    private var isFormValid: Bool {
        guard selectedSourceId != nil else { return false }
        guard selectedMonthRecordId != nil else { return false }
        guard let amount = calculatedAmount, amount > 0 else { return false }
        return true
    }
    
    private func sourceTypeLabel(_ type: String) -> String {
        switch type {
        case "salary": return "Salary"
        case "hourly": return "Hourly"
        case "variable": return "Variable"
        default: return type
        }
    }
    
    private func saveIncome() {
        guard let sourceId = selectedSourceId,
              let monthRecordId = selectedMonthRecordId else { return }
        
        isSaving = true
        errorMessage = nil
        
        let amount: Int?
        let hourlyRate: Double?
        let hoursWorked: Double?
        
        if isHourly {
            hourlyRate = Double(hourlyRateText)
            hoursWorked = Double(hoursWorkedText)
            amount = calculatedAmount
        } else {
            amount = Int(amountText)
            hourlyRate = nil
            hoursWorked = nil
        }
        
        Task {
            do {
                try await viewModel.updateMonthlyIncome(
                    id: income.id,
                    sourceId: sourceId,
                    monthRecordId: monthRecordId,
                    amount: amount,
                    hourlyRate: hourlyRate,
                    hoursWorked: hoursWorked,
                    notes: notes
                )
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                isSaving = false
            }
        }
    }
    
    private func deleteIncome() {
        isDeleting = true
        errorMessage = nil
        
        Task {
            do {
                try await viewModel.deleteMonthlyIncome(id: income.id)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                isDeleting = false
            }
        }
    }
}
