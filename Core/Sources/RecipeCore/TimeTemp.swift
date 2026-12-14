import Foundation

// Finds the time and the temperature inside a step's words, so a step gets a timer chip and a °C chip by itself.

public enum TimeTemp {
    /// Times and temperatures to pick out in a step's words (yellow, tappable). 0.5.1: ICU needs \x{00A0}, not \u{00A0} —
    /// the wrong form made the pattern invalid and no time was yellow or tappable in 0.4–0.5.
    public static let highlightRegex = try? NSRegularExpression(
        pattern: #"\d+(?:[.,]\d+)?[\s\x{00A0}]*(?:h|hr|hrs|hour|hours|min|mins|minute|minutes|s|sec|secs|seconds)\b|\d{2,3}\s*°\s*[CF]?"#,
        options: .caseInsensitive)

    /// "bake 20 min" → 1200, "simmer 1 h 30 min" → 5400, "rest for 2 hours" → 7200, nil when no time.
    public static func seconds(in text: String) -> Int? {
        let t = text.lowercased()
        var total = 0
        let patterns: [(String, Int)] = [
            (#"(\d+(?:[.,]\d+)?)\s*(?:h|hr|hrs|hour|hours|tim|timme|timmar)\b"#, 3600),
            (#"(\d+(?:[.,]\d+)?)\s*(?:min|mins|minute|minutes|minuter)\b"#, 60),
            (#"(\d+(?:[.,]\d+)?)\s*(?:s|sec|secs|second|seconds|sek)\b"#, 1),
        ]
        for (p, mult) in patterns {
            guard let re = try? NSRegularExpression(pattern: p) else { continue }
            for m in re.matches(in: t, range: NSRange(t.startIndex..., in: t)) {
                if let r = Range(m.range(at: 1), in: t), let v = Double(t[r].replacingOccurrences(of: ",", with: ".")) {
                    total += Int((v * Double(mult)).rounded())
                }
            }
        }
        return total > 0 ? total : nil
    }

    /// "oven at 180°C" → 180, "350 °F" → 177, "180 degrees" → 180.
    public static func celsius(in text: String) -> Int? {
        let t = text.lowercased()
        let fahr = try? NSRegularExpression(pattern: #"(\d{3})\s*°?\s*f\b"#)
        if let m = fahr?.firstMatch(in: t, range: NSRange(t.startIndex..., in: t)), let r = Range(m.range(at: 1), in: t), let f = Double(t[r]) {
            return Int(((f - 32) * 5 / 9 / 5).rounded() * 5)
        }
        let cel = try? NSRegularExpression(pattern: #"(\d{2,3})\s*(?:°\s*c|º\s*c|°|degrees|grader|c\b)"#)
        if let m = cel?.firstMatch(in: t, range: NSRange(t.startIndex..., in: t)), let r = Range(m.range(at: 1), in: t), let c = Int(t[r]), (40...300).contains(c) { return c }
        return nil
    }

    /// "1 h 30 min", "45 min", "20 s"
    public static func clock(_ seconds: Int) -> String {
        if seconds >= 3600 {
            let h = seconds / 3600, m = (seconds % 3600) / 60
            return m == 0 ? "\(h) h" : "\(h) h \(m) min"
        }
        if seconds >= 60 { return "\(seconds / 60) min" + (seconds % 60 == 0 ? "" : " \(seconds % 60) s") }
        return "\(seconds) s"
    }

    /// "12:05" countdown
    public static func countdown(_ seconds: Int) -> String {
        let s = max(0, seconds)
        if s >= 3600 { return String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60) }
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    /// Fills in the timer and temperature of a step that has none, from its words.
    public static func enriched(_ step: Step) -> Step {
        var s = step
        if s.timerSeconds == nil { s.timerSeconds = seconds(in: s.text) }
        if s.temperatureC == nil { s.temperatureC = celsius(in: s.text) }
        return s
    }
}

public enum StepText {
    /// One step per line; leading "1." or "Step 2:" numbers are dropped.
    public static func steps(fromEditorText text: String) -> [Step] {
        text.components(separatedBy: .newlines).compactMap { raw in
            var l = raw.trimmingCharacters(in: .whitespaces)
            if l.isEmpty { return nil }
            if let re = try? NSRegularExpression(pattern: #"^(?:step\s*)?\d+\s*[.):]\s*"#, options: .caseInsensitive),
               let m = re.firstMatch(in: l, range: NSRange(l.startIndex..., in: l)), let r = Range(m.range, in: l) { l.removeSubrange(r) }
            return l.isEmpty ? nil : TimeTemp.enriched(Step(text: l))
        }
    }
    public static func editorText(_ steps: [Step]) -> String { steps.map(\.text).joined(separator: "\n") }
}
