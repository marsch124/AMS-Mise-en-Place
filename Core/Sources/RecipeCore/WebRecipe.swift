import Foundation

// Reading a recipe from a web page for free: most recipe sites put it in the page as schema.org "Recipe" data.

public enum WebRecipe {
    public enum Failure: Error { case noRecipeData }

    /// The recipe found in the page's own data, or nil.
    public static func recipe(fromHTML html: String, url: String) -> Recipe? {
        for json in ldJSONBlocks(html) {
            guard let data = json.data(using: .utf8), let obj = try? JSONSerialization.jsonObject(with: data) else { continue }
            if let node = findRecipeNode(obj) { return build(node, url: url) }
        }
        return nil
    }

    static func ldJSONBlocks(_ html: String) -> [String] {
        guard let re = try? NSRegularExpression(pattern: #"<script[^>]+type\s*=\s*["']application/ld\+json["'][^>]*>(.*?)</script>"#, options: [.dotMatchesLineSeparators, .caseInsensitive]) else { return [] }
        return re.matches(in: html, range: NSRange(html.startIndex..., in: html)).compactMap {
            Range($0.range(at: 1), in: html).map { String(html[$0]).trimmingCharacters(in: .whitespacesAndNewlines) }
        }
    }

    static func isRecipeType(_ t: Any?) -> Bool {
        if let s = t as? String { return s == "Recipe" }
        if let a = t as? [Any] { return a.contains { ($0 as? String) == "Recipe" } }
        return false
    }

    static func findRecipeNode(_ obj: Any) -> [String: Any]? {
        if let d = obj as? [String: Any] {
            if isRecipeType(d["@type"]) { return d }
            if let g = d["@graph"], let r = findRecipeNode(g) { return r }
        } else if let a = obj as? [Any] {
            for x in a { if let r = findRecipeNode(x) { return r } }
        }
        return nil
    }

    static func text(_ v: Any?) -> String {
        if let s = v as? String { return decodeEntities(s).trimmingCharacters(in: .whitespacesAndNewlines) }
        if let a = v as? [Any] { return a.map { text($0) }.first { !$0.isEmpty } ?? "" }
        if let d = v as? [String: Any] { return text(d["text"] ?? d["name"] ?? d["url"]) }
        return ""
    }

    static func build(_ n: [String: Any], url: String) -> Recipe {
        var r = Recipe(title: text(n["name"]), summary: text(n["description"]), status: .ready)
        r.source = RecipeSource(kind: .web, name: URL(string: url)?.host?.replacingOccurrences(of: "www.", with: "") ?? "", url: url)
        r.prepMinutes = minutes(fromISO: text(n["prepTime"]))
        r.cookMinutes = minutes(fromISO: text(n["cookTime"]))
        if r.prepMinutes + r.cookMinutes == 0 { r.cookMinutes = minutes(fromISO: text(n["totalTime"])) }
        r.servings = servings(n["recipeYield"])
        let lines = (n["recipeIngredient"] as? [Any] ?? n["ingredients"] as? [Any] ?? []).map { text($0) }.filter { !$0.isEmpty }
        r.ingredients = [IngredientGroup(items: lines.map(IngredientParser.parse))]
        r.steps = instructions(n["recipeInstructions"]).map { TimeTemp.enriched(Step(text: $0)) }
        r.ovenC = r.steps.compactMap(\.temperatureC).first
        return r
    }

    static func instructions(_ v: Any?) -> [String] {
        if let s = v as? String {
            return s.components(separatedBy: .newlines).map { decodeEntities($0).trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        }
        if let a = v as? [Any] { return a.flatMap { instructions($0) } }
        if let d = v as? [String: Any] {
            if let items = d["itemListElement"] { return instructions(items) }
            let t = text(d["text"] ?? d["name"]); return t.isEmpty ? [] : [t]
        }
        return []
    }

    static func servings(_ v: Any?) -> Int {
        let s: String
        if let i = v as? Int { return max(1, i) }
        if let a = v as? [Any] { s = a.map { "\($0)" }.joined(separator: " ") } else { s = "\(v ?? "")" }
        if let (n, _) = Amounts.leadingNumber(s.trimmingCharacters(in: CharacterSet.decimalDigits.inverted)), n >= 1 { return Int(n) }
        return 4
    }

    /// "PT1H30M" → 90
    public static func minutes(fromISO s: String) -> Int {
        guard s.hasPrefix("P") else { return 0 }
        func part(_ unit: String) -> Int {
            guard let re = try? NSRegularExpression(pattern: #"(\d+)"# + unit), let m = re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)), let r = Range(m.range(at: 1), in: s) else { return 0 }
            return Int(s[r]) ?? 0
        }
        let datePart = s.components(separatedBy: "T").first ?? ""
        let days = datePart.contains("D") ? (Int(datePart.filter(\.isNumber)) ?? 0) : 0
        return days * 1440 + part("H") * 60 + part("M")
    }

    /// Plain readable text of a page — what Claude gets when the page has no recipe data.
    public static func plainText(fromHTML html: String, limit: Int = 24000) -> String {
        var s = html
        for tag in ["script", "style", "noscript", "svg", "header", "footer", "nav"] {
            if let re = try? NSRegularExpression(pattern: "<\(tag)[^>]*>.*?</\(tag)>", options: [.dotMatchesLineSeparators, .caseInsensitive]) {
                s = re.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: " ")
            }
        }
        s = s.replacingOccurrences(of: "<(br|/p|/li|/h[1-6]|/div)[^>]*>", with: "\n", options: [.regularExpression, .caseInsensitive])
        s = s.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
        s = decodeEntities(s)
        let lines = s.components(separatedBy: .newlines).map { $0.split(whereSeparator: { $0 == " " || $0 == "\t" }).joined(separator: " ") }.filter { !$0.isEmpty }
        return String(lines.joined(separator: "\n").prefix(limit))
    }

    static func decodeEntities(_ s: String) -> String {
        var r = s
        for (k, v) in ["&amp;": "&", "&quot;": "\"", "&#39;": "'", "&apos;": "'", "&lt;": "<", "&gt;": ">", "&nbsp;": " ", "&#x27;": "'", "&frac12;": "½", "&frac14;": "¼", "&frac34;": "¾", "&deg;": "°"] {
            r = r.replacingOccurrences(of: k, with: v)
        }
        if let re = try? NSRegularExpression(pattern: "&#(\\d+);") {
            for m in re.matches(in: r, range: NSRange(r.startIndex..., in: r)).reversed() {
                if let rr = Range(m.range(at: 1), in: r), let code = UInt32(r[rr]), let u = Unicode.Scalar(code), let full = Range(m.range, in: r) {
                    r.replaceSubrange(full, with: String(Character(u)))
                }
            }
        }
        return r
    }
}
