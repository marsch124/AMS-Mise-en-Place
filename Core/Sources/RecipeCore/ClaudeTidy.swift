import Foundation

// "Make recipe": notes, a page's text or a photo go to Claude, which answers through ONE forced tool call (save_recipe),
// so the answer is always the same shape. Building the request and reading the answer are plain functions (tested).

public enum ClaudeTidy {
    public static let model = "claude-sonnet-5-5"
    public static let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!

    public enum Failure: Error, LocalizedError {
        case noKey, http(Int, String), noAnswer
        public var errorDescription: String? {
            switch self {
            case .noKey: return "Add your Anthropic key in Settings first."
            case .http(let code, let msg): return code == 401 ? "Claude did not accept the key. Check it in Settings." : "Claude answered with an error (\(code)). \(msg)"
            case .noAnswer: return "Claude did not return a recipe. Try again."
            }
        }
    }

    static let system = """
    You turn rough cooking notes, page text or photos of recipes into one clean recipe. Rules: keep the cook's own words and quantities; \
    never invent an amount, time or temperature that is not in the material (leave it out instead); temperatures in °C (convert °F); \
    ingredient amounts as plain numbers with a unit (g, ml, tsp, tbsp, piece…); one short step per cooking action in the right order; \
    put the time of a step in timerMinutes only when the material names it. Write in the language of the material. \
    Put anything useful that does not fit (tips, chef remarks, wine) into notes.
    """

    static var schema: [String: Any] {
        let str: [String: Any] = ["type": "string"]
        let num: [String: Any] = ["type": "number"]
        return [
            "type": "object",
            "properties": [
                "title": str, "summary": str, "servings": num, "prepMinutes": num, "cookMinutes": num, "ovenC": num, "notes": str,
                "ingredientGroups": ["type": "array", "items": ["type": "object", "properties": [
                    "name": str,
                    "items": ["type": "array", "items": ["type": "object", "properties": ["name": str, "amount": num, "unit": str, "note": str], "required": ["name"]]],
                ], "required": ["items"]]],
                "steps": ["type": "array", "items": ["type": "object", "properties": ["text": str, "timerMinutes": num, "temperatureC": num], "required": ["text"]]],
            ],
            "required": ["title", "ingredientGroups", "steps"],
        ]
    }

    /// The JSON body for the request. `images` are JPEG data.
    public static func requestBody(text: String, images: [Data]) throws -> Data {
        var content: [[String: Any]] = images.map {
            ["type": "image", "source": ["type": "base64", "media_type": "image/jpeg", "data": $0.base64EncodedString()]]
        }
        content.append(["type": "text", "text": text.isEmpty ? "Read the recipe in the picture(s)." : text])
        let body: [String: Any] = [
            "model": model, "max_tokens": 4096, "system": system,
            "tools": [["name": "save_recipe", "description": "Save the finished recipe.", "input_schema": schema]],
            "tool_choice": ["type": "tool", "name": "save_recipe"],
            "messages": [["role": "user", "content": content]],
        ]
        return try JSONSerialization.data(withJSONObject: body)
    }

    /// Reads Claude's answer into a recipe (a draft the cook checks before saving).
    public static func recipe(fromResponse data: Data, source: RecipeSource, notes: String = "") throws -> Recipe {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = root["content"] as? [[String: Any]],
              let tool = content.first(where: { ($0["type"] as? String) == "tool_use" }),
              let input = tool["input"] as? [String: Any] else { throw Failure.noAnswer }
        func int(_ v: Any?) -> Int? { (v as? NSNumber)?.intValue }
        var r = Recipe(title: (input["title"] as? String) ?? "", summary: (input["summary"] as? String) ?? "", status: .ready)
        r.source = source
        r.servings = max(1, int(input["servings"]) ?? 4)
        r.prepMinutes = int(input["prepMinutes"]) ?? 0
        r.cookMinutes = int(input["cookMinutes"]) ?? 0
        r.ovenC = int(input["ovenC"])
        let extra = (input["notes"] as? String) ?? ""
        r.notes = [extra, notes].filter { !$0.isEmpty }.joined(separator: "\n\n")
        for g in (input["ingredientGroups"] as? [[String: Any]]) ?? [] {
            let items = ((g["items"] as? [[String: Any]]) ?? []).map {
                Ingredient(name: ($0["name"] as? String) ?? "", amount: ($0["amount"] as? NSNumber)?.doubleValue,
                           unit: ($0["unit"] as? String) ?? "", note: ($0["note"] as? String) ?? "")
            }
            r.ingredients.append(IngredientGroup(name: (g["name"] as? String) ?? "", items: items))
        }
        r.steps = ((input["steps"] as? [[String: Any]]) ?? []).map {
            var s = Step(text: ($0["text"] as? String) ?? "", timerSeconds: int($0["timerMinutes"]).map { $0 * 60 }, temperatureC: int($0["temperatureC"]))
            s = TimeTemp.enriched(s); return s
        }
        if r.ovenC == nil { r.ovenC = r.steps.compactMap(\.temperatureC).first }
        guard !r.title.isEmpty || !r.steps.isEmpty else { throw Failure.noAnswer }
        return r
    }

    public static func run(text: String, images: [Data], key: String, source: RecipeSource, notes: String = "") async throws -> Recipe {
        guard !key.trimmingCharacters(in: .whitespaces).isEmpty else { throw Failure.noKey }
        var req = URLRequest(url: endpoint, timeoutInterval: 120)
        req.httpMethod = "POST"
        req.setValue(key.trimmingCharacters(in: .whitespacesAndNewlines), forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        req.httpBody = try requestBody(text: text, images: images)
        let (data, resp) = try await URLSession.shared.data(for: req)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else {
            let msg = ((try? JSONSerialization.jsonObject(with: data)) as? [String: Any]).flatMap { ($0["error"] as? [String: Any])?["message"] as? String } ?? ""
            throw Failure.http(code, msg)
        }
        return try recipe(fromResponse: data, source: source, notes: notes)
    }
}
