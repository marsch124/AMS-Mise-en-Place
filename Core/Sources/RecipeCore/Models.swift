import Foundation

// One recipe = one JSON file. Every field is read tolerantly: a missing or new field never stops a file from opening.

extension KeyedDecodingContainer {
    func value<T: Decodable>(_ key: Key, _ fallback: T) -> T {
        (try? decodeIfPresent(T.self, forKey: key)) ?? fallback
    }
}

public enum RecipeStatus: String, Codable, Sendable { case draft, ready }
public enum SourceKind: String, Codable, Sendable { case restaurant, web, photo, manual, shared }   // shared = sent by someone through a recipe link (0.4)

public struct RecipeSource: Codable, Equatable, Sendable {
    public var kind: SourceKind
    public var name: String      // chef, website, book
    public var place: String     // restaurant, shelf
    public var url: String
    public init(kind: SourceKind = .manual, name: String = "", place: String = "", url: String = "") {
        self.kind = kind; self.name = name; self.place = place; self.url = url
    }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        kind = c.value(.kind, .manual); name = c.value(.name, ""); place = c.value(.place, ""); url = c.value(.url, "")
    }
}

public struct Ingredient: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var name: String
    public var amount: Double?
    public var unit: String
    public var note: String
    public init(id: UUID = UUID(), name: String, amount: Double? = nil, unit: String = "", note: String = "") {
        self.id = id; self.name = name; self.amount = amount; self.unit = unit; self.note = note
    }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID()); name = c.value(.name, ""); amount = try? c.decodeIfPresent(Double.self, forKey: .amount)
        unit = c.value(.unit, ""); note = c.value(.note, "")
    }
}

public struct IngredientGroup: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var name: String
    public var items: [Ingredient]
    public init(id: UUID = UUID(), name: String = "", items: [Ingredient] = []) {
        self.id = id; self.name = name; self.items = items
    }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID()); name = c.value(.name, ""); items = c.value(.items, [])
    }
}

public struct Step: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var text: String
    public var timerSeconds: Int?
    public var temperatureC: Int?
    public init(id: UUID = UUID(), text: String, timerSeconds: Int? = nil, temperatureC: Int? = nil) {
        self.id = id; self.text = text; self.timerSeconds = timerSeconds; self.temperatureC = temperatureC
    }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID()); text = c.value(.text, "")
        timerSeconds = try? c.decodeIfPresent(Int.self, forKey: .timerSeconds)
        temperatureC = try? c.decodeIfPresent(Int.self, forKey: .temperatureC)
    }
}

public struct RecipePhoto: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var jpeg: Data
    public var caption: String
    public init(id: UUID = UUID(), jpeg: Data, caption: String = "") {
        self.id = id; self.jpeg = jpeg; self.caption = caption
    }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID()); jpeg = c.value(.jpeg, Data()); caption = c.value(.caption, "")
    }
}

public struct RecipeVideo: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var caption: String
    public init(id: UUID = UUID(), caption: String = "") { self.id = id; self.caption = caption }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID()); caption = c.value(.caption, "")
    }
}

public struct CookedEntry: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var date: Date
    public var note: String
    public init(id: UUID = UUID(), date: Date = Date(), note: String = "") { self.id = id; self.date = date; self.note = note }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID()); date = c.value(.date, Date()); note = c.value(.note, "")
    }
}

public struct Recipe: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var title: String
    public var summary: String
    public var status: RecipeStatus
    public var favourite: Bool
    public var source: RecipeSource
    public var servings: Int
    public var prepMinutes: Int
    public var cookMinutes: Int
    public var ovenC: Int?
    public var ingredients: [IngredientGroup]
    public var steps: [Step]
    public var notes: String          // live notes from the restaurant, or the recipe's own remarks
    public var photos: [RecipePhoto]
    public var eventDate: Date?        // the day of the cooking session, or the day the recipe came to you
    public var cooked: [CookedEntry]   // "Cooked it" log
    public var videos: [RecipeVideo] = []   // clips live as files in <root>/Videos/<id>.mov, not in this file
    public var kind: String = ""            // soup, pasta, fish, meat, greens, baking, sweet, morning; empty = guessed from the title (0.4)
    public var unread: Bool = false         // a recipe someone sent you that you have not opened yet (0.4)
    public var createdAt: Date
    public var updatedAt: Date
    public var removedAt: Date?

    public init(id: UUID = UUID(), title: String = "", summary: String = "", status: RecipeStatus = .ready,
                favourite: Bool = false, source: RecipeSource = RecipeSource(), servings: Int = 4,
                prepMinutes: Int = 0, cookMinutes: Int = 0, ovenC: Int? = nil,
                ingredients: [IngredientGroup] = [], steps: [Step] = [], notes: String = "",
                photos: [RecipePhoto] = [], eventDate: Date? = nil, cooked: [CookedEntry] = [], videos: [RecipeVideo] = [], createdAt: Date = Date(), updatedAt: Date = Date(), removedAt: Date? = nil) {
        self.id = id; self.title = title; self.summary = summary; self.status = status; self.favourite = favourite
        self.source = source; self.servings = servings; self.prepMinutes = prepMinutes; self.cookMinutes = cookMinutes
        self.ovenC = ovenC; self.ingredients = ingredients; self.steps = steps; self.notes = notes; self.photos = photos; self.eventDate = eventDate; self.cooked = cooked; self.videos = videos
        self.createdAt = createdAt; self.updatedAt = updatedAt; self.removedAt = removedAt
    }

    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = c.value(.id, UUID()); title = c.value(.title, ""); summary = c.value(.summary, "")
        status = c.value(.status, .ready); favourite = c.value(.favourite, false); source = c.value(.source, RecipeSource())
        servings = c.value(.servings, 4); prepMinutes = c.value(.prepMinutes, 0); cookMinutes = c.value(.cookMinutes, 0)
        ovenC = try? c.decodeIfPresent(Int.self, forKey: .ovenC)
        ingredients = c.value(.ingredients, []); steps = c.value(.steps, []); notes = c.value(.notes, "")
        photos = c.value(.photos, []); eventDate = try? c.decodeIfPresent(Date.self, forKey: .eventDate); cooked = c.value(.cooked, []); videos = c.value(.videos, []); kind = c.value(.kind, ""); unread = c.value(.unread, false); createdAt = c.value(.createdAt, Date()); updatedAt = c.value(.updatedAt, Date())
        removedAt = try? c.decodeIfPresent(Date.self, forKey: .removedAt)
    }

    public var totalMinutes: Int { prepMinutes + cookMinutes }
    public var heroPhoto: RecipePhoto? { photos.first }
    public var allIngredients: [Ingredient] { ingredients.flatMap(\.items) }
}

public enum RecipeJSON {
    public static let encoder: JSONEncoder = {
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; e.outputFormatting = [.prettyPrinted, .sortedKeys]; return e
    }()
    public static let decoder: JSONDecoder = {
        let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d
    }()
}
