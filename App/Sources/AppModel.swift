import SwiftUI
import RecipeCore

@MainActor final class AppModel: ObservableObject {
    @Published var recipes: [Recipe] = []
    @Published var removed: [Recipe] = []
    @Published var usingICloud = false
    @Published var apiKey: String = KeyVault.read()
    let timers = TimerCenter()
    private(set) var store: RecipeStore
    private var query: NSMetadataQuery?
    private var observers: [NSObjectProtocol] = []

    static let iCloudID = "iCloud.com.schabbauer.AMSMiseEnPlace"

    init(root: URL? = nil) {
        let local = root ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("AMS Mise en Place", isDirectory: true)
        store = RecipeStore(root: local)
        if CommandLine.arguments.contains("-demo") { Self.seedDemo(store) }
        reload()
        if root == nil, !CommandLine.arguments.contains("-demo") { Task { await connectICloud() } }
    }

    /// Looks for the app's iCloud Drive folder; when there is one, recipes live there and sync between devices.
    func connectICloud() async {
        let url: URL? = await Task.detached { FileManager.default.url(forUbiquityContainerIdentifier: AppModel.iCloudID) }.value
        guard let url else { return }
        let docs = url.appendingPathComponent("Documents", isDirectory: true)
        let local = store.root
        let newStore = RecipeStore(root: docs)
        // Recipes made before iCloud was on are copied across once (a file already there is kept).
        for r in store.loadAll() where !newStore.loadAll().contains(where: { $0.id == r.id }) { try? newStore.save(r) }
        _ = local
        store = newStore; usingICloud = true
        reload(); watch()
    }

    private func watch() {
        let q = NSMetadataQuery()
        q.searchScopes = [NSMetadataQueryUbiquitousDocumentsScope]
        q.predicate = NSPredicate(format: "%K LIKE '*.json'", NSMetadataItemFSNameKey)
        for name in [NSNotification.Name.NSMetadataQueryDidFinishGathering, .NSMetadataQueryDidUpdate] {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: q, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.reload() }
            })
        }
        q.start(); query = q
    }

    func reload() {
        recipes = store.loadAll(); removed = store.loadRemoved()
    }

    func save(_ r: Recipe) {
        try? store.save(r)
        var x = r; x.updatedAt = Date()
        if let i = recipes.firstIndex(where: { $0.id == r.id }) { recipes[i] = x } else { recipes.insert(x, at: 0) }
        recipes.sort { $0.updatedAt > $1.updatedAt }
    }
    func remove(_ r: Recipe) { try? store.remove(r); recipes.removeAll { $0.id == r.id }; removed = store.loadRemoved() }
    func restore(_ r: Recipe) { try? store.restore(r); reload() }
    func deleteForever(_ r: Recipe) { store.deleteForever(r); removed.removeAll { $0.id == r.id } }
    func setKey(_ k: String) { apiKey = k; KeyVault.write(k) }
    var hasKey: Bool { !apiKey.trimmingCharacters(in: .whitespaces).isEmpty }

    /// Invented sample recipes for screenshots and tests (started with the argument -demo).
    static func seedDemo(_ store: RecipeStore) {
        guard store.loadAll().isEmpty else { return }
        var r = Recipe(title: "Slow-braised beef cheek ragù", summary: "Rich, glossy sauce for fresh pappardelle.", favourite: true,
                       source: RecipeSource(kind: .restaurant, name: "Chef Marta", place: "Trattoria Verde"), servings: 4, prepMinutes: 30, cookMinutes: 210, ovenC: 160)
        r.ingredients = IngredientParser.groups(fromEditorText: "# Ragù\n800 g beef cheek\n2 onions, finely diced\n2 carrots\n400 ml red wine\n1 tbsp tomato paste\n# To serve\n300 g pappardelle\nParmesan")
        r.steps = StepText.steps(fromEditorText: "Season the beef and sear it hard in a heavy pot.\nSoften the onions and carrots 10 min, add the tomato paste.\nPour in the wine, reduce by half, add the beef.\nCover and braise in the oven at 160°C for 3 hours.\nShred the meat, toss with pappardelle and finish with Parmesan.")
        r.notes = "Chef's tip: a strip of orange peel in the pot lifts the sauce."
        try? store.save(r)
        try? store.save(Recipe(title: "Rhubarb crumble", status: .ready, servings: 6, prepMinutes: 20, cookMinutes: 40))
        try? store.save(Recipe(title: "Cooking evening: fresh pasta", status: .draft, source: RecipeSource(kind: .restaurant, name: "Chef Marta"), notes: "Ingredient: 00 flour 300 g\nIngredient: 3 eggs\nStep: knead 10 min, rest 30 min"))
    }

    static var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0"
        return "\(v) (\(b))"
    }
}
