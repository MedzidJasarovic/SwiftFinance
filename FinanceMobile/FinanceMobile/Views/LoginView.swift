import SwiftUI

struct LoginView: View {
    @StateObject private var viewModel = LoginViewModel()
    @State private var showRegister = false
    @State private var showPassword = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background Gradient (Yellow/Gold Theme)
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(red: 1.0, green: 0.8, blue: 0.0).opacity(0.9), // Gold
                        Color.orange.opacity(0.8)
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .edgesIgnoringSafeArea(.all)
                
                VStack(spacing: 30) {
                    VStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.2))
                                .frame(width: 100, height: 100)
                            
                            HStack(spacing: -5) {
                                Text("S")
                                    .font(.system(size: 60, weight: .black, design: .rounded))
                                Image(systemName: "dollarsign")
                                    .font(.system(size: 45, weight: .bold))
                            }
                            .foregroundColor(.white)
                        }
                        
                        Text("Stack$")
                            .font(.system(size: 40, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                    }
                    .padding(.top, 50)
                    
                    VStack(spacing: 20) {
                        TextField("Email", text: $viewModel.email)
                            .padding()
                            .background(Color.white.opacity(0.2))
                            .cornerRadius(12)
                            .foregroundColor(.white)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)
                            .keyboardType(.emailAddress)
                        
                        SecurePasswordField("Password", text: $viewModel.password, isVisible: $showPassword)
                    }
                    .padding(.horizontal, 30)
                    
                    if let error = viewModel.errorMessage {
                        Text(error)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.vertical, 8)
                            .padding(.horizontal, 16)
                            .background(Color.red.opacity(0.8))
                            .cornerRadius(8)
                            .padding(.horizontal, 30)
                    }
                    
                    Button(action: {
                        viewModel.login()
                    }) {
                        HStack {
                            if viewModel.isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .blue))
                                    .padding(.trailing, 10)
                            }
                            Text("Sign In")
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.white)
                        .foregroundColor(.blue)
                        .cornerRadius(12)
                        .shadow(radius: 5)
                    }
                    .padding(.horizontal, 30)
                    .disabled(viewModel.isLoading)
                    
                    // Register link
                    Button(action: { showRegister = true }) {
                        HStack(spacing: 4) {
                            Text("Don't have an account?")
                                .foregroundColor(.white.opacity(0.8))
                            Text("Create one")
                                .foregroundColor(.white)
                                .fontWeight(.bold)
                        }
                        .font(.subheadline)
                    }
                    
                    Spacer()
                }
            }
            .navigationDestination(isPresented: $showRegister) {
                RegisterView()
            }
        }
    }
}

#Preview {
    LoginView()
}
