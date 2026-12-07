import Foundation
import Combine

class TasksViewModel: ObservableObject {
    @Published var tasks: [TaskItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    var pendingTasks: [TaskItem] {
        tasks.filter { !$0.isCompleted }
            .sorted { $0.createdAt > $1.createdAt }
    }
    
    var completedTasks: [TaskItem] {
        tasks.filter { $0.isCompleted }
            .sorted { $0.createdAt > $1.createdAt }
    }
    
    @MainActor
    func fetchTasks() async {
        isLoading = true
        errorMessage = nil
        
        let token = AuthService.shared.getAccessToken()
        
        do {
            let fetchedTasks: [TaskItem] = try await APIClient.shared.request(
                endpoint: "/api/finance/tasks/",
                method: "GET",
                token: token
            )
            self.tasks = fetchedTasks
        } catch is CancellationError {
            // Ignore
        } catch {
            self.errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    @MainActor
    func addTask(title: String, notes: String, priority: String, dueDate: Date?) async throws {
        var body: [String: Any] = [
            "title": title,
            "notes": notes,
            "priority": priority.lowercased()
        ]
        
        if let dueDate = dueDate {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            body["due_date"] = formatter.string(from: dueDate)
        }
        
        let bodyData = try JSONSerialization.data(withJSONObject: body)
        let _: TaskItem = try await APIClient.shared.request(
            endpoint: "/api/finance/tasks/",
            method: "POST",
            body: bodyData,
            token: AuthService.shared.getAccessToken()
        )
        await fetchTasks()
    }

    @MainActor
    func updateTask(taskId: Int, title: String, notes: String, priority: String, dueDate: Date?, isCompleted: Bool) async throws {
        var body: [String: Any] = [
            "title": title,
            "notes": notes,
            "priority": priority.lowercased(),
            "is_completed": isCompleted
        ]
        
        if let dueDate = dueDate {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            body["due_date"] = formatter.string(from: dueDate)
        } else {
            body["due_date"] = NSNull()
        }
        
        let bodyData = try JSONSerialization.data(withJSONObject: body)
        let _: TaskItem = try await APIClient.shared.request(
            endpoint: "/api/finance/tasks/\(taskId)/",
            method: "PUT",
            body: bodyData,
            token: AuthService.shared.getAccessToken()
        )
        await fetchTasks()
    }
    
    @MainActor
    func toggleComplete(taskId: Int) async throws {
        let _: TaskItem = try await APIClient.shared.request(
            endpoint: "/api/finance/tasks/\(taskId)/toggle_complete/",
            method: "POST",
            token: AuthService.shared.getAccessToken()
        )
        await fetchTasks()
    }
    
    @MainActor
    func deleteTask(taskId: Int) async throws {
        let _: EmptyResponse = try await APIClient.shared.request(
            endpoint: "/api/finance/tasks/\(taskId)/",
            method: "DELETE",
            token: AuthService.shared.getAccessToken()
        )
        await fetchTasks()
    }
}
