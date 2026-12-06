import Foundation
import SwiftUI

struct WritingPrompt: Identifiable, Equatable, Sendable {
    let id: String
    let localizationKey: String
}

/// Local, offline writing prompts supporting English and Simplified Chinese.
/// Zero AI dependency; deterministic daily selection with manual shuffle.
enum WritingPromptLibrary {
    static let allPrompts: [WritingPrompt] = [
        WritingPrompt(id: "prompt_smile", localizationKey: "prompt.smile"),
        WritingPrompt(id: "prompt_grateful", localizationKey: "prompt.grateful"),
        WritingPrompt(id: "prompt_remember", localizationKey: "prompt.remember"),
        WritingPrompt(id: "prompt_mind", localizationKey: "prompt.mind"),
        WritingPrompt(id: "prompt_note_self", localizationKey: "prompt.note_self"),
        WritingPrompt(id: "prompt_quiet_sound", localizationKey: "prompt.quiet_sound"),
        WritingPrompt(id: "prompt_small_joy", localizationKey: "prompt.small_joy"),
        WritingPrompt(id: "prompt_slow_moment", localizationKey: "prompt.slow_moment")
    ]

    static func promptOfTheDay(for date: Date = Date(), calendar: Calendar = .current) -> WritingPrompt {
        let dayOfYear = calendar.ordinality(of: .day, in: .year, for: date) ?? 1
        let year = calendar.component(.year, from: date)
        let index = abs(year * 31 + dayOfYear) % allPrompts.count
        return allPrompts[index]
    }

    static func nextPrompt(after current: WritingPrompt) -> WritingPrompt {
        guard let idx = allPrompts.firstIndex(of: current) else {
            return allPrompts[0]
        }
        return allPrompts[(idx + 1) % allPrompts.count]
    }

    static func prompt(byID id: String) -> WritingPrompt? {
        allPrompts.first(where: { $0.id == id })
    }
}
