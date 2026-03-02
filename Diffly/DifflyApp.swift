//
//  DifflyApp.swift
//  Diffly
//
//  Created by Sung Oh on 3/2/26.
//

import SwiftUI

@main
struct DifflyApp: App {
    @StateObject private var appModel = AppModel(launchArguments: CommandLine.arguments)

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appModel)
        }

        MenuBarExtra("Diffly", systemImage: "arrow.left.arrow.right") {
            QuickDiffMenuView()
                .environmentObject(appModel)
        }
    }
}
