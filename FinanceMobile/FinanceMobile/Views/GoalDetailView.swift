import SwiftUI

struct GoalDetailView: View {
    let goal: FinancialGoal
    @ObservedObject var viewModel: GoalsViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var amountText = ""
    @State private var isProcessing = false
    @State private var errorMessage: String?
    
    private var progress: Double {
        Double(goal.currentAmount) / Double(goal.targetAmount)
    }
    
    private var usableBalance: Int {
        viewModel.balance?.balance ?? 0
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 25) {
                    // Header Card
                    VStack(spacing: 15) {
                        Text(goal.name)
                            .font(.title2.bold())
                        
                        ZStack {
                            Circle()
                                .stroke(Color.gray.opacity(0.1), lineWidth: 15)
                                .frame(width: 150, height: 150)
                            
                            Circle()
                                .trim(from: 0, to: CGFloat(progress))
                                .stroke(goal.isCompleted ? Color.green : Color.yellow, style: StrokeStyle(lineWidth: 15, lineCap: .round))
                                .frame(width: 150, height: 150)
                                .rotationEffect(.degrees(-90))
                            
                            VStack {
                                Text("\(Int(progress * 100))%")
                                    .font(.system(size: 30, weight: .bold, design: .rounded))
                                Text(goal.isCompleted ? "Completed" : "Progress")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        HStack {
                            VStack(alignment: .leading) {
                                Text("Saved")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text("\(goal.currentAmount) \(viewModel.balance?.currency ?? "")")
                                    .font(.headline)
                                Text("Created: \(goal.createdAt.prefix(10))")
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing) {
                                Text("Target")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text("\(goal.targetAmount) \(viewModel.balance?.currency ?? "")")
                                    .font(.headline)
                                if let completedAt = goal.completedAt {
                                    Text("Achieved: \(completedAt.prefix(10))")
                                        .font(.system(size: 10))
                                        .foregroundColor(.green)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.05), radius: 10)
                    
                    if !goal.isCompleted {
                        // Action Section
                        VStack(alignment: .leading, spacing: 15) {
                            Text("Quick Actions")
                                .font(.headline)
                            
                            HStack {
                                TextField("Enter amount", text: $amountText)
                                    .keyboardType(.numberPad)
                                    .padding()
                                    .background(Color(.secondarySystemBackground))
                                    .cornerRadius(10)
                                
                                Text(viewModel.balance?.currency ?? "")
                                    .fontWeight(.bold)
                            }
                            
                            HStack(spacing: 15) {
                                Button(action: commitFunds) {
                                    VStack {
                                        Image(systemName: "plus.circle.fill")
                                            .font(.title2)
                                        Text("Commit")
                                            .font(.caption.bold())
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color.yellow)
                                    .foregroundColor(.black)
                                    .cornerRadius(12)
                                }
                                .disabled((Int(amountText) ?? 0) <= 0 || isProcessing)
                                
                                Button(action: deductFunds) {
                                    VStack {
                                        Image(systemName: "minus.circle.fill")
                                            .font(.title2)
                                        Text("Deduct")
                                            .font(.caption.bold())
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color(.systemGray5))
                                    .foregroundColor(.primary)
                                    .cornerRadius(12)
                                }
                                .disabled((Int(amountText) ?? 0) <= 0 || isProcessing)
                            }
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .cornerRadius(20)
                        
                        // Available Balance Indicator
                        HStack {
                            Image(systemName: "info.circle")
                            Text("Available Balance: \(usableBalance) \(viewModel.balance?.currency ?? "")")
                            Spacer()
                        }
                        .font(.caption)
                        .foregroundColor(usableBalance < 0 ? .red : .secondary)
                        .padding(.horizontal)
                    }
                    
                    if let error = errorMessage {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                            .padding(.horizontal)
                    }
                    
                    Spacer(minLength: 20)
                    
                    if !goal.isCompleted {
                        if goal.currentAmount >= goal.targetAmount {
                            Button(action: completeGoal) {
                                Text("Complete Goal")
                                    .fontWeight(.bold)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.green)
                                    .foregroundColor(.white)
                                    .cornerRadius(15)
                            }
                            .padding(.horizontal)
                        }
                        
                        Button(action: deleteGoal) {
                            Text("Delete Goal")
                                .foregroundColor(.red)
                                .font(.subheadline)
                        }
                        .padding(.bottom)
                    }
                }
                .padding()
            }
            .navigationTitle("Goal Management")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
            .background(Color(.systemGroupedBackground))
        }
    }
    
    private func commitFunds() {
        guard let amount = Int(amountText) else { return }
        isProcessing = true
        errorMessage = nil
        
        Task {
            do {
                try await viewModel.commitMoney(goalId: goal.id, amount: amount)
                amountText = ""
                isProcessing = false
                if goal.isCompleted { dismiss() }
            } catch {
                errorMessage = error.localizedDescription
                isProcessing = false
            }
        }
    }
    
    private func deductFunds() {
        guard let amount = Int(amountText) else { return }
        isProcessing = true
        errorMessage = nil
        
        Task {
            do {
                try await viewModel.deductMoney(goalId: goal.id, amount: amount)
                amountText = ""
                isProcessing = false
            } catch {
                errorMessage = error.localizedDescription
                isProcessing = false
            }
        }
    }
    
    private func completeGoal() {
        isProcessing = true
        errorMessage = nil
        
        Task {
            do {
                try await viewModel.completeGoal(goalId: goal.id)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                isProcessing = false
            }
        }
    }
    
    private func deleteGoal() {
        isProcessing = true
        errorMessage = nil
        
        Task {
            do {
                try await viewModel.deleteGoal(goalId: goal.id)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                isProcessing = false
            }
        }
    }
}
