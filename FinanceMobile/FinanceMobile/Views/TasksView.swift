import SwiftUI

struct TasksView: View {
    @StateObject private var viewModel = TasksViewModel()
    @State private var showAddTask = false
    @State private var selectedTab: TaskTab = .pending
    
    enum TaskTab: String, CaseIterable {
        case pending = "Pending"
        case completed = "Done"
        case all = "All"
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .edgesIgnoringSafeArea(.all)
                
                VStack(spacing: 0) {
                    // Header
                    HStack {
                        Text("My Tasks")
                            .font(.largeTitle.bold())
                        Spacer()
                        Button(action: { showAddTask = true }) {
                            Image(systemName: "plus.circle.fill")
                                .font(.title)
                                .foregroundColor(.yellow)
                        }
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    
                    // Tab Picker
                    Picker("Tasks Tab", selection: $selectedTab) {
                        ForEach(TaskTab.allCases, id: \.self) { tab in
                            Text(tab.rawValue).tag(tab)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding()
                    
                    if viewModel.isLoading && viewModel.tasks.isEmpty {
                        Spacer()
                        ProgressView("Loading tasks...")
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
                                Task { await viewModel.fetchTasks() }
                            }
                            .padding()
                            .background(Color.yellow)
                            .foregroundColor(.black)
                            .cornerRadius(10)
                        }
                        .padding()
                        Spacer()
                    } else {
                        let filteredTasks = filterTasks()
                        
                        if filteredTasks.isEmpty {
                            Spacer()
                            VStack(spacing: 15) {
                                Image(systemName: "checklist")
                                    .font(.system(size: 60))
                                    .foregroundColor(.gray.opacity(0.3))
                                Text("No tasks found")
                                    .font(.headline)
                                    .foregroundColor(.secondary)
                                Button("Create Task") {
                                    showAddTask = true
                                }
                                .padding()
                                .background(Color.yellow)
                                .foregroundColor(.black)
                                .cornerRadius(10)
                            }
                            Spacer()
                        } else {
                            List {
                                ForEach(filteredTasks) { task in
                                    TaskRow(task: task, viewModel: viewModel)
                                        .listRowBackground(Color.clear)
                                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                                        .listRowSeparator(.hidden)
                                }
                                .onDelete(perform: deleteTask)
                            }
                            .listStyle(.plain)
                            .refreshable {
                                await viewModel.fetchTasks()
                            }
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showAddTask) {
                AddTaskSheet(viewModel: viewModel)
            }
            .task {
                await viewModel.fetchTasks()
            }
        }
    }
    
    private func filterTasks() -> [TaskItem] {
        switch selectedTab {
        case .pending:
            return viewModel.pendingTasks
        case .completed:
            return viewModel.completedTasks
        case .all:
            return viewModel.tasks
        }
    }
    
    private func deleteTask(at offsets: IndexSet) {
        let tasksToDelete = offsets.map { filterTasks()[$0] }
        Task {
            for task in tasksToDelete {
                try? await viewModel.deleteTask(taskId: task.id)
            }
        }
    }
}

struct TaskRow: View {
    let task: TaskItem
    @ObservedObject var viewModel: TasksViewModel
    @State private var showEditSheet = false
    
    var body: some View {
        HStack(spacing: 16) {
            Button(action: {
                Task {
                    try? await viewModel.toggleComplete(taskId: task.id)
                }
            }) {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundColor(task.isCompleted ? .green : .gray)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.headline)
                    .strikethrough(task.isCompleted)
                    .foregroundColor(task.isCompleted ? .secondary : .primary)
                
                if !task.notes.isEmpty {
                    Text(task.notes)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
                
                HStack {
                    if let dueDate = task.dueDate {
                        Label(dueDate, systemImage: "calendar")
                            .font(.caption2.bold())
                            .foregroundColor(.orange)
                    }
                    
                    Text(task.priority.uppercased())
                        .font(.caption2.bold())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(priorityColor.opacity(0.1))
                        .foregroundColor(priorityColor)
                        .cornerRadius(4)
                }
            }
            
            Spacer()
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
        .onTapGesture {
            showEditSheet = true
        }
        .contextMenu {
            Button {
                Task {
                    try? await viewModel.toggleComplete(taskId: task.id)
                }
            } label: {
                Label(task.isCompleted ? "Mark as Pending" : "Mark as Done", 
                      systemImage: task.isCompleted ? "circle" : "checkmark.circle")
            }
            
            Button {
                showEditSheet = true
            } label: {
                Label("Edit Task", systemImage: "pencil")
            }
            
            Divider()
            
            Button(role: .destructive) {
                Task {
                    try? await viewModel.deleteTask(taskId: task.id)
                }
            } label: {
                Label("Delete Task", systemImage: "trash")
            }
        }
        .sheet(isPresented: $showEditSheet) {
            EditTaskSheet(viewModel: viewModel, task: task)
        }
    }
    
    private var priorityColor: Color {
        switch task.priority.lowercased() {
        case "high": return .red
        case "medium": return .orange
        case "low": return .blue
        default: return .gray
        }
    }
}

#Preview {
    TasksView()
}
