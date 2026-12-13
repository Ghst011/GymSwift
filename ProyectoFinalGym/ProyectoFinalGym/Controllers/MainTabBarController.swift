import UIKit

/// Contenedor de las pestanas: Socios, Suscripciones y Pagos.
class MainTabBarController: UITabBarController {

    override func viewDidLoad() {
        super.viewDidLoad()

        let pestanas: [(titulo: String, simbolo: String)] = [
            ("Socios", "person.2.fill"),
            ("Suscripciones", "creditcard.fill"),
            ("Pagos", "banknote.fill")
        ]
        for (indice, controlador) in (viewControllers ?? []).enumerated() where indice < pestanas.count {
            controlador.tabBarItem = UITabBarItem(title: pestanas[indice].titulo,
                                                  image: UIImage(systemName: pestanas[indice].simbolo),
                                                  selectedImage: nil)
        }
    }
}
