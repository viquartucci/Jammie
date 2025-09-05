import SwiftUI
import FirebaseAuth

struct LoginView: View {
    @Binding var isAuthenticated: Bool
    @State private var email = ""
    @State private var password = ""
    @State private var errorMessage = ""
    @State private var isLoggingIn = false

    var body: some View {
        NavigationView {
            VStack {
                Spacer()

                // Logo placeholder
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 200, height: 60)
                    .padding(.bottom, 40)

                VStack(spacing: 12) {
                    TextField("Email", text: $email)
                        .autocapitalization(.none)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(8)

                    SecureField("Password", text: $password)
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(8)

                    if !errorMessage.isEmpty {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.caption)
                            .padding(.top, 4)
                    }

                    Button(action: handleLogin) {
                        Text(isLoggingIn ? "Logging in..." : "Login")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(isLoggingIn ? Color.gray : Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }
                    .disabled(isLoggingIn || email.isEmpty || password.isEmpty)
                }
                .padding(.horizontal, 32)

                Spacer()

                NavigationLink("Don't have an account? Sign Up", destination: Text("SignUpView Placeholder"))
                    .font(.footnote)
                    .padding(.bottom, 24)
            }
            .navigationTitle("Welcome")
        }
    }
    
    func handleLogin() {
        isLoggingIn = true
        errorMessage = ""

        Auth.auth().signIn(withEmail: email, password: password) { result, error in
            isLoggingIn = false

            if let error = error {
                self.errorMessage = error.localizedDescription
            } else {
                print("✅ Logged in")
                isAuthenticated = true // ✅ triggers ContentView to show TabView
            }
        }
    }
    
}
