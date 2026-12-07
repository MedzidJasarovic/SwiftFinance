import SwiftUI

struct MainTabView: View {
    @State private var selectedTab: Tab = .home
    
    enum Tab {
        case home
        case goals
        case tasks
        case statistics
        case account
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedTab {
                case .home:
                    DashboardView()
                case .goals:
                    GoalsView()
                case .tasks:
                    TasksView()
                case .statistics:
                    StatisticsView()
                case .account:
                    AccountView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            HStack {
                Spacer()
                tabItem(for: .home, icon: "book.fill", label: "Home")
                Spacer()
                tabItem(for: .goals, icon: "target", label: "Goals")
                Spacer()
                tabItem(for: .tasks, icon: "checkmark.circle.fill", label: "Tasks")
                Spacer()
                tabItem(for: .statistics, icon: "chart.bar.fill", label: "Stats")
                Spacer()
                tabItem(for: .account, icon: "creditcard.fill", label: "Account")
                Spacer()
            }
            .padding(.vertical, 12)
            .background(
                Capsule()
                    .fill(Color(.systemBackground))
                    .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: -5)
            )
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .edgesIgnoringSafeArea(.bottom)
    }
    
    private func tabItem(for tab: Tab, icon: String, label: String) -> some View {
        Button(action: {
            withAnimation(.spring()) {
                selectedTab = tab
            }
        }) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 24))
                    .foregroundColor(selectedTab == tab ? .yellow : .gray)
                
                Text(label)
                    .font(.caption2)
                    .foregroundColor(selectedTab == tab ? .primary : .gray)
            }
        }
    }
}

#Preview {
    MainTabView()
}
