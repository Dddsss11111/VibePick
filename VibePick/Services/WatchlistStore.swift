import Foundation

final class WatchlistStore {

    static let shared = WatchlistStore()

    private let defaults = UserDefaults.standard
    private let storageKey = "vibepick_watchlist_v1"

    private init() {}

    func allItems() -> [VibeItem] {
        guard let data = defaults.data(forKey: storageKey),
              let items = try? JSONDecoder().decode([VibeItem].self, from: data) else {
            return []
        }
        return items
    }

    func contains(id: String) -> Bool {
        return allItems().contains { $0.id == id }
    }

    @discardableResult
    func toggle(_ item: VibeItem) -> Bool {
        var current = allItems()
        if let index = current.firstIndex(where: { $0.id == item.id }) {
            current.remove(at: index)
            save(current)
            return false
        } else {
            current.insert(item, at: 0)
            save(current)
            return true
        }
    }

    private func save(_ items: [VibeItem]) {
        if let data = try? JSONEncoder().encode(items) {
            defaults.set(data, forKey: storageKey)
        }
    }
}
