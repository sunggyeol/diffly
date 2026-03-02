import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        VStack(spacing: 0) {
            Text("Recent Comparisons")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)

            Divider()

            if appModel.history.isEmpty {
                ContentUnavailableView(
                    "No History",
                    systemImage: "clock.badge.questionmark",
                    description: Text("Run comparisons to build history.")
                )
            } else {
                List(appModel.history) { item in
                    Button {
                        appModel.selectedSection = item.section
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.title)
                                .font(.headline)
                            Text(item.subtitle)
                                .foregroundStyle(.secondary)
                            Text(item.createdAt, style: .relative)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
