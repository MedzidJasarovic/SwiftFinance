import SwiftUI

struct AddIncomeSheet: View {
    @ObservedObject var viewModel: DashboardViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedSourceId: Int?
    @State private var selectedMonthRecordId: Int?
    @State private var amountText = ""
    @State private var hourlyRateText = ""
    @State private var hoursWorkedText = ""
    @State private var notes = ""
    @State private var showAddSource = false
    @State private var isAdding = false
    @State private var errorMessage: String?
    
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
    
    private var isFormValid: Bool {
        guard selectedSourceId != nil else { return false }
        guard selectedMonthRecordId != nil else { return false }
        guard let amount = calculatedAmount, amount > 0 else { return false }
        return true
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    if viewModel.incomeSources.isEmpty {
                        Text("No income sources yet. Create one first!")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    } else {
                        Picker("Income Source", selection: $selectedSourceId) {
                            Text("Select a source").tag(nil as Int?)
                            ForEach(viewModel.incomeSources) { source in
                                Text("\(source.name) (\(sourceTypeLabel(source.type)))").tag(source.id as Int?)
                            }
                        }
                    }
                } header: {
                    HStack {
                        Text("Source")
                        Spacer()
                        Button(action: { showAddSource = true }) {
                            Text("New Source")
                                .font(.caption)
                                .foregroundColor(.blue)
                        }
                    }
                }
                
                if selectedSourceId != nil {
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
                                .onChange(of: amountText) {
                                    let filtered = amountText.filter { $0.isNumber }
                                    if filtered != amountText {
                                        amountText = filtered
                                    }
                                }
                        }
                    } header: {
                        Text(isHourly ? "Hourly Details" : "Amount")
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
                    Button(action: addIncome) {
                        HStack {
                            Spacer()
                            if isAdding {
                                ProgressView()
                                    .padding(.trailing, 8)
                            }
                            Text("Add Income")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(!isFormValid || isAdding)
                    .listRowBackground(isFormValid ? Color.yellow : Color.yellow.opacity(0.4))
                    .foregroundColor(.black)
                }
            }
            .navigationTitle("Add Income")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                selectedMonthRecordId = viewModel.selectedMonthRecordId
            }
            .sheet(isPresented: $showAddSource) {
                AddIncomeSourceSheet(viewModel: viewModel)
            }
        }
    }
    
    private func sourceTypeLabel(_ type: String) -> String {
        switch type {
        case "salary": return "Salary"
        case "hourly": return "Hourly"
        case "variable": return "Variable"
        default: return type
        }
    }
    
    private func addIncome() {
        guard let sourceId = selectedSourceId,
              let monthRecordId = selectedMonthRecordId else { return }
        
        isAdding = true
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
                try await viewModel.addMonthlyIncome(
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
                isAdding = false
            }
        }
    }
}
