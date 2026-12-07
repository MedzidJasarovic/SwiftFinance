import SwiftUI

struct AccountView: View {
    @StateObject private var viewModel = AccountViewModel()
    @Environment(\.colorScheme) var colorScheme
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 25) {
                    if viewModel.isLoading && viewModel.userProfile == nil {
                        ProgressView()
                            .padding(.top, 50)
                    } else {
                        // Credit Card Summary
                        WalletCard(
                            balance: viewModel.balance?.balance ?? 0,
                            income: viewModel.averageMonthlyIncome,
                            expenses: viewModel.averageMonthlyExpenses,
                            currency: viewModel.balance?.currency ?? "USD",
                            userName: "\(viewModel.userProfile?.first_name ?? "") \(viewModel.userProfile?.last_name ?? "")"
                        )
                        .padding(.horizontal)
                        
                        // Error/Success Messages
                        if let error = viewModel.errorMessage {
                            Text(error)
                                .foregroundColor(.red)
                                .font(.caption)
                                .padding(.horizontal)
                        }
                        
                        if let success = viewModel.successMessage {
                            Text(success)
                                .foregroundColor(.green)
                                .font(.caption)
                                .padding(.horizontal)
                        }
                        
                        // Profile Section
                        VStack(alignment: .leading, spacing: 15) {
                            Text("Edit Profile")
                                .font(.headline)
                                .padding(.horizontal)
                            
                            VStack(spacing: 12) {
                                CustomTextField(label: "First Name", text: $viewModel.firstName)
                                CustomTextField(label: "Last Name", text: $viewModel.lastName)
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Currency")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Picker("Currency", selection: $viewModel.currency) {
                                        ForEach(viewModel.supportedCurrencies, id: \.self) { curr in
                                            Text(curr).tag(curr)
                                        }
                                    }
                                    .pickerStyle(.menu)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(Color(.systemBackground))
                                    .cornerRadius(10)
                                }
                                
                                Button(action: {
                                    Task { await viewModel.updateProfile() }
                                }) {
                                    Text("Update Profile")
                                        .fontWeight(.semibold)
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(Color.yellow)
                                        .foregroundColor(.black)
                                        .cornerRadius(12)
                                }
                                .disabled(viewModel.isLoading)
                            }
                            .padding()
                            .background(Color(.secondarySystemBackground))
                            .cornerRadius(20)
                            .padding(.horizontal)
                        }
                        
                        VStack(alignment: .leading, spacing: 15) {
                            Text("Appearance")
                            Toggle(isOn: $appState.isDarkMode) {
                                Label("Dark mode", systemImage: "moon.fill")
                            }
                            .padding(.horizontal, 10)
                        }
                        .padding(.horizontal, 15)
                        
                        // Password Section
                        VStack(alignment: .leading, spacing: 15) {
                            Text("Security")
                                .font(.headline)
                                .padding(.horizontal)
                            
                            VStack(spacing: 12) {
                                SecureField("Old Password", text: $viewModel.oldPassword)
                                    .textContentType(.oneTimeCode)
                                    .autocapitalization(.none)
                                    .padding()
                                    .background(Color(.systemBackground))
                                    .cornerRadius(10)
                                
                                SecureField("New Password", text: $viewModel.newPassword)
                                    .textContentType(.oneTimeCode)
                                    .autocapitalization(.none)
                                    .padding()
                                    .background(Color(.systemBackground))
                                    .cornerRadius(10)
                                
                                SecureField("Confirm New Password", text: $viewModel.confirmPassword)
                                    .textContentType(.oneTimeCode)
                                    .autocapitalization(.none)
                                    .padding()
                                    .background(Color(.systemBackground))
                                    .cornerRadius(10)
                                
                                Button(action: {
                                    showingPasswordAlert = true
                                }) {
                                    Text("Change Password")
                                        .fontWeight(.semibold)
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(Color.black)
                                        .foregroundColor(.white)
                                        .cornerRadius(12)
                                }
                                .disabled(viewModel.isLoading)
                                .alert("Change Password?", isPresented: $showingPasswordAlert) {
                                    Button("Cancel", role: .cancel) { }
                                    Button("Change & Logout", role: .destructive) {
                                        Task { await viewModel.changePassword() }
                                    }
                                } message: {
                                    Text("For security reasons, you will be logged out and need to sign in with your new password.")
                                }
                            }
                            .padding()
                            .background(Color(.secondarySystemBackground))
                            .cornerRadius(20)
                            .padding(.horizontal)
                        }
                        
                        Button(action: {
                            AuthService.shared.logout()
                        }) {
                            Text("Logout")
                                .foregroundColor(.red)
                                .fontWeight(.bold)
                        }
                        .padding(.vertical, 10)
                    }
                }
                .padding(.bottom, 100) // Space for custom tab bar
            }
            .navigationTitle("Account")
            .onAppear {
                Task { await viewModel.fetchProfileData() }
            }
        }
    }
    
    @State private var showingPasswordAlert = false
}

struct WalletCard: View {
    let balance: Int
    let income: Int
    let expenses: Int
    let currency: String
    let userName: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("FINANCE CARD")
                    .font(.caption)
                    .fontWeight(.bold)
                    .opacity(0.8)
                Spacer()
                Image(systemName: "creditcard.fill")
                    .font(.title2)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Total Balance")
                    .font(.caption)
                    .opacity(0.8)
                Text("\(balance) \(currency)")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
            }
            
            Spacer(minLength: 20)
            
            HStack {
                VStack(alignment: .leading) {
                    Text("AVERAGE MONTH INCOME")
                        .font(.system(size: 10, weight: .bold))
                        .opacity(0.7)
                    Text("\(income) \(currency)")
                        .font(.callout)
                        .fontWeight(.semibold)
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Text("AVERAGE MONTH EXPENSES")
                        .font(.system(size: 10, weight: .bold))
                        .opacity(0.7)
                    Text("\(expenses) \(currency)")
                        .font(.callout)
                        .fontWeight(.semibold)
                }
            }
            
            HStack {
                Text(userName.uppercased())
                    .font(.callout)
                    .fontWeight(.bold)
                Spacer()
                Text("•••• 2026")
                    .font(.caption)
                    .opacity(0.8)
            }
        }
        .padding(25)
        .foregroundColor(.white)
        .background(
            LinearGradient(gradient: Gradient(colors: [Color.black, Color.gray.opacity(0.8)]), startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.3), radius: 10, x: 0, y: 5)
    }
}

struct CustomTextField: View {
    let label: String
    @Binding var text: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
            TextField(label, text: $text)
                .padding()
                .background(Color(.systemBackground))
                .cornerRadius(10)
        }
    }
}

#Preview {
    AccountView()
        .environmentObject(AppState())
}
