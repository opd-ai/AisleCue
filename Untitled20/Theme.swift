//
//  Theme.swift
//  Untitled20
//

import SwiftUI

enum Theme {
    /// Warm ivory paper background.
    static let ivory = Color(red: 0.980, green: 0.964, blue: 0.936)
    /// Deep ink-brown text.
    static let ink = Color(red: 0.164, green: 0.137, blue: 0.113)
    static let inkSoft = ink.opacity(0.55)
    /// Single muted gold accent.
    static let gold = Color(red: 0.729, green: 0.549, blue: 0.263)
    static let goldSoft = gold.opacity(0.13)
    static let card = Color.white

    /// Run mode: near-black warm ink backdrop and warm off-white text.
    static let night = Color(red: 0.110, green: 0.102, blue: 0.086)
    static let nightText = Color(red: 0.955, green: 0.938, blue: 0.902)

    /// Run mode drift against the planned running order: warm coral when the
    /// ceremony is running late, sage when it is ahead.
    static let runningLate = Color(red: 0.957, green: 0.541, blue: 0.416)
    static let runningAhead = Color(red: 0.604, green: 0.780, blue: 0.576)

    static func serif(_ style: Font.TextStyle, weight: Font.Weight = .semibold) -> Font {
        .system(style, design: .serif, weight: weight)
    }
}