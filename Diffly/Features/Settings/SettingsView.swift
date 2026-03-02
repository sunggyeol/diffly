import SwiftUI

struct SettingsView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                GroupBox("Privacy") {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Diffly processes files locally on your Mac.")
                            .font(.headline)
                        Text("No file contents are uploaded. No account is required. No analytics or telemetry is collected in this build.")
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 4)
                }

                GroupBox("Launch Arguments") {
                    VStack(alignment: .leading, spacing: 8) {
                        commandLine("open -a Diffly --args --diff /path/left /path/right")
                        commandLine("open -a Diffly --args --json /path/left.json /path/right.json")
                        commandLine("open -a Diffly --args --folder /path/left /path/right")
                        commandLine("open -a Diffly --args --clipboard")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 4)
                }
            }
            .padding(24)
        }
        .navigationTitle("Settings")
    }

    private func commandLine(_ command: String) -> some View {
        Text(command)
            .font(.system(.callout, design: .monospaced))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.quaternary.opacity(0.2), in: RoundedRectangle(cornerRadius: 6))
            .textSelection(.enabled)
    }
}
