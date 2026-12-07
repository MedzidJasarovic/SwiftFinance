import SwiftUI

struct GoalsView: View {
    @StateObject private var viewModel = GoalsViewModel()
    @State private var showAddGoal = false
    @State private var selectedTab: GoalTab = .pending
    
    enum GoalTab: String, CaseIterable {
        case pending = "Pending"
        case completed = "Completed"
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .edgesIgnoringSafeArea(.all)
                
                VStack(spacing: 0) {
                    // Header
                    HStack {
                        Text("Financial Goals")
                            .font(.largeTitle.bold())
                        Spacer()
                        Button(action: { showAddGoal = true }) {
                            Image(systemName: "plus.circle.fill")
                                .font(.title)
                                .foregroundColor(.yellow)
                        }
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    
                    // Tab Picker
                    Picker("Goals Tab", selection: $selectedTab) {
                        ForEach(GoalTab.allCases, id: \.self) { tab in
                            Text(tab.rawValue).tag(tab)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding()
                    
                    if viewModel.isLoading && viewModel.goals.isEmpty {
                        Spacer()
                        ProgressView("Loading goals...")
                        Spacer()
                    } else if let error = viewModel.errorMessage {
                        Spacer()
                        VStack(spacing: 10) {
                            Text("Oops!")
                                .font(.headline)
                            Text(error)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                            Button("Try Again") {
                                Task { await viewModel.fetchGoals() }
                            }
                            .padding()
                            .background(Color.yellow)
                            .foregroundColor(.black)
                            .cornerRadius(10)
                        }
                        .padding()
                        Spacer()
                    } else {
                        let goals = (selectedTab == .pending ? viewModel.pendingGoals : viewModel.completedGoals)
                        
                        if goals.isEmpty {
                            Spacer()
                            VStack(spacing: 15) {
                                Image(systemName: selectedTab == .pending ? "target" : "checkmark.seal.fill")
                                    .font(.system(size: 60))
                                    .foregroundColor(.gray.opacity(0.3))
                                Text(selectedTab == .pending ? "No pending goals" : "No completed goals yet")
                                    .font(.headline)
                                    .foregroundColor(.secondary)
                                if selectedTab == .pending {
                                    Button("Create Your First Goal") {
                                        showAddGoal = true
                                    }
                                    .padding()
                                    .background(Color.yellow)
                                    .foregroundColor(.black)
                                    .cornerRadius(10)
                                }
                            }
                            Spacer()
                        } else {
                            ScrollView {
                                LazyVStack(spacing: 16) {
                                    ForEach(goals) { goal in
                                        GoalCard(goal: goal, viewModel: viewModel)
                                    }
                                }
                                .padding()
                                .padding(.bottom, 100)
                            }
                            .refreshable {
                                await viewModel.fetchGoals()
                            }
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showAddGoal) {
                AddGoalSheet(viewModel: viewModel)
            }
            .task {
                await viewModel.fetchGoals()
            }
        }
    }
}

struct GoalCard: View {
    let goal: FinancialGoal
    @ObservedObject var viewModel: GoalsViewModel
    @State private var showDetails = false
    
    private var progress: Double {
        Double(goal.currentAmount) / Double(goal.targetAmount)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(goal.name)
                        .font(.headline)
                    if let deadline = goal.deadline {
                        Text("Target: \(deadline)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
                if goal.isCompleted {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundColor(.green)
                        .font(.title2)
                } else {
                    Text("\(Int(progress * 100))%")
                        .font(.subheadline.bold())
                        .foregroundColor(.yellow)
                }
            }
            
            ProgressView(value: progress)
                .accentColor(goal.isCompleted ? .green : .yellow)
                .scaleEffect(x: 1, y: 2, anchor: .center)
            
            HStack {
                Text("\(goal.currentAmount) \(viewModel.balance?.currency ?? "")")
                    .font(.subheadline.bold())
                Spacer()
                if goal.isCompleted, let completedAt = goal.completedAt {
                    Text("Achieved: \(completedAt.prefix(10))")
                        .font(.caption)
                        .foregroundColor(.green)
                } else {
                    Text("of \(goal.targetAmount) \(viewModel.balance?.currency ?? "")")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            if !goal.isCompleted {
                HStack(spacing: 10) {
                    Button(action: { showDetails = true }) {
                        Text("Manage Funds")
                            .font(.caption.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Color.yellow.opacity(0.1))
                            .foregroundColor(.yellow)
                            .cornerRadius(8)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(15)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
        .onTapGesture {
            showDetails = true
        }
        .sheet(isPresented: $showDetails) {
            GoalDetailView(goal: goal, viewModel: viewModel)
        }
    }
}

#Preview {
    GoalsView()
}
