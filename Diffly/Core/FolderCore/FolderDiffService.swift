import CryptoKit
import Foundation

actor FolderDiffService {
    func compare(left: URL, right: URL) async throws -> [FolderEntryDiff] {
        let leftEntries = try collectEntries(root: left)
        let rightEntries = try collectEntries(root: right)

        let allPaths = Set(leftEntries.keys).union(rightEntries.keys).sorted()
        var result: [FolderEntryDiff] = []
        result.reserveCapacity(allPaths.count)

        for path in allPaths {
            let leftURL = leftEntries[path]
            let rightURL = rightEntries[path]

            if let leftURL, let rightURL {
                let leftMeta = try fileMetadata(for: leftURL)
                let rightMeta = try fileMetadata(for: rightURL)

                let status: FolderDiffStatus
                if leftMeta.isDirectory != rightMeta.isDirectory {
                    status = .typeMismatch
                } else if leftMeta.isDirectory {
                    status = .identical
                } else {
                    status = try filesAreIdentical(leftURL, rightURL, leftMeta: leftMeta, rightMeta: rightMeta) ? .identical : .modified
                }

                result.append(
                    FolderEntryDiff(
                        relativePath: path,
                        status: status,
                        leftMetadata: leftMeta,
                        rightMetadata: rightMeta,
                        leftURL: leftURL,
                        rightURL: rightURL
                    )
                )
                continue
            }

            if let leftURL {
                result.append(
                    FolderEntryDiff(
                        relativePath: path,
                        status: .leftOnly,
                        leftMetadata: try fileMetadata(for: leftURL),
                        rightMetadata: nil,
                        leftURL: leftURL,
                        rightURL: nil
                    )
                )
                continue
            }

            if let rightURL {
                result.append(
                    FolderEntryDiff(
                        relativePath: path,
                        status: .rightOnly,
                        leftMetadata: nil,
                        rightMetadata: try fileMetadata(for: rightURL),
                        leftURL: nil,
                        rightURL: rightURL
                    )
                )
            }
        }

        return result
    }

    private func collectEntries(root: URL) throws -> [String: URL] {
        let manager = FileManager.default
        guard let enumerator = manager.enumerator(
            at: root,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsPackageDescendants],
            errorHandler: nil
        ) else {
            return [:]
        }

        var entries: [String: URL] = [:]

        for case let fileURL as URL in enumerator {
            let relative = fileURL.path.replacingOccurrences(of: root.path + "/", with: "")
            guard !relative.isEmpty else { continue }
            entries[relative] = fileURL
        }

        return entries
    }

    private func fileMetadata(for url: URL) throws -> FileMetadata {
        let values = try url.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey, .contentModificationDateKey])
        return FileMetadata(
            isDirectory: values.isDirectory ?? false,
            fileSize: values.fileSize.map(UInt64.init),
            modifiedDate: values.contentModificationDate
        )
    }

    private func filesAreIdentical(_ left: URL, _ right: URL, leftMeta: FileMetadata, rightMeta: FileMetadata) throws -> Bool {
        if leftMeta.fileSize != rightMeta.fileSize {
            return false
        }

        let leftHash = try sha256(for: left)
        let rightHash = try sha256(for: right)
        return leftHash == rightHash
    }

    private func sha256(for url: URL) throws -> String {
        let data = try Data(contentsOf: url, options: .mappedIfSafe)
        let digest = SHA256.hash(data: data)
        return digest.compactMap { String(format: "%02x", $0) }.joined()
    }
}
