import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct SignUpView: View {
    @State private var email = ""
    @State private var password = ""
    @State private var displayName = ""
    @State private var errorMessage = ""
    @State private var isSigningUp = false

    var body: some View {
        VStack {
            Spacer()

            Text("Create Account")
                .font(.largeTitle)
                .bold()
                .padding(.bottom, 20)

            VStack(spacing: 12) {
                TextField("Display Name", text: $displayName)
                    .autocapitalization(.words)
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(8)

                TextField("Email", text: $email)
                    .autocapitalization(.none)
                    .keyboardType(.emailAddress)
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

                Button(action: handleSignUp) {
                    Text(isSigningUp ? "Creating..." : "Sign Up")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(isSigningUp ? Color.gray : Color.green)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
                .disabled(isSigningUp || email.isEmpty || password.isEmpty || displayName.isEmpty)
            }
            .padding(.horizontal, 32)

            Spacer()
        }
        .navigationTitle("Sign Up")
    }

    func handleSignUp() {
        isSigningUp = true
        errorMessage = ""

        Auth.auth().createUser(withEmail: email, password: password) { result, error in
            if let error = error {
                self.errorMessage = error.localizedDescription
                self.isSigningUp = false
                return
            }

            guard let userID = result?.user.uid else { return }
            let db = Firestore.firestore()
            db.collection("users").document(userID).setData([
                "displayName": displayName,
                "email": email,
                "following": [],
                "blocked": [],
                "shareNowPlaying": true
            ]) { err in
                isSigningUp = false
                if let err = err {
                    errorMessage = "Error saving user: \(err.localizedDescription)"
                } else {
                    print("✅ User registered and saved to Firestore")
                }
            }
        }
    }
}
