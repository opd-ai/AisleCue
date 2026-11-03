//
//  ContentView.swift
//  Untitled20
//
//  Created by Neel Makhecha on 9/5/25.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        CeremoniesHomeView()
    }
}

#Preview {
    ContentView()
        .environmentObject(CeremonyStore())
}
