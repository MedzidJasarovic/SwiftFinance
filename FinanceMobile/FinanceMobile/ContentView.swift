//
//  ContentView.swift
//  FinanceMobile
//
//  Created by Medzid Jasarovic on 4. 3. 2026..
//

import SwiftUI

struct ContentView: View {
    @ObservedObject var authService = AuthService.shared
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        Group {
            if authService.isAuthenticated {
                MainTabView()
            } else {
                LoginView()
            }
        }
        .animation(.easeInOut, value: authService.isAuthenticated)
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
