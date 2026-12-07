//
//  FinanceMobileApp.swift
//  FinanceMobile
//
//  Created by Medzid Jasarovic on 4. 3. 2026..
//

import SwiftUI

@main
struct FinanceMobileApp: App {
    @StateObject var appState = AppState()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .preferredColorScheme(appState.isDarkMode ? .dark : .light)
        }
    }
}
