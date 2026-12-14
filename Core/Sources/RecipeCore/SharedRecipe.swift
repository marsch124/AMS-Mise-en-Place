import Foundation
import Compression

// A recipe typed on a web page travels inside a link's fragment:
// compact JSON (UTF-8) → raw DEFLATE → base64url without padding. The app turns it back into a Recipe.

public enum RecipeLinkError: Error, Equatable, LocalizedError {
    case damaged, newerVersion, tooLarge
    public var errorDescription: String? {
        switch self {
        case .damaged: return "This recipe link is damaged or cut short."
        case .newerVersion: return "This recipe was made by a newer version. Update Mise en Place."
        case .tooLarge: return "This recipe link is too large to open."
        }
    }
}

public struct SharedRecipe: Codable, Equatable {
    public var version: Int
    public var title: String
    public var from: String
    public var servings: Int?
    public var prepMinutes: Int?
    public var cookMinutes: Int?
    public var ovenC: Int?
    public var kind: String?
    public var ingredients: [String]
    public var steps: [String]
    public var note: String
    public var summary: String
    public var to: String          // who it is for (0.5, "w")
    public var photo: Data?        // one small JPEG of the dish (0.5, "ph", base64)

    enum CodingKeys: String, CodingKey {
        case version = "v", title = "t", from = "f", servings = "s", prepMinutes = "p", cookMinutes = "c", ovenC = "o"
        case kind = "k", ingredients = "i", steps = "st", note = "n", summary = "d", to = "w", photo = "ph"
    }

    public init(version: Int = 1, title: String, from: String = "", servings: Int? = nil, prepMinutes: Int? = nil,
                cookMinutes: Int? = nil, ovenC: Int? = nil, kind: String? = nil, ingredients: [String] = [],
                steps: [String] = [], note: String = "", summary: String = "", to: String = "", photo: Data? = nil) {
        self.version = version; self.title = title; self.from = from; self.servings = servings
        self.prepMinutes = prepMinutes; self.cookMinutes = cookMinutes; self.ovenC = ovenC; self.kind = kind
        self.ingredients = ingredients; self.steps = steps; self.note = note; self.summary = summary
        self.to = to; self.photo = photo
    }

    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        version = c.value(.version, 1)
        title = try c.decode(String.self, forKey: .title)
        from = c.value(.from, ""); servings = try? c.decodeIfPresent(Int.self, forKey: .servings)
        prepMinutes = try? c.decodeIfPresent(Int.self, forKey: .prepMinutes)
        cookMinutes = try? c.decodeIfPresent(Int.self, forKey: .cookMinutes)
        ovenC = try? c.decodeIfPresent(Int.self, forKey: .ovenC)
        kind = try? c.decodeIfPresent(String.self, forKey: .kind)
        ingredients = c.value(.ingredients, []); steps = c.value(.steps, [])
        note = c.value(.note, ""); summary = c.value(.summary, "")
        to = c.value(.to, "")
        // Only a real JPEG of sensible size is kept; anything else is quietly left out, the recipe still opens.
        if let d = try? c.decodeIfPresent(Data.self, forKey: .photo), d.count <= RecipeLink.maxPhotoBytes,
           d.starts(with: [0xFF, 0xD8, 0xFF]) { photo = d } else { photo = nil }
    }

    public func encode(to e: Encoder) throws {
        var c = e.container(keyedBy: CodingKeys.self)
        try c.encode(version, forKey: .version); try c.encode(title, forKey: .title)
        if !from.isEmpty { try c.encode(from, forKey: .from) }
        try c.encodeIfPresent(servings, forKey: .servings); try c.encodeIfPresent(prepMinutes, forKey: .prepMinutes)
        try c.encodeIfPresent(cookMinutes, forKey: .cookMinutes); try c.encodeIfPresent(ovenC, forKey: .ovenC)
        try c.encodeIfPresent(kind, forKey: .kind)
        if !ingredients.isEmpty { try c.encode(ingredients, forKey: .ingredients) }
        if !steps.isEmpty { try c.encode(steps, forKey: .steps) }
        if !note.isEmpty { try c.encode(note, forKey: .note) }
        if !summary.isEmpty { try c.encode(summary, forKey: .summary) }
        if !to.isEmpty { try c.encode(to, forKey: .to) }
        try c.encodeIfPresent(photo, forKey: .photo)
    }
}

public enum RecipeLink {
    static let maxDecompressed = 400 * 1024
    public static let maxPhotoBytes = 150 * 1024
    static let currentVersion = 1

    /// Payload only (no URL around it).
    public static func encode(_ s: SharedRecipe) throws -> String {
        let json = try JSONEncoder().encode(s)
        let packed = try deflate(json)
        return packed.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    /// Accepts a URL string, a fragment ("#r=…" / "r=…") or a bare payload.
    public static func decode(_ text: String) throws -> SharedRecipe {
        let payload = extractPayload(text)
        guard !payload.isEmpty else { throw RecipeLinkError.damaged }
        var b64 = payload.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while b64.count % 4 != 0 { b64 += "=" }
        guard let packed = Data(base64Encoded: b64) else { throw RecipeLinkError.damaged }
        let json = try inflate(packed)
        // Read the version first so a newer format gives the right message even if other fields changed shape.
        if let obj = try? JSONSerialization.jsonObject(with: json) as? [String: Any],
           let v = obj["v"] as? Int, v > currentVersion { throw RecipeLinkError.newerVersion }
        guard let s = try? JSONDecoder().decode(SharedRecipe.self, from: json) else { throw RecipeLinkError.damaged }
        if s.version > currentVersion { throw RecipeLinkError.newerVersion }
        return s
    }

    public static func payload(in url: URL) -> String? {
        guard let frag = url.fragment, !frag.isEmpty else { return nil }
        let p = extractPayload("#" + frag)
        return p.isEmpty ? nil : p
    }

    static func extractPayload(_ text: String) -> String {
        var t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let hash = t.firstIndex(of: "#") { t = String(t[t.index(after: hash)...]) }
        else if t.contains("://") { return "" }
        if t.hasPrefix("r=") { t = String(t.dropFirst(2)) }
        else if let r = t.range(of: "&r=") { t = String(t[r.upperBound...]) }
        if let amp = t.firstIndex(of: "&") { t = String(t[..<amp]) }
        return t
    }

    // MARK: raw DEFLATE (COMPRESSION_ZLIB is raw deflate, as in JS CompressionStream('deflate-raw'))

    static func deflate(_ data: Data) throws -> Data {
        let cap = data.count + 1024
        var out = [UInt8](repeating: 0, count: cap)
        let n = data.withUnsafeBytes { src -> Int in
            guard let base = src.bindMemory(to: UInt8.self).baseAddress else { return 0 }
            return compression_encode_buffer(&out, cap, base, data.count, nil, COMPRESSION_ZLIB)
        }
        guard n > 0 else { throw RecipeLinkError.damaged }
        return Data(out[0..<n])
    }

    static func inflate(_ data: Data) throws -> Data {
        guard !data.isEmpty else { throw RecipeLinkError.damaged }
        let cap = maxDecompressed + 1
        var out = [UInt8](repeating: 0, count: cap)
        let n = data.withUnsafeBytes { src -> Int in
            guard let base = src.bindMemory(to: UInt8.self).baseAddress else { return 0 }
            return compression_decode_buffer(&out, cap, base, data.count, nil, COMPRESSION_ZLIB)
        }
        guard n > 0 else { throw RecipeLinkError.damaged }
        if n > maxDecompressed { throw RecipeLinkError.tooLarge }
        return Data(out[0..<n])
    }
}

extension SharedRecipe {
    public func recipe(now: Date = Date()) -> Recipe {
        let items = ingredients.map { IngredientParser.parse($0) }.filter { !$0.name.isEmpty }
        let groups = items.isEmpty ? [] : [IngredientGroup(name: "", items: items)]
        let st = steps.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
            .map { TimeTemp.enriched(Step(text: $0)) }
        var r = Recipe(title: title, summary: summary, status: .ready,
                      source: RecipeSource(kind: .shared, name: from),
                      servings: servings ?? 4, prepMinutes: prepMinutes ?? 0, cookMinutes: cookMinutes ?? 0,
                      ovenC: ovenC ?? st.compactMap(\.temperatureC).first,
                      ingredients: groups, steps: st, notes: note,
                      photos: photo.map { [RecipePhoto(jpeg: $0, caption: from.isEmpty ? "" : "Photo from \(from)")] } ?? [],
                      eventDate: now, createdAt: now, updatedAt: now)
        r.kind = RecipeKind.known.contains(kind ?? "") ? (kind ?? "") : ""
        r.unread = true
        return r
    }

    public init(_ r: Recipe, from: String) {
        let lines = r.ingredients.flatMap { $0.items }.map { IngredientParser.line($0, from: r.servings, to: r.servings) }
        self.init(version: 1, title: r.title, from: from, servings: r.servings,
                  prepMinutes: r.prepMinutes > 0 ? r.prepMinutes : nil, cookMinutes: r.cookMinutes > 0 ? r.cookMinutes : nil,
                  ovenC: r.ovenC, kind: r.kind.isEmpty ? nil : r.kind, ingredients: lines, steps: r.steps.map(\.text), note: r.notes, summary: r.summary)
    }
}
