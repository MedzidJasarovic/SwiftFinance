import SwiftUI

struct AddExpenseCategorySheet: View {
    @ObservedObject var viewModel: DashboardViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var name = ""
    @State private var isAdding = false
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("Category Name", text: $name)
                        .autocapitalization(.words)
                } header: {
                    Text("Expense Category")
                }
                
                if let error = errorMessage {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
                
                Section {
                    Button(action: addCategory) {
                        HStack {
                            Spacer()
                            if isAdding {
                                ProgressView()
                                    .padding(.trailing, 8)
                            }
                            Text("Add Category")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || isAdding)
                    .listRowBackground(Color.yellow)
                    .foregroundColor(.black)
                }
            }
            .navigationTitle("Add Category")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
    
    private func addCategory() {
        isAdding = true
        errorMessage = nil
        
        Task {
            do {
                try await viewModel.addExpenseCategory(name: name.trimmingCharacters(in: .whitespaces))
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                isAdding = false
            }
        }
    }
}
