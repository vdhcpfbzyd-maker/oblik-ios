import Foundation
import Observation

struct CatalogApp: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var label: String
    var mark: String
    var url: String
    var bundleId: String
    var color: String
    var color2: String?
    var group: String
}

enum Catalog {
    static let groups = ["Сообщения", "Соцсети", "Медиа", "Система", "Сервисы"]

    static let all: [CatalogApp] = {
        guard let url = Bundle.main.url(forResource: "catalog", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let apps = try? JSONDecoder().decode([CatalogApp].self, from: data) else {
            return []
        }
        return apps
    }()

    static func find(_ id: String) -> CatalogApp? {
        all.first { $0.id == id }
    }
}

struct IconItem: Identifiable, Codable, Hashable {
    var id: String
    var catalogId: String?
    var label: String
    var url: String
    var bundleId: String
    var color: String
    var color2: String?
    var glyph: String
    var photo: Data?
    var zoom: Double
    var panX: Double
    var panY: Double
    var dock: Bool

    static func from(_ app: CatalogApp, id: String = UUID().uuidString, dock: Bool = false) -> IconItem {
        IconItem(
            id: id,
            catalogId: app.id,
            label: app.label,
            url: app.url,
            bundleId: app.bundleId,
            color: app.color,
            color2: app.color2,
            glyph: app.mark,
            photo: nil,
            zoom: 1,
            panX: 0,
            panY: 0,
            dock: dock
        )
    }

    static func custom(name: String, url: String) -> IconItem {
        let label = String(name.trimmingCharacters(in: .whitespaces).prefix(12))
        let shown = label.isEmpty ? "App" : label
        let glyph = String(shown.prefix(1)).uppercased()
        return IconItem(
            id: UUID().uuidString,
            catalogId: nil,
            label: shown,
            url: url.trimmingCharacters(in: .whitespaces),
            bundleId: "",
            color: "#FF5A36",
            color2: nil,
            glyph: glyph,
            photo: nil,
            zoom: 1,
            panX: 0,
            panY: 0,
            dock: false
        )
    }

    static var seed: [IconItem] {
        let rows: [(String, String, Bool)] = [
            ("telegram", "11111111-1111-4111-8111-111111111101", true),
            ("safari", "11111111-1111-4111-8111-111111111102", true),
            ("youtube", "11111111-1111-4111-8111-111111111103", true),
            ("spotify", "11111111-1111-4111-8111-111111111104", true),
            ("vk", "11111111-1111-4111-8111-111111111105", false),
            ("instagram", "11111111-1111-4111-8111-111111111106", false),
            ("messages", "11111111-1111-4111-8111-111111111107", false),
            ("music", "11111111-1111-4111-8111-111111111108", false),
        ]
        return rows.compactMap { row in
            Catalog.find(row.0).map { IconItem.from($0, id: row.1, dock: row.2) }
        }
    }
}

@Observable
final class IconStore {
    var items: [IconItem] = [] {
        didSet { persist() }
    }
    var packName: String = "ОБЛИК" {
        didSet { persist() }
    }

    private let itemsKey = "oblik.items"
    private let packKey = "oblik.pack"
    private var ready = false

    init() {
        if let data = UserDefaults.standard.data(forKey: itemsKey),
           let decoded = try? JSONDecoder().decode([IconItem].self, from: data),
           !decoded.isEmpty {
            items = decoded
        } else {
            items = IconItem.seed
        }
        if let name = UserDefaults.standard.string(forKey: packKey), !name.isEmpty {
            packName = String(name.prefix(40))
        }
        ready = true
    }

    func update(_ id: String, _ body: (inout IconItem) -> Void) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        body(&items[index])
    }

    func toggle(_ app: CatalogApp) -> String? {
        if let existing = items.first(where: { $0.catalogId == app.id }) {
            items.removeAll { $0.id == existing.id }
            return nil
        }
        guard items.count < 20 else { return "В одном наборе до 20 иконок." }
        let item = IconItem.from(app)
        items.append(item)
        return nil
    }

    func addCustom(name: String, url: String) -> String? {
        guard IconKit.allowed(url) else { return nil }
        guard items.count < 20 else { return nil }
        let item = IconItem.custom(name: name, url: url)
        items.append(item)
        return item.id
    }

    func remove(_ id: String) {
        items.removeAll { $0.id == id }
    }

    func toggleDock(_ id: String) -> String? {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return nil }
        if !items[index].dock && items.filter(\.dock).count >= 4 {
            return "В доке четыре места."
        }
        items[index].dock.toggle()
        return nil
    }

    func resetExample() {
        items = IconItem.seed
    }

    private func persist() {
        guard ready else { return }
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: itemsKey)
        }
        UserDefaults.standard.set(packName, forKey: packKey)
    }
}
