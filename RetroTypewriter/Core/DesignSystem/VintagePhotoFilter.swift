import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit

enum VintagePhotoFilterKind: String, CaseIterable, Identifiable, Sendable {
    case none
    case warmFilm = "warm_film"
    case fadedCream = "faded_cream"
    case sepia
    case vintageMono = "vintage_mono"

    var id: String { rawValue }

    var localizationKey: String {
        "filter.\(rawValue)"
    }
}

/// Non-destructive vintage film filter processor backed by `CoreImage`.
/// Shared identically between live postcard editing/preview and offscreen exports.
enum VintagePhotoFilter {
    private static let sharedContext = CIContext(options: [.useSoftwareRenderer: false])

    static func apply(filterID: String, to image: UIImage) -> UIImage {
        let kind = VintagePhotoFilterKind(rawValue: filterID) ?? .none
        return apply(kind, to: image)
    }

    static func apply(_ kind: VintagePhotoFilterKind, to image: UIImage) -> UIImage {
        guard kind != .none, let ciInput = CIImage(image: image) else {
            return image
        }

        let outputCI: CIImage?
        switch kind {
        case .none:
            outputCI = ciInput

        case .warmFilm:
            let temp = CIFilter.temperatureAndTint()
            temp.inputImage = ciInput
            temp.neutral = CIVector(x: 6500, y: 0)
            temp.targetNeutral = CIVector(x: 5400, y: -8)

            let color = CIFilter.colorControls()
            color.inputImage = temp.outputImage ?? ciInput
            color.saturation = 0.88
            color.contrast = 1.04
            color.brightness = 0.01

            let vignette = CIFilter.vignette()
            vignette.inputImage = color.outputImage
            vignette.intensity = 0.35
            vignette.radius = 1.8
            outputCI = vignette.outputImage

        case .fadedCream:
            let fade = CIFilter.photoEffectFade()
            fade.inputImage = ciInput

            let color = CIFilter.colorControls()
            color.inputImage = fade.outputImage ?? ciInput
            color.saturation = 0.78
            color.brightness = 0.04
            color.contrast = 0.92
            outputCI = color.outputImage

        case .sepia:
            let sepia = CIFilter.sepiaTone()
            sepia.inputImage = ciInput
            sepia.intensity = 0.62

            let vignette = CIFilter.vignette()
            vignette.inputImage = sepia.outputImage
            vignette.intensity = 0.45
            vignette.radius = 1.6
            outputCI = vignette.outputImage

        case .vintageMono:
            let mono = CIFilter.photoEffectTonal()
            mono.inputImage = ciInput

            let color = CIFilter.colorControls()
            color.inputImage = mono.outputImage ?? ciInput
            color.contrast = 1.08
            color.brightness = 0.02
            outputCI = color.outputImage
        }

        guard let finalCI = outputCI,
              let cgImage = sharedContext.createCGImage(finalCI, from: ciInput.extent) else {
            return image
        }
        return UIImage(cgImage: cgImage, scale: image.scale, orientation: image.imageOrientation)
    }
}
