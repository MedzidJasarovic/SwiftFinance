import SwiftUI

struct CreateMonthRecordSheet: View {
    @ObservedObject var viewModel: DashboardViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedYear: Int = Calendar.current.component(.year, from: Date())
    @State private var selectedMonth: Int = Calendar.current.component(.month, from: Date())
    @State private var isCreating = false
    @State private var errorMessage: String?
    
    private let monthNames = Calendar.current.monthSymbols
    private var availableYears: [Int] {
        let current = Calendar.current.component(.year, from: Date())
        return Array((current - 1)...(current + 1))
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    Picker("Month", selection: $selectedMonth) {
                        ForEach(1...12, id: \.self) { month in
                            Text(monthNames[month - 1]).tag(month)
                        }
                    }
                    
                    Picker("Year", selection: $selectedYear) {
                        ForEach(availableYears, id: \.self) { year in
                            Text(String(year)).tag(year)
                        }
                    }
                } header: {
                    Text("Select Period")
                }
                
                if let error = errorMessage {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
                
                Section {
                    Button(action: createRecord) {
                        HStack {
                            Spacer()
                            if isCreating {
                                ProgressView()
                                    .padding(.trailing, 8)
                            }
                            Text("Create Record")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(isCreating)
                    .listRowBackground(Color.yellow)
                    .foregroundColor(.black)
                }
            }
            .navigationTitle("New Month Record")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
    
    private func createRecord() {
        isCreating = true
        errorMessage = nil
        
        Task {
            do {
                try await viewModel.createMonthRecord(year: selectedYear, month: selectedMonth)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                isCreating = false
            }
        }
    }
}
