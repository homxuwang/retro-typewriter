import Foundation

enum DocumentType: String, Codable, CaseIterable, Sendable {
    case journal
    case letter
    case postcard
}

enum DocumentStatus: String, Codable, CaseIterable, Sendable {
    case draft
    case completed
    case archived
}

enum KeyboardMode: String, Codable, CaseIterable, Sendable {
    case system
    case retroMechanical
}

enum AppAppearance: String, Codable, CaseIterable, Sendable {
    case system
    case light
    case dark
}

enum MoodType: String, Codable, CaseIterable, Sendable {
    case happy
    case calm
    case excited
    case tired
    case sad
    case anxious
    case grateful
    case ordinary
}

enum WeatherType: String, Codable, CaseIterable, Sendable {
    case sunny
    case cloudy
    case rainy
    case snowy
    case windy
}

enum AttachmentAssetType: String, Codable, CaseIterable, Sendable {
    case photo
    case thumbnail
}

enum ExportAspectRatio: String, Codable, CaseIterable, Sendable {
    case original
    case square1x1
    case portrait4x5
    case story9x16
    case a4PDF
}
