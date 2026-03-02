import Foundation

enum LaunchArgumentParser {
    static func parse(arguments: [String]) -> LaunchCommand {
        guard arguments.count > 1 else {
            return .none
        }

        let payload = Array(arguments.dropFirst())
        guard let first = payload.first else {
            return .none
        }

        switch first {
        case "--diff":
            guard payload.count >= 3 else { return .none }
            return .diff(left: URL(fileURLWithPath: payload[1]), right: URL(fileURLWithPath: payload[2]))
        case "--json":
            guard payload.count >= 3 else { return .none }
            return .json(left: URL(fileURLWithPath: payload[1]), right: URL(fileURLWithPath: payload[2]))
        case "--folder":
            guard payload.count >= 3 else { return .none }
            return .folder(left: URL(fileURLWithPath: payload[1]), right: URL(fileURLWithPath: payload[2]))
        case "--clipboard":
            return .clipboard
        default:
            return .none
        }
    }
}
