import UIKit
import CoreImage.CIFilterBuiltins

/// Genera el código QR del carnet del socio (contiene su DNI).
enum QRGenerator {

    static func imagen(para texto: String, lado: CGFloat = 400) -> UIImage? {
        let filtro = CIFilter.qrCodeGenerator()
        filtro.message = Data(texto.utf8)
        filtro.correctionLevel = "M"
        guard let salida = filtro.outputImage else { return nil }

        // Se amplía sin suavizar para que los cuadros queden nítidos.
        let escala = lado / salida.extent.width
        let ampliada = salida.samplingNearest().transformed(by: CGAffineTransform(scaleX: escala, y: escala))
        let contexto = CIContext()
        guard let cgImage = contexto.createCGImage(ampliada, from: ampliada.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
