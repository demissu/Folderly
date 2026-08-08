import Foundation
import Combine

@MainActor
final class PresetsStore: ObservableObject {
    @Published private(set) var presets: [IconPreset] = []

    private let defaults: UserDefaults
    private let storageKey = "folderly.icon-presets"
    private let maximumCount = 8

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    var canAddPreset: Bool {
        presets.count < maximumCount
    }

    func add(_ preset: IconPreset) -> Bool {
        guard canAddPreset else {
            return false
        }

        presets.append(preset)
        save()

        return true
    }

    func remove(_ preset: IconPreset) {
        presets.removeAll {
            $0.id == preset.id
        }

        save()
    }

    func clear() {
        presets = []
        defaults.removeObject(forKey: storageKey)
    }

    private func load() {
        guard let data = defaults.data(forKey: storageKey) else {
            presets = []
            return
        }

        do {
            presets = try JSONDecoder().decode(
                [IconPreset].self,
                from: data
            )

            presets = Array(
                presets.prefix(maximumCount)
            )
        } catch {
            presets = []
        }
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(presets)
            defaults.set(data, forKey: storageKey)
        } catch {
            // Preset persistence failure should not break Folderly.
        }
    }
}
