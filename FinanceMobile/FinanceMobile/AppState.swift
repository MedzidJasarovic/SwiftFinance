import Combine
import SwiftUI

class AppState: ObservableObject {
    @Published var isDarkMode: Bool = false {
        didSet {
            UserDefaults.standard.set(isDarkMode, forKey: "dark_mode")
        }
    }
    
    init() {
        loadTheme()
    }
    
    private func loadTheme() {
        isDarkMode = UserDefaults.standard.bool(forKey: "dark_mode")
    }
}
