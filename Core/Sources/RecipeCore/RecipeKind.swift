import Foundation

// The eight kinds on the front page. A recipe without a chosen kind gets one guessed from its title and ingredients.
public enum RecipeKind {
    public static let known = ["soup", "pasta", "fish", "meat", "greens", "baking", "sweet", "morning"]

    static let words: [(String, [String])] = [
        ("soup", ["soup", "soppa", "broth", "chowder", "bisque", "dal", "stew", "gryta", "ramen", "pho"]),
        ("sweet", ["cake", "crumble", "pie", "tart", "dessert", "mousse", "cookie", "ice cream", "pudding", "kaka", "chocolate", "brownie", "pannacotta"]),
        ("baking", ["bread", "bröd", "bun", "bulle", "focaccia", "loaf", "dough", "pizza", "scone", "sourdough", "baguette"]),
        ("morning", ["breakfast", "porridge", "gröt", "granola", "pancake", "omelette", "omelet", "muesli", "smoothie", "scrambled"]),
        ("pasta", ["pasta", "spaghetti", "pappardelle", "tagliatelle", "penne", "lasagne", "lasagna", "ravioli", "gnocchi", "risotto", "noodle", "linguine", "macaroni", "ragù", "ragu"]),
        ("fish", ["fish", "fisk", "salmon", "lax", "cod", "torsk", "tuna", "shrimp", "prawn", "räkor", "mussel", "herring", "sill", "seafood", "trout", "crab"]),
        ("meat", ["chicken", "kyckling", "beef", "pork", "lamb", "steak", "meatball", "köttbullar", "sausage", "bacon", "duck", "veal", "mince", "cheek", "kött"]),
        ("greens", ["salad", "sallad", "vegetable", "veggie", "vegan", "tofu", "lentil", "bean", "spinach", "broccoli", "mushroom", "aubergine", "halloumi"]),
    ]

    /// The recipe's own kind, or a guess from the title first, then the ingredients; "" when nothing fits.
    public static func of(_ r: Recipe) -> String {
        if known.contains(r.kind) { return r.kind }
        let title = r.title.lowercased()
        for (k, ws) in words where ws.contains(where: { title.contains($0) }) { return k }
        let ing = r.allIngredients.map { $0.name.lowercased() }.joined(separator: " ")
        for (k, ws) in words where ws.contains(where: { ing.contains($0) }) { return k }
        return ""
    }
}
