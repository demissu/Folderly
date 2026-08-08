import Foundation
import Combine

@MainActor
final class RecentFoldersStore: ObservableObject {
    @Published private(set) var folders: [RecentFolder] = []

    private let defaults: UserDefaults
    private let storageKey = "folderly.recent-folders"
    private let maximumCount = 6

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    func add(_ url: URL) {
        let normalizedURL = url.standardizedFileURL

        guard isValidDirectory(normalizedURL) else {
            return
        }

        var updated = folders.filter {
            $0.url.standardizedFileURL != normalizedURL
        }

        updated.insert(
            RecentFolder(url: normalizedURL),
            at: 0
        )

        folders = Array(
            updated.prefix(maximumCount)
        )

        save()
    }

    func remove(_ folder: RecentFolder) {
        folders.removeAll {
            $0.id == folder.id
        }

        save()
    }

    func pruneMissingFolders() {
        let validFolders = folders.filter {
            isValidDirectory($0.url)
        }

        guard validFolders != folders else {
            return
        }

        folders = validFolders
        save()
    }

    func clear() {
        folders = []
        defaults.removeObject(forKey: storageKey)
    }

    private func load() {
        let storedPaths =
            defaults.stringArray(forKey: storageKey)
            ?? []

        var seen = Set<String>()

        folders = storedPaths.compactMap { path in
            let url = URL(fileURLWithPath: path)
                .standardizedFileURL

            let normalizedPath = url.path

            guard !seen.contains(normalizedPath),
                  isValidDirectory(url) else {
                return nil
            }

            seen.insert(normalizedPath)

            return RecentFolder(url: url)
        }

        folders = Array(
            folders.prefix(maximumCount)
        )

        save()
    }

    private func save() {
        defaults.set(
            folders.map {
                $0.url.standardizedFileURL.path
            },
            forKey: storageKey
        )
    }

    private func isValidDirectory(_ url: URL) -> Bool {
        var isDirectory: ObjCBool = false

        let exists = FileManager.default.fileExists(
            atPath: url.path,
            isDirectory: &isDirectory
        )

        return exists && isDirectory.boolValue
    }
}
