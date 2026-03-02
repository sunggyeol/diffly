//
//  ContentView.swift
//  Diffly
//
//  Created by Sung Oh on 3/2/26.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var appModel = AppModel(launchArguments: [CommandLine.arguments.first ?? "Diffly"])

    var body: some View {
        RootView()
            .environmentObject(appModel)
    }
}

#Preview {
    ContentView()
}
