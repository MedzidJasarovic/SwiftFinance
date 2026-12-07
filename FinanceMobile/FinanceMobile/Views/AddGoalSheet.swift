import SwiftUI

struct AddGoalSheet: View {
    @ObservedObject var viewModel: GoalsViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var name = ""
    @State private var targetAmountText = ""
    @State private var deadline = Date()
    @State private var hasDeadline = false
    @State private var isSaving = false
    @State private var errorMessage: String?
    
    var isFormValid: Bool {
        !name.isEmpty && (Int(targetAmountText) ?? 0) > 0
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("Goal Name (e.g. New Car)", text: $name)
                    TextField("Target Amount", text: $targetAmountText)
                        .keyboardType(.numberPad)
                } header: {
                    Text("Goal Details")
                }
                
                Section {
                    Toggle("Set Deadline", isOn: $hasDeadline)
                    if hasDeadline {
                        DatePicker("Target Date", selection: $deadline, displayedComponents: .date)
                    }
                } header: {
                    Text("Timeframe (Optional)")
                }
                
                if let error = errorMessage {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
                
                Section {
                    Button(action: saveGoal) {
                        HStack {
                            Spacer()
                            if isSaving {
                                ProgressView()
                                    .padding(.trailing, 8)
                            }
                            Text("Create Goal")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(!isFormValid || isSaving)
                    .listRowBackground(isFormValid ? Color.yellow : Color.yellow.opacity(0.4))
                    .foregroundColor(.black)
                }
            }
            .navigationTitle("New Goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
    
    private func saveGoal() {
        guard let amount = Int(targetAmountText) else { return }
        isSaving = true
        errorMessage = nil
        
        Task {
            do {
                try await viewModel.addGoal(
                    name: name,
                    targetAmount: amount,
                    deadline: hasDeadline ? deadline : nil
                )
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                isSaving = false
            }
        }
    }
}
