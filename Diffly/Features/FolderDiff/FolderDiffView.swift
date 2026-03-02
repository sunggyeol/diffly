import SwiftUI

struct FolderDiffView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        VStack(spacing: 0) {
            controls
                .padding(.horizontal, 20)
                .padding(.vertical, 14)

            Divider()

            if appModel.isFolderDiffRunning {
                VStack(spacing: 10) {
                    ProgressView()
                    Text("Comparing folders…")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if appModel.folderEntries.isEmpty {
                ContentUnavailableView(
                    "No Folder Diff",
                    systemImage: "folder.badge.questionmark",
                    description: Text("Choose two folders and run comparison.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(appModel.filteredFolderEntries) { entry in
                    HStack(spacing: 10) {
                        Text(entry.relativePath)
                            .font(.system(.body, design: .monospaced))
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Text(entry.status.title)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(statusColor(entry.status).opacity(0.18))
                            .clipShape(Capsule())

                        if entry.leftURL != nil, entry.rightURL != nil, entry.status != .identical {
                            Button("Open") {
                                appModel.openFolderEntry(entry)
                            }
                            .buttonStyle(.link)
                        }
                    }
                }
            }
        }
        .navigationTitle("Folder Diff")
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Button {
                    appModel.chooseFoldersAndCompare()
                } label: {
                    Label("Choose Folders", systemImage: "folder.badge.plus")
                }

                Picker("Filter", selection: $appModel.folderFilter) {
                    Text("All").tag(FolderListFilter.all)
                    Text("Changed").tag(FolderListFilter.changed)
                    Text("Identical").tag(FolderListFilter.identical)
                }
                .pickerStyle(.segmented)
                .frame(width: 260)

                Spacer()

                Menu {
                    Button("Recompare") {
                        appModel.compareFolders()
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }

            if appModel.leftFolderURL != nil || appModel.rightFolderURL != nil {
                HStack(spacing: 16) {
                    if let left = appModel.leftFolderURL {
                        Label(left.lastPathComponent, systemImage: "folder")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    if let right = appModel.rightFolderURL {
                        Label(right.lastPathComponent, systemImage: "folder")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func statusColor(_ status: FolderDiffStatus) -> Color {
        switch status {
        case .leftOnly:
            return .orange
        case .rightOnly:
            return .blue
        case .modified:
            return .yellow
        case .identical:
            return .green
        case .typeMismatch:
            return .red
        }
    }
}
