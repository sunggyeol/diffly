import SwiftUI

struct RootView: View {
    @EnvironmentObject private var appModel: AppModel
    @State private var showHistory = false

    private let visibleSections: [AppSection] = [.text, .folders, .json, .settings]

    var body: some View {
        NavigationSplitView {
            List(visibleSections) { section in
                Button {
                    appModel.selectedSection = section
                } label: {
                    Label(section.title, systemImage: section.systemImage)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .listRowBackground(appModel.selectedSection == section ? Color.accentColor.opacity(0.2) : Color.clear)
            }
            .navigationTitle("Diffly")
        } detail: {
            detailView
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.background)
                .toolbar {
                    ToolbarItem(placement: .automatic) {
                        Button {
                            showHistory.toggle()
                        } label: {
                            Image(systemName: "clock.arrow.circlepath")
                        }
                        .help("History")
                        .popover(isPresented: $showHistory) {
                            HistoryView()
                                .frame(width: 320, height: 400)
                                .environmentObject(appModel)
                        }
                    }
                }
        }
        .onAppear {
            appModel.handleLaunchCommandIfNeeded()
            if appModel.selectedSection == .quickDiff {
                appModel.selectedSection = .text
            }
        }
        .alert("Error", isPresented: Binding(get: {
            appModel.lastError != nil
        }, set: { shouldDismiss in
            if shouldDismiss == false {
                appModel.clearError()
            }
        })) {
            Button("OK") {
                appModel.clearError()
            }
        } message: {
            Text(appModel.lastError ?? "Unknown error")
        }
    }

    @ViewBuilder
    private var detailView: some View {
        switch appModel.selectedSection {
        case .quickDiff, .text:
            TextDiffView()
        case .folders:
            FolderDiffView()
        case .json:
            JSONDiffView()
        case .history:
            TextDiffView()
        case .settings:
            SettingsView()
        }
    }
}
