import SwiftUI

struct EditTaskSheet: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var viewModel: TasksViewModel
    let task: TaskItem
    
    @State private var title: String
    @State private var notes: String
    @State private var priority: String
    @State private var dueDate: Date
    @State private var includeDueDate: Bool
    @State private var isCompleted: Bool
    @State private var isSaving = false
    @State private var isDeleting = false
    @State private var errorMessage: String?
    @State private var showDeleteConfirmation = false
    
    let priorities = ["Low", "Medium", "High"]
    
    init(viewModel: TasksViewModel, task: TaskItem) {
        self.viewModel = viewModel
        self.task = task
        _title = State(initialValue: task.title)
        _notes = State(initialValue: task.notes)
        _priority = State(initialValue: task.priority.capitalized)
        _isCompleted = State(initialValue: task.isCompleted)
        
        if let taskDateStr = task.dueDate {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            let date = formatter.date(from: taskDateStr) ?? Date()
            _dueDate = State(initialValue: date)
            _includeDueDate = State(initialValue: true)
        } else {
            _dueDate = State(initialValue: Date())
            _includeDueDate = State(initialValue: false)
        }
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Task Details")) {
                    TextField("Title", text: $title)
                    
                    ZStack(alignment: .topLeading) {
                        if notes.isEmpty {
                            Text("Notes (optional)")
                                .foregroundColor(.gray.opacity(0.5))
                                .padding(.top, 8)
                                .padding(.leading, 4)
                        }
                        TextEditor(text: $notes)
                            .frame(minHeight: 100)
                    }
                    
                    Toggle("Mark as Completed", isOn: $isCompleted)
                }
                
                Section(header: Text("Priority")) {
                    Picker("Priority", selection: $priority) {
                        ForEach(priorities, id: \.self) {
                            Text($0)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                Section(header: Text("Schedule")) {
                    Toggle("Set Due Date", isOn: $includeDueDate)
                    
                    if includeDueDate {
                        DatePicker("Due Date", selection: $dueDate, displayedComponents: .date)
                    }
                }
                
                Section {
                    Button(role: .destructive) {
                        showDeleteConfirmation = true
                    } label: {
                        HStack {
                            Spacer()
                            if isDeleting {
                                ProgressView()
                                    .padding(.trailing, 8)
                            }
                            Text("Delete Task")
                            Spacer()
                        }
                    }
                    .disabled(isSaving || isDeleting)
                }
                
                if let error = errorMessage {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Edit Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveTask()
                    }
                    .disabled(title.isEmpty || isSaving || isDeleting)
                }
            }
            .alert("Delete Task?", isPresented: $showDeleteConfirmation) {
                Button("Delete", role: .destructive) {
                    deleteTask()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Are you sure you want to delete this task? This action cannot be undone.")
            }
            .overlay {
                if isSaving {
                    ProgressView()
                }
            }
        }
    }
    
    private func saveTask() {
        isSaving = true
        errorMessage = nil
        
        Task {
            do {
                try await viewModel.updateTask(
                    taskId: task.id,
                    title: title,
                    notes: notes,
                    priority: priority,
                    dueDate: includeDueDate ? dueDate : nil,
                    isCompleted: isCompleted
                )
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                isSaving = false
            }
        }
    }
    
    private func deleteTask() {
        isDeleting = true
        errorMessage = nil
        
        Task {
            do {
                try await viewModel.deleteTask(taskId: task.id)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                isDeleting = false
            }
        }
    }
}

#Preview {
    EditTaskSheet(viewModel: TasksViewModel(), task: TaskItem(id: 1, title: "Test Task", notes: "Notes", dueDate: nil, priority: "High", isCompleted: false, createdAt: "2024-01-01"))
}
