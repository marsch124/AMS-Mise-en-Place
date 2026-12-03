import SwiftUI
import RecipeCore

@MainActor final class AppModel: ObservableObject {
    @Published var recipes: [Recipe] = []
    @Published var removed: [Recipe] = []
    @Published var usingICloud = false
    @Published var lastError: String?
    private var loadGeneration = 0
    @Published var apiKey: String = KeyVault.read()
    let timers = TimerCenter()
    private(set) var store: RecipeStore
    private var query: NSMetadataQuery?
    private var observers: [NSObjectProtocol] = []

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

    @discardableResult func save(_ r: Recipe) -> Bool {
        do {
            let written = try store.save(r)
            if let i = recipes.firstIndex(where: { $0.id == written.id }) { recipes[i] = written } else { recipes.insert(written, at: 0) }
            recipes.sort { $0.updatedAt > $1.updatedAt }
            return true
        } catch { lastError = "Could not save “\(r.title)”. \(error.localizedDescription)"; return false }
    }
    func remove(_ r: Recipe) {
        do { try store.remove(r); recipes.removeAll { $0.id == r.id }; removed = store.loadRemoved() }
        catch { lastError = "Could not remove “\(r.title)”. It is still in your list." }
    }
    func restore(_ r: Recipe) {
        do { try store.restore(r); reload() } catch { lastError = "Could not restore “\(r.title)”." }
    }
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
