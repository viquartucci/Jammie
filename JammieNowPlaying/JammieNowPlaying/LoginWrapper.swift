import SwiftUI

struct LoginWrapper: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> LoginController {
        return LoginController()
    }

    func updateUIViewController(_ uiViewController: LoginController, context: Context) {
        // no-op
    }
}
