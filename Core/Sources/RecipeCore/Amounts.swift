import Foundation

// Amounts: showing 0.5 as "½", scaling for a new number of servings, and reading "1 1/2 cups flour" lines.

public enum Amounts {
    static let vulgar: [Character: Double] = ["½": 0.5, "¼": 0.25, "¾": 0.75, "⅓": 1.0/3, "⅔": 2.0/3, "⅛": 0.125, "⅜": 0.375, "⅝": 0.625, "⅞": 0.875]
    static let shown: [(Double, String)] = [(0.125, "⅛"), (0.25, "¼"), (1.0/3, "⅓"), (0.375, "⅜"), (0.5, "½"), (0.625, "⅝"), (2.0/3, "⅔"), (0.75, "¾"), (0.875, "⅞")]

    /// 1.5 → "1½", 0.25 → "¼", 200 → "200", 2.37 → "2.4"
    public static func format(_ value: Double) -> String {
        guard value > 0 else { return "0" }
        let whole = Int(value.rounded(.down))
        let frac = value - Double(whole)
        if frac < 0.06 { return String(whole) }
        if frac > 0.94 { return String(whole + 1) }
        if value < 10, let hit = shown.first(where: { abs($0.0 - frac) < 0.04 }) {
            return whole == 0 ? hit.1 : "\(whole)\(hit.1)"
        }
        if value >= 100 { return String(Int(value.rounded())) }
        let r = (value * 10).rounded() / 10
        return r == r.rounded() ? String(Int(r)) : String(r)
    }

    public static func scaled(_ amount: Double?, from: Int, to: Int) -> Double? {
        guard let amount, from > 0, to > 0 else { return amount }
        return amount * Double(to) / Double(from)
    }

    /// Reads a leading number: "1 1/2", "1½", "½", "2-3", "0.5", "1,5". Returns the value and the rest of the line.
    public static func leadingNumber(_ line: String) -> (Double, String)? {
        var s = Substring(line.trimmingCharacters(in: .whitespaces))
        guard let first = s.first, first.isNumber || vulgar[first] != nil else { return nil }
        func readOne() -> Double? {
            var total: Double? = nil
            var digits = ""
            while let ch = s.first, ch.isASCII, ch.isNumber || ch == "." || ch == "," { digits.append(ch == "," ? "." : ch); s.removeFirst() }
            if !digits.isEmpty, let v = Double(digits) {
                total = v
                if s.first == "/", let slash = Optional(s.removeFirst()), slash == "/" {
                    var den = ""
                    while let ch = s.first, ch.isASCII, ch.isNumber { den.append(ch); s.removeFirst() }
                    if let d = Double(den), d != 0 { total = v / d }
                } else if s.first == " ", let after = s.dropFirst().first {
                    // "1 1/2" or "1 ½"
                    let rest = s.dropFirst()
                    if let f = vulgar[after] { total = v + f; s = rest.dropFirst() }
                    else if after.isASCII, after.isNumber {
                        var n = "", t = rest
                        while let ch = t.first, ch.isNumber { n.append(ch); t.removeFirst() }
                        if t.first == "/" { t.removeFirst(); var den = ""; while let ch = t.first, ch.isNumber { den.append(ch); t.removeFirst() }
                            if let nn = Double(n), let dd = Double(den), dd != 0 { total = v + nn / dd; s = t } }
                    }
                }
            }
            if let f = s.first, let fv = vulgar[f] { total = (total ?? 0) + fv; s.removeFirst() }
            return total
        }
        guard var v = readOne() else { return nil }
        // a range "2-3" → the middle is not guessed: the larger number is used
        if s.first == "-" || s.first == "–" {
            let save = s; s.removeFirst()
            if let w = readOne() { v = max(v, w) } else { s = save }
        }
        return (v, String(s).trimmingCharacters(in: .whitespaces))
    }
}

public enum IngredientParser {
    static let units: Set<String> = ["g", "gram", "grams", "kg", "mg", "ml", "cl", "dl", "l", "liter", "litre", "liters", "litres",
        "tsp", "teaspoon", "teaspoons", "tbsp", "tablespoon", "tablespoons", "cup", "cups", "oz", "ounce", "ounces", "lb", "lbs", "pound", "pounds",
        "pinch", "pinches", "dash", "clove", "cloves", "slice", "slices", "bunch", "can", "cans", "stick", "sprig", "sprigs", "handful",
        "msk", "tsk", "krm", "st", "kopp", "port", "el", "tl", "prise", "stk"]

    /// "200 g flour, sifted" → amount 200, unit g, name flour, note sifted
    public static func parse(_ raw: String) -> Ingredient {
        var line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        for bullet in ["•", "-", "*", "–"] where line.hasPrefix(bullet + " ") { line = String(line.dropFirst(2)) }
        guard !line.isEmpty else { return Ingredient(name: "") }
        var amount: Double? = nil
        var rest = line
        if let (v, r) = Amounts.leadingNumber(line) { amount = v; rest = r }
        var unit = ""
        if amount != nil {
            let parts = rest.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: true)
            if let u = parts.first {
                let key = u.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ".,"))
                if units.contains(key) { unit = String(u).trimmingCharacters(in: CharacterSet(charactersIn: ".,")); rest = parts.count > 1 ? String(parts[1]) : "" }
            }
        }
        var note = ""
        if let comma = rest.firstIndex(of: ",") {
            note = String(rest[rest.index(after: comma)...]).trimmingCharacters(in: .whitespaces)
            rest = String(rest[..<comma])
        }
        if rest.hasPrefix("of ") { rest = String(rest.dropFirst(3)) }
        return Ingredient(name: rest.trimmingCharacters(in: .whitespaces), amount: amount, unit: unit, note: note)
    }

    /// Text shown for one ingredient at a chosen number of servings.
    public static func line(_ i: Ingredient, from: Int, to: Int) -> String {
        var parts: [String] = []
        if let a = Amounts.scaled(i.amount, from: from, to: to) { parts.append(Amounts.format(a)) }
        if !i.unit.isEmpty { parts.append(i.unit) }
        parts.append(i.name)
        var s = parts.joined(separator: " ")
        if !i.note.isEmpty { s += ", " + i.note }
        return s
    }

    /// The text an editor shows: one line per ingredient, groups introduced by "# Name".
    public static func editorText(_ groups: [IngredientGroup]) -> String {
        groups.map { g in
            (g.name.isEmpty ? [] : ["# " + g.name]) + g.items.map { line($0, from: 1, to: 1) }
        }.flatMap { $0 }.joined(separator: "\n")
    }

    public static func groups(fromEditorText text: String) -> [IngredientGroup] {
        var result: [IngredientGroup] = []
        var current = IngredientGroup()
        for raw in text.components(separatedBy: .newlines) {
            let l = raw.trimmingCharacters(in: .whitespaces)
            if l.isEmpty { continue }
            if l.hasPrefix("#") {
                if !current.items.isEmpty || !current.name.isEmpty { result.append(current) }
                current = IngredientGroup(name: l.drop(while: { $0 == "#" }).trimmingCharacters(in: .whitespaces))
            } else { current.items.append(parse(l)) }
        }
        if !current.items.isEmpty || !current.name.isEmpty { result.append(current) }
        return result
    }
}
