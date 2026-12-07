import SwiftUI

struct AddIncomeSourceSheet: View {
    @ObservedObject var viewModel: DashboardViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var name = ""
    @State private var selectedType = "variable"
    @State private var isAdding = false
    @State private var errorMessage: String?
    
    private let incomeTypes = [
        ("salary", "Salary (Fixed)"),
        ("hourly", "Hourly"),
        ("variable", "Variable / Side Hustle")
    ]
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("Source Name", text: $name)
                        .autocapitalization(.words)
                    
                    Picker("Type", selection: $selectedType) {
                        ForEach(incomeTypes, id: \.0) { type in
                            Text(type.1).tag(type.0)
                        }
                    }
                } header: {
                    Text("Income Source Details")
                }
                
                if let error = errorMessage {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
                
                Section {
                    Button(action: addSource) {
                        HStack {
                            Spacer()
                            if isAdding {
                                ProgressView()
                                    .padding(.trailing, 8)
                            }
                            Text("Add Income Source")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || isAdding)
                    .listRowBackground(Color.yellow)
                    .foregroundColor(.black)
                }
            }
            .navigationTitle("Add Income Source")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
    
    private func addSource() {
        isAdding = true
        errorMessage = nil
        
        Task {
            do {
                try await viewModel.addIncomeSource(name: name.trimmingCharacters(in: .whitespaces), type: selectedType)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                isAdding = false
            }
        }
    }
}
