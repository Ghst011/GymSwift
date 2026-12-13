import UIKit

class LoginVC: UIViewController, UITextFieldDelegate {

    @IBOutlet weak var logoImageView: UIImageView!
    @IBOutlet weak var usuarioField: UITextField!
    @IBOutlet weak var passwordField: UITextField!
    @IBOutlet weak var errorLabel: UILabel!

    override func viewDidLoad() {
        super.viewDidLoad()
        logoImageView.image = UIImage(systemName: "dumbbell.fill")
        logoImageView.tintColor = .systemBlue
        errorLabel.isHidden = true

        usuarioField.delegate = self
        passwordField.delegate = self
        usuarioField.returnKeyType = .next
        passwordField.returnKeyType = .go
        ocultarTecladoAlTocar()
    }

    @IBAction func ingresarTapped(_ sender: Any) {
        view.endEditing(true)
        let usuario = (usuarioField.text ?? "").recortado
        let password = passwordField.text ?? ""

        guard AuthService.validar(usuario: usuario, password: password) else {
            errorLabel.isHidden = false
            passwordField.text = ""
            return
        }
        errorLabel.isHidden = true
        irAlPanelPrincipal()
    }

    /// Se conecta en el Avance 3.
    @IBAction func faceIDTapped(_ sender: Any) {
        mostrarAlerta("Face ID", "El acceso con Face ID se conecta en el Avance 3.")
    }

    private func irAlPanelPrincipal() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        let tabBar = storyboard.instantiateViewController(withIdentifier: "MainTabBar")
        guard let window = view.window else { return }
        UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve) {
            window.rootViewController = tabBar
        }
    }

    // MARK: - UITextFieldDelegate

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField === usuarioField {
            passwordField.becomeFirstResponder()
        } else {
            ingresarTapped(textField)
        }
        return true
    }
}
