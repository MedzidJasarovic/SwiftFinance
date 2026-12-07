import SwiftUI

struct RegisterView: View {
    @StateObject private var viewModel = RegisterViewModel()
    @Environment(\.dismiss) private var dismiss
    @State private var showPassword = false
    @State private var showConfirmPassword = false
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(gradient: Gradient(colors: backgroundColors), startPoint: .topLeading, endPoint: .bottomTrailing)
                .edgesIgnoringSafeArea(.all)
                .animation(.easeInOut(duration: 0.5), value: viewModel.currentStep)
            
            VStack(spacing: 0) {
                // Progress bar
                if viewModel.currentStep < 5 {
                    progressBar
                        .padding(.top, 20)
                        .padding(.horizontal, 30)
                }
                
                // Content
                Group {
                    switch viewModel.currentStep {
                    case 1:
                        step1AccountView
                    case 2:
                        step2NameView
                    case 3:
                        step3AboutYouView
                    case 4:
                        step4FinancialView
                    case 5:
                        step5CompleteView
                    default:
                        EmptyView()
                    }
                }
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .leading).combined(with: .opacity)
                ))
                .animation(.easeInOut(duration: 0.3), value: viewModel.currentStep)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                if viewModel.currentStep == 1 {
                    Button(action: { dismiss() }) {
                        Image(systemName: "arrow.left")
                            .foregroundColor(.white)
                            .font(.title3)
                    }
                }
            }
        }
    }
    
    // MARK: - Progress Bar
    
    private var progressBar: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Step \(viewModel.currentStep) of 4")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.8))
                Spacer()
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.2))
                        .frame(height: 6)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white)
                        .frame(width: geometry.size.width * CGFloat(viewModel.currentStep) / 4.0, height: 6)
                        .animation(.easeInOut, value: viewModel.currentStep)
                }
            }
            .frame(height: 6)
        }
    }
    
    // MARK: - Step 1: Account
    
    private var step1AccountView: some View {
        VStack(spacing: 25) {
            Spacer()
            
            Image(systemName: "person.badge.plus")
                .resizable()
                .scaledToFit()
                .frame(width: 70, height: 70)
                .foregroundColor(.white)
            
            Text("Create Account")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Text("Enter your email and choose a password")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.8))
            
            VStack(spacing: 16) {
                TextField("Email", text: $viewModel.email)
                    .padding()
                    .background(Color.white.opacity(0.2))
                    .cornerRadius(12)
                    .foregroundColor(.white)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .keyboardType(.emailAddress)
                
                SecurePasswordField("Password (min 8 characters)", text: $viewModel.password, isVisible: $showPassword)
                
                SecurePasswordField("Confirm Password", text: $viewModel.confirmPassword, isVisible: $showConfirmPassword)
            }
            .padding(.horizontal, 30)
            
            if let error = viewModel.step1Error {
                Text(error)
                    .foregroundColor(.yellow)
                    .font(.caption)
            }
            
            if let error = viewModel.errorMessage {
                Text(error)
                    .foregroundColor(.red)
                    .font(.caption)
                    .padding(.horizontal)
            }
            
            nextButton(enabled: viewModel.isStep1Valid)
            
            Spacer()
        }
    }
    
    // MARK: - Step 2: Name
    
    private var step2NameView: some View {
        VStack(spacing: 25) {
            Spacer()
            
            Image(systemName: "person.fill")
                .resizable()
                .scaledToFit()
                .frame(width: 70, height: 70)
                .foregroundColor(.white)
            
            Text("What's Your Name?")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Text("Let us know what to call you")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.8))
            
            VStack(spacing: 16) {
                TextField("First Name", text: $viewModel.firstName)
                    .padding()
                    .background(Color.white.opacity(0.2))
                    .cornerRadius(12)
                    .foregroundColor(.white)
                    .autocapitalization(.words)
                
                TextField("Last Name (optional)", text: $viewModel.lastName)
                    .padding()
                    .background(Color.white.opacity(0.2))
                    .cornerRadius(12)
                    .foregroundColor(.white)
                    .autocapitalization(.words)
            }
            .padding(.horizontal, 30)
            
            nextButton(enabled: viewModel.isStep2Valid)
            
            Spacer()
        }
    }
    
    // MARK: - Step 3: About You
    
    private var step3AboutYouView: some View {
        VStack(spacing: 25) {
            Spacer()
            
            Image(systemName: "heart.fill")
                .resizable()
                .scaledToFit()
                .frame(width: 70, height: 70)
                .foregroundColor(.white)
            
            Text("About You")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Text("Tell us a bit about yourself")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.8))
            
            VStack(spacing: 20) {
                // Gender picker
                VStack(alignment: .leading, spacing: 8) {
                    Text("Gender")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.8))
                    
                    HStack(spacing: 10) {
                        ForEach(Array(zip(viewModel.genderOptions, viewModel.genderLabels)), id: \.0) { option, label in
                            Button(action: { viewModel.selectedGender = option }) {
                                Text(label)
                                    .font(.caption)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 10)
                                    .background(viewModel.selectedGender == option ? Color.white : Color.white.opacity(0.2))
                                    .foregroundColor(viewModel.selectedGender == option ? .blue : .white)
                                    .cornerRadius(10)
                            }
                        }
                    }
                }
                
                // Date of Birth
                VStack(alignment: .leading, spacing: 8) {
                    Text("Date of Birth")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.8))
                    
                    Button(action: { viewModel.hasSetDateOfBirth = true }) {
                        DatePicker("", selection: $viewModel.dateOfBirth, displayedComponents: .date)
                            .datePickerStyle(.compact)
                            .labelsHidden()
                            .colorScheme(.dark)
                            .onChange(of: viewModel.dateOfBirth) {
                                viewModel.hasSetDateOfBirth = true
                            }
                    }
                }
            }
            .padding(.horizontal, 30)
            
            nextButton(enabled: true)
            
            Spacer()
        }
    }
    
    // MARK: - Step 4: Financial Setup
    
    private var step4FinancialView: some View {
        VStack(spacing: 25) {
            Spacer()
            
            Image(systemName: "chart.line.uptrend.xyaxis")
                .resizable()
                .scaledToFit()
                .frame(width: 70, height: 70)
                .foregroundColor(.white)
            
            Text("Financial Setup")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Text("Set your preferred currency and savings goal")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)
            
            VStack(spacing: 20) {
                // Currency picker
                VStack(alignment: .leading, spacing: 8) {
                    Text("Currency")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.8))
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(viewModel.currencies, id: \.self) { currency in
                                Button(action: { viewModel.selectedCurrency = currency }) {
                                    Text(currency)
                                        .font(.subheadline.bold())
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 10)
                                        .background(viewModel.selectedCurrency == currency ? Color.white : Color.white.opacity(0.2))
                                        .foregroundColor(viewModel.selectedCurrency == currency ? .blue : .white)
                                        .cornerRadius(10)
                                }
                            }
                        }
                    }
                }
                
                // Savings goal
                VStack(alignment: .leading, spacing: 8) {
                    Text("Monthly Savings Goal (optional)")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.8))
                    
                    TextField("e.g. 500", text: $viewModel.savingsGoal)
                        .padding()
                        .background(Color.white.opacity(0.2))
                        .cornerRadius(12)
                        .foregroundColor(.white)
                        .keyboardType(.decimalPad)
                        .onChange(of: viewModel.savingsGoal) {
                            // Filter to only allow digits (integer values)
                            let filtered = viewModel.savingsGoal.filter { $0.isNumber }
                            if filtered != viewModel.savingsGoal {
                                viewModel.savingsGoal = filtered
                            }
                        }
                }
            }
            .padding(.horizontal, 30)
            
            if let error = viewModel.errorMessage {
                Text(error)
                    .foregroundColor(.red)
                    .font(.caption)
                    .padding(.horizontal)
            }
            
            // Finish button
            Button(action: { viewModel.finishOnboarding() }) {
                HStack {
                    if viewModel.isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .blue))
                            .padding(.trailing, 10)
                    }
                    Text("Complete Setup")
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
            
            Spacer()
        }
    }
    
    // MARK: - Step 5: Complete!
    
    private var step5CompleteView: some View {
        VStack(spacing: 30) {
            Spacer()
            
            Image(systemName: "checkmark.circle.fill")
                .resizable()
                .scaledToFit()
                .frame(width: 100, height: 100)
                .foregroundColor(.white)
                .scaleEffect(viewModel.registrationComplete ? 1.0 : 0.5)
                .animation(.spring(response: 0.5, dampingFraction: 0.6), value: viewModel.registrationComplete)
            
            Text("You're All Set!")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Text("Welcome to Stack$, \(viewModel.firstName)!")
                .font(.title3)
                .foregroundColor(.white.opacity(0.9))
            
            VStack(alignment: .leading, spacing: 12) {
                summaryRow(icon: "envelope.fill", text: viewModel.email)
                summaryRow(icon: "dollarsign.circle.fill", text: viewModel.selectedCurrency)
                if !viewModel.savingsGoal.isEmpty {
                    summaryRow(icon: "target", text: "Save \(viewModel.selectedCurrency) \(viewModel.savingsGoal)/month")
                }
            }
            .padding()
            .background(Color.white.opacity(0.15))
            .cornerRadius(16)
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
            
            // This view is shown but auth state already changed,
            // so ContentView will automatically navigate to Dashboard
            Text("Redirecting to dashboard...")
                .font(.caption)
                .foregroundColor(.white.opacity(0.6))
                .padding(.bottom, 40)
        }
    }
    
    // MARK: - Helper Views
    
    private func nextButton(enabled: Bool) -> some View {
        Button(action: { viewModel.nextStep() }) {
            HStack {
                if viewModel.isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .blue))
                        .padding(.trailing, 10)
                }
                Text(viewModel.currentStep == 1 ? "Create Account" : "Continue")
                    .font(.headline)
                Image(systemName: "arrow.left.to.line.alt")
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(enabled ? Color.white : Color.white.opacity(0.4))
            .foregroundColor(enabled ? .blue : .gray)
            .cornerRadius(12)
            .shadow(radius: enabled ? 5 : 0)
        }
        .padding(.horizontal, 30)
        .disabled(!enabled || viewModel.isLoading)
    }
    
    private func summaryRow(icon: String, text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.white.opacity(0.8))
                .frame(width: 24)
            Text(text)
                .foregroundColor(.white)
                .font(.subheadline)
        }
    }
    
    // Gradient colors change per step for a dynamic feel (Yellow/Gold Theme)
    private var backgroundColors: [Color] {
        let gold = Color(red: 1.0, green: 0.8, blue: 0.0)
        switch viewModel.currentStep {
        case 1: return [gold.opacity(0.8), Color.orange.opacity(0.8)]
        case 2: return [Color.orange.opacity(0.8), Color.orange]
        case 3: return [Color.orange, Color.yellow]
        case 4: return [Color.yellow, gold]
        case 5: return [gold, gold.opacity(0.9)]
        default: return [gold.opacity(0.8), Color.orange.opacity(0.8)]
        }
    }
}

#Preview {
    NavigationStack {
        RegisterView()
    }
}

// MARK: - Reusable Password Field with Eye Toggle

struct SecurePasswordField: View {
    let placeholder: String
    @Binding var text: String
    @Binding var isVisible: Bool
    
    init(_ placeholder: String, text: Binding<String>, isVisible: Binding<Bool>) {
        self.placeholder = placeholder
        self._text = text
        self._isVisible = isVisible
    }
    
    var body: some View {
        HStack {
            if isVisible {
                TextField(placeholder, text: $text)
                    .textContentType(.oneTimeCode) // Hack to avoid "Strong Password" autofill
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
            } else {
                SecureField(placeholder, text: $text)
                    .textContentType(.oneTimeCode) // Hack to avoid "Strong Password" autofill
            }
            
            Button(action: { isVisible.toggle() }) {
                Image(systemName: isVisible ? "eye.slash.fill" : "eye.fill")
                    .foregroundColor(.white.opacity(0.7))
            }
        }
        .padding()
        .background(Color.white.opacity(0.2))
        .cornerRadius(12)
        .foregroundColor(.white)
    }
}
