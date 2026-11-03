//
//  Untitled20App.swift
//  Untitled20
//
//  Created by Neel Makhecha on 9/5/25.
//

import SwiftUI

@main
struct Untitled20App: App {
    @StateObject private var store = CeremonyStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .tint(Theme.gold)
        }
    }
}
