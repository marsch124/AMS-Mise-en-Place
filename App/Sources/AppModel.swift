import SwiftUI
import RecipeCore

@MainActor final class AppModel: ObservableObject {
    @Published var recipes: [Recipe] = []
    @Published var removed: [Recipe] = []
    @Published var usingICloud = false
    @Published var lastError: String?
    @Published var incoming: Recipe?          // a recipe that arrived by link, waiting for Save (0.4)
    @Published var openRecipe: UUID?          // the front page opens this recipe when set
    private var loadGeneration = 0
    @Published var apiKey: String = KeyVault.read()
    let timers = TimerCenter()
    private(set) var store: RecipeStore
    private var query: NSMetadataQuery?
    private var observers: [NSObjectProtocol] = []

    static let isDemo = CommandLine.arguments.contains("-demo")
    static let iCloudID = "iCloud.com.schabbauer.AMSMiseEnPlace"

    init(root: URL? = nil) {
        let demo = CommandLine.arguments.contains("-demo")
        let local = root ?? (demo ? FileManager.default.temporaryDirectory.appendingPathComponent("MiseEnPlaceDemo", isDirectory: true)
                                  : FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("AMS Mise en Place", isDirectory: true))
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
        let known = newStore.knownIDs()
        for r in store.loadAll() where !known.contains(r.id) { try? newStore.saveExact(r) }
        _ = local
        store = newStore; usingICloud = true
        reload(); watch()
        // Files that were still in iCloud only are asked for; look again a little later.
        for delay in [2.0, 6.0, 15.0] { Task { try? await Task.sleep(nanoseconds: UInt64(delay * 1e9)); reload() } }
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

    /// Reads the files away from the screen, then keeps for each recipe the NEWER of what is shown and what is on disk.
    func reload() {
        loadGeneration += 1
        let gen = loadGeneration, st = store
        Task.detached {
            let all = st.loadAll(), gone = st.loadRemoved()
            await MainActor.run {
                guard gen == self.loadGeneration else { return }
                let current = Dictionary(uniqueKeysWithValues: self.recipes.map { ($0.id, $0) })
                self.recipes = all.map { d in (current[d.id].map { $0.updatedAt > d.updatedAt ? $0 : d }) ?? d }
                    .sorted { $0.updatedAt > $1.updatedAt }
                self.removed = gone
            }
        }
    }

    @discardableResult func save(_ r: Recipe) -> Bool { saved(r) != nil }

    /// Saves and returns what was written (with its new time stamp), or nil when it failed.
    @discardableResult func saved(_ r: Recipe) -> Recipe? {
        do {
            let written = try store.save(r)
            if let i = recipes.firstIndex(where: { $0.id == written.id }) { recipes[i] = written } else { recipes.insert(written, at: 0) }
            recipes.sort { $0.updatedAt > $1.updatedAt }
            return written
        } catch { lastError = "Could not save “\(r.title)”. \(error.localizedDescription)"; return nil }
    }
    func remove(_ r: Recipe) {
        do { try store.remove(r); recipes.removeAll { $0.id == r.id }; removed = store.loadRemoved() }
        catch { lastError = "Could not remove “\(r.title)”. It is still in your list." }
    }
    func restore(_ r: Recipe) {
        do { try store.restore(r); reload() } catch { lastError = "Could not restore “\(r.title)”." }
    }
    func deleteForever(_ r: Recipe) { store.deleteForever(r); removed.removeAll { $0.id == r.id } }
    /// Picture-taking with invented recipes only (-demo): -link <url> opens a recipe link, -open <title> opens a recipe,
    /// -cook also starts cooking at -step <n>.
    var demoCook = false
    var demoStep = 0
    func demoShot() {
        guard Self.isDemo else { return }
        let a = CommandLine.arguments
        func arg(_ k: String) -> String? { a.firstIndex(of: k).flatMap { a.indices.contains($0 + 1) ? a[$0 + 1] : nil } }
        demoCook = a.contains("-cook"); demoStep = Int(arg("-step") ?? "") ?? 0
        Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            if let l = arg("-link"), let u = URL(string: l) { handle(url: u) }
            if let t = arg("-open"), let r = recipes.first(where: { $0.title == t }) { openRecipe = r.id }
        }
    }

    /// A recipe link was opened (from Messages or the web page): read it and show it for Save.
    func handle(url: URL) {
        guard RecipeLink.payload(in: url) != nil || url.absoluteString.contains("r=") else { return }
        do { incoming = try RecipeLink.decode(url.absoluteString).recipe() }
        catch { lastError = (error as? LocalizedError)?.errorDescription ?? "This recipe link could not be read." }
    }
    /// Save of the arrival sheet: the recipe joins the book (still marked New) and opens.
    func keepIncoming(_ r: Recipe) {
        if save(r) { incoming = nil; openRecipe = r.id }
    }

    /// The address of the web page someone uses to send you a recipe.
    static let pageURL = "https://marsch124.github.io/AMS-Mise-en-Place/"
    static func senderPage(me: String, sender: String) -> URL {
        var c = URLComponents(string: pageURL)!
        var q: [URLQueryItem] = []
        let me = me.trimmingCharacters(in: .whitespaces), sender = sender.trimmingCharacters(in: .whitespaces)
        if !me.isEmpty { q.append(URLQueryItem(name: "to", value: me)) }
        if !sender.isEmpty { q.append(URLQueryItem(name: "from", value: sender)) }
        c.queryItems = q.isEmpty ? nil : q
        return c.url!
    }

    func setKey(_ k: String) { apiKey = k; KeyVault.write(k) }
    var hasKey: Bool { !apiKey.trimmingCharacters(in: .whitespaces).isEmpty }

    /// Invented sample recipes for screenshots and tests (started with the argument -demo).
    static func seedDemo(_ store: RecipeStore) {
        guard store.loadAll().isEmpty else { return }
        let day: (Int) -> Date = { Date().addingTimeInterval(Double(-$0) * 86400) }
        var r = Recipe(title: "Slow-braised beef cheek ragù", summary: "Rich, glossy sauce for fresh pappardelle.", favourite: true,
                       source: RecipeSource(kind: .restaurant, name: "Chef Marta", place: "Trattoria Verde"), servings: 4, prepMinutes: 30, cookMinutes: 210, ovenC: 160)
        r.ingredients = IngredientParser.groups(fromEditorText: "# Ragù\n800 g beef cheek\n2 onions, finely diced\n2 carrots\n400 ml red wine\n1 tbsp tomato paste\n# To serve\n300 g pappardelle\nParmesan")
        r.steps = StepText.steps(fromEditorText: "Season the beef and sear it hard in a heavy pot.\nSoften the onions and carrots 10 min, add the tomato paste.\nPour in the wine, reduce by half, add the beef.\nCover and braise in the oven at 160°C for 3 hours.\nShred the meat, toss with pappardelle and finish with Parmesan.")
        r.notes = "Chef's tip: a strip of orange peel in the pot lifts the sauce."
        r.cooked = [CookedEntry(date: day(30), note: ""), CookedEntry(date: day(12), note: "Less wine next time")]
        try? store.save(r)
        func shared(_ t: String, _ k: String, _ mins: Int, _ ing: [String], _ st: [String], _ tip: String, _ ago: Int, unread: Bool, cooked: Bool = false) {
            var x = SharedRecipe(title: t, from: "Sam", servings: 2, cookMinutes: mins, kind: k, ingredients: ing, steps: st, note: tip).recipe(now: day(ago))
            x.unread = unread
            if cooked { x.cooked = [CookedEntry(date: Date(), note: "")] }
            try? store.save(x)
        }
        shared("Salmon in the oven", "fish", 30, ["2 salmon fillets", "1 lemon", "2 tbsp olive oil", "Dill"], ["Heat the oven to 200 °C.", "Lay the salmon on a tray, lemon slices on top.", "Bake for 15 min."], "Take it out while the middle is still a bit glossy.", 3, unread: true)
        shared("Tomato soup, the quick one", "soup", 25, ["1 onion", "2 cans tomatoes", "5 dl stock", "1 dl cream"], ["Soften the onion 5 min.", "Add tomatoes and stock, simmer for 15 min.", "Blend and stir in the cream."], "A spoon of sugar if the tomatoes are sour.", 2, unread: true)
        shared("Lemon chicken with rice", "meat", 45, ["400 g chicken thighs", "2 dl rice", "4 dl chicken stock", "1 lemon, juice and peel", "2 garlic cloves"],
               ["Heat the oven to 200 °C. Brown the chicken in the pan, skin down.", "Take the chicken out. Fry the garlic for 1 min.", "Pour in the stock, squeeze in the lemon, put the lid on and simmer for 18 min.", "Put the chicken on the rice and bake for 20 min.", "Rest 5 min before serving."],
               "Don't lift the lid while the rice cooks. And taste before you salt!", 1, unread: false, cooked: true)
        var p = Recipe(title: "Pasta with browned butter", favourite: true, source: RecipeSource(kind: .web, name: "A food blog"), servings: 2, prepMinutes: 5, cookMinutes: 15)
        p.ingredients = IngredientParser.groups(fromEditorText: "200 g spaghetti\n50 g butter\nSage leaves\nParmesan")
        p.steps = StepText.steps(fromEditorText: "Cook the pasta 9 min.\nBrown the butter with the sage.\nToss and finish with Parmesan.")
        p.cooked = [CookedEntry(date: day(40)), CookedEntry(date: day(25)), CookedEntry(date: day(18)), CookedEntry(date: day(5))]
        try? store.save(p)
        try? store.save(Recipe(title: "Rhubarb crumble", status: .ready, servings: 6, prepMinutes: 20, cookMinutes: 40))
        try? store.save(Recipe(title: "Sourdough loaf", status: .ready, servings: 8, prepMinutes: 30, cookMinutes: 45))
        try? store.save(Recipe(title: "Overnight porridge", status: .ready, servings: 2, prepMinutes: 5))
        try? store.save(Recipe(title: "Halloumi salad", status: .ready, servings: 2, prepMinutes: 15))
        try? store.save(Recipe(title: "Cooking evening: fresh pasta", status: .draft, source: RecipeSource(kind: .restaurant, name: "Chef Marta"), notes: "Ingredient: 00 flour 300 g\nIngredient: 3 eggs\nStep: knead 10 min, rest 30 min"))
    }

    static var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0"
        return "\(v) (\(b))"
    }
}
