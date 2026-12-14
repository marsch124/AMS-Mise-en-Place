import XCTest
@testable import RecipeCore

final class CoreTests: XCTestCase {
    func testAmountsFormat() {
        XCTAssertEqual(Amounts.format(1.5), "1½"); XCTAssertEqual(Amounts.format(0.25), "¼")
        XCTAssertEqual(Amounts.format(200), "200"); XCTAssertEqual(Amounts.format(2.46), "2.5")
    }
    func testIngredientParse() {
        let a = IngredientParser.parse("200 g flour, sifted")
        XCTAssertEqual(a.amount, 200); XCTAssertEqual(a.unit, "g"); XCTAssertEqual(a.name, "flour"); XCTAssertEqual(a.note, "sifted")
        XCTAssertEqual(IngredientParser.parse("1 1/2 tsp salt").amount, 1.5)
        XCTAssertEqual(IngredientParser.parse("½ cup milk").amount, 0.5)
        XCTAssertEqual(IngredientParser.parse("1½ cups milk").amount, 1.5)
        XCTAssertNil(IngredientParser.parse("salt to taste").amount)
        XCTAssertEqual(IngredientParser.parse("2 onions").name, "onions")
    }
    func testScaling() {
        let i = Ingredient(name: "flour", amount: 200, unit: "g")
        XCTAssertEqual(IngredientParser.line(i, from: 4, to: 6), "300 g flour")
        XCTAssertEqual(IngredientParser.line(Ingredient(name: "milk", amount: 1, unit: "cup"), from: 2, to: 1), "½ cup milk")
    }
    func testTimeTemp() {
        XCTAssertEqual(TimeTemp.seconds(in: "Simmer 1 h 30 min"), 5400)
        XCTAssertEqual(TimeTemp.seconds(in: "Bake 20 minutes"), 1200)
        XCTAssertNil(TimeTemp.seconds(in: "Stir well"))
        XCTAssertEqual(TimeTemp.celsius(in: "Heat the oven to 180°C"), 180)
        XCTAssertEqual(TimeTemp.celsius(in: "Preheat to 350 °F"), 175)
        XCTAssertEqual(TimeTemp.clock(5400), "1 h 30 min")
        XCTAssertEqual(TimeTemp.countdown(125), "2:05")
    }
    func testEditorRoundTrip() {
        let groups = IngredientParser.groups(fromEditorText: "# Sauce\n2 tbsp butter\n100 ml cream\n# Pasta\n300 g spaghetti")
        XCTAssertEqual(groups.count, 2); XCTAssertEqual(groups[0].items.count, 2)
        XCTAssertEqual(StepText.steps(fromEditorText: "1. Boil water 10 min\nStep 2: Drain").map(\.text), ["Boil water 10 min", "Drain"])
        XCTAssertEqual(StepText.steps(fromEditorText: "Boil water 10 min").first?.timerSeconds, 600)
    }
    func testWebRecipe() {
        let html = """
        <html><script type="application/ld+json">{"@context":"https://schema.org","@graph":[{"@type":"WebSite"},{"@type":"Recipe","name":"Pancakes","prepTime":"PT10M","cookTime":"PT20M","recipeYield":"4 servings","recipeIngredient":["200 g flour","2 eggs"],"recipeInstructions":[{"@type":"HowToStep","text":"Mix everything."},{"@type":"HowToStep","text":"Fry 3 min per side at 180°C."}]}]}</script></html>
        """
        let r = WebRecipe.recipe(fromHTML: html, url: "https://www.example.com/p")
        XCTAssertEqual(r?.title, "Pancakes"); XCTAssertEqual(r?.servings, 4); XCTAssertEqual(r?.prepMinutes, 10); XCTAssertEqual(r?.cookMinutes, 20)
        XCTAssertEqual(r?.allIngredients.count, 2); XCTAssertEqual(r?.steps.count, 2); XCTAssertEqual(r?.steps.last?.timerSeconds, 180)
        XCTAssertEqual(r?.source.name, "example.com")
        XCTAssertEqual(WebRecipe.minutes(fromISO: "PT1H30M"), 90)
    }
    func testClaudeResponse() throws {
        let json = #"{"content":[{"type":"tool_use","name":"save_recipe","input":{"title":"Ragù","servings":4,"ingredientGroups":[{"items":[{"name":"beef cheek","amount":800,"unit":"g"}]}],"steps":[{"text":"Braise","timerMinutes":180,"temperatureC":160}]}}]}"#
        let r = try ClaudeTidy.recipe(fromResponse: Data(json.utf8), source: RecipeSource(kind: .restaurant, name: "Anna"))
        XCTAssertEqual(r.title, "Ragù"); XCTAssertEqual(r.steps.first?.timerSeconds, 10800); XCTAssertEqual(r.ovenC, 160)
        XCTAssertThrowsError(try ClaudeTidy.recipe(fromResponse: Data("{}".utf8), source: RecipeSource()))
        XCTAssertNoThrow(try ClaudeTidy.requestBody(text: "x", images: [Data([1, 2])]))
    }
    func testStoreSaveRemoveRestore() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let s = RecipeStore(root: dir)
        let r = Recipe(title: "Soup", photos: [RecipePhoto(jpeg: Data([1, 2, 3]))])
        try s.save(r); XCTAssertEqual(s.loadAll().count, 1)
        XCTAssertEqual(s.loadAll().first?.photos.first?.jpeg, Data([1, 2, 3]))
        try s.remove(r); XCTAssertEqual(s.loadAll().count, 0); XCTAssertEqual(s.loadRemoved().count, 1)
        try s.restore(r); XCTAssertEqual(s.loadAll().count, 1); XCTAssertEqual(s.loadRemoved().count, 0)
    }
    func testTolerantDecoding() throws {
        let r = try RecipeJSON.decoder.decode(Recipe.self, from: Data(#"{"title":"Old","newThing":1}"#.utf8))
        XCTAssertEqual(r.title, "Old"); XCTAssertEqual(r.servings, 4); XCTAssertEqual(r.status, .ready)
    }
    func testNewerFileOnDiskIsNeverOverwritten() throws {
        let s = RecipeStore(root: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        let old = Recipe(title: "Soup")
        try s.save(old)
        var other = try XCTUnwrap(s.loadAll().first); other.title = "Soup, better"
        Thread.sleep(forTimeInterval: 2.2)                  // files keep whole seconds: wait over 1.5 s so "later" always shows
        try s.save(other)                                   // another device saved later
        var stale = old; stale.title = "Soup, old edit"
        try s.save(stale)                                   // an editor opened on the old copy
        let all = s.loadAll().map(\.title).sorted()
        XCTAssertEqual(all.count, 2); XCTAssertTrue(all.contains("Soup, better")); XCTAssertTrue(all.contains("Soup, old edit (other device)"))
    }
    func testCookedLogAndDateSurviveSaving() throws {
        let s = RecipeStore(root: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        var r = Recipe(title: "Ragù", eventDate: Date(timeIntervalSince1970: 1_800_000_000))
        r.cooked = [CookedEntry(date: Date(timeIntervalSince1970: 1_800_100_000), note: "less salt")]
        try s.save(r)
        let back = try XCTUnwrap(s.loadAll().first)
        XCTAssertEqual(back.cooked.count, 1); XCTAssertEqual(back.cooked.first?.note, "less salt")
        XCTAssertEqual(back.eventDate, Date(timeIntervalSince1970: 1_800_000_000))
        let old = try RecipeJSON.decoder.decode(Recipe.self, from: Data(#"{"title":"Old"}"#.utf8))
        XCTAssertNil(old.eventDate); XCTAssertEqual(old.cooked.count, 0)
    }

    func testVideoFilesAndEntriesSurvive() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("vt-" + UUID().uuidString)
        let store = RecipeStore(root: dir)
        let clip = dir.appendingPathComponent("in.mov"); try Data([1, 2, 3]).write(to: clip)
        let v = try store.addVideo(from: clip, caption: "knead")
        var r = Recipe(title: "Pasta"); r.videos = [v]
        let saved = try store.save(r)
        XCTAssertEqual(store.loadAll().first?.videos.first?.caption, "knead")
        XCTAssertTrue(store.videoIsHere(v.id))
        store.deleteVideoFile(v.id)
        XCTAssertFalse(FileManager.default.fileExists(atPath: store.videoURL(v.id).path))
        _ = saved
    }

    // MARK: shared recipe links
    func testRecipeLinkRoundTripAndUrls() throws {
        let s = SharedRecipe(title: "Soup å", from: "Anna", servings: 2, prepMinutes: 5, ovenC: 200, kind: "dinner", ingredients: ["2 dl rice"], steps: ["Simmer for 18 min"], note: "tip", summary: "sum")
        let p = try RecipeLink.encode(s)
        XCTAssertFalse(p.contains("=") || p.contains("+") || p.contains("/"))
        XCTAssertEqual(try RecipeLink.decode(p), s)
        XCTAssertEqual(try RecipeLink.decode("https://example.com/app/#r=" + p), s)
        XCTAssertEqual(try RecipeLink.decode("amsmiseenplace://import#r=" + p), s)
        XCTAssertEqual(RecipeLink.payload(in: URL(string: "amsmiseenplace://import#r=" + p)!), p)
        XCTAssertNil(RecipeLink.payload(in: URL(string: "https://example.com/")!))
    }
    func testRecipeLinkBadInput() throws {
        for bad in ["", "garbage!!", "AAAA", "https://example.com/#r=%%%", "#r="] { XCTAssertThrowsError(try RecipeLink.decode(bad)) }
        let newer = try RecipeLink.encode(SharedRecipe(version: 2, title: "x"))
        XCTAssertThrowsError(try RecipeLink.decode(newer)) { XCTAssertEqual($0 as? RecipeLinkError, .newerVersion)
            XCTAssertEqual(($0 as? RecipeLinkError)?.errorDescription, "This recipe was made by a newer version. Update Mise en Place.") }
        let huge = try RecipeLink.encode(SharedRecipe(title: "x", note: String(repeating: "a", count: 500_000)))
        XCTAssertThrowsError(try RecipeLink.decode(huge)) { XCTAssertEqual($0 as? RecipeLinkError, .tooLarge) }
    }
    func testSharedRecipeToRecipe() {
        let r = SharedRecipe(title: "T", from: "Anna", servings: 2, ingredients: ["2 dl rice"], steps: ["Simmer for 18 min"], note: "tip").recipe()
        let i = r.ingredients[0].items[0]
        XCTAssertEqual(i.amount, 2); XCTAssertEqual(i.unit, "dl"); XCTAssertEqual(i.name, "rice")
        XCTAssertEqual(r.steps[0].timerSeconds, 18 * 60)
        XCTAssertEqual(r.source.name, "Anna"); XCTAssertEqual(r.notes, "tip"); XCTAssertEqual(r.servings, 2)
        XCTAssertEqual(SharedRecipe(r, from: "Bo").ingredients, ["2 dl rice"])
    }
    func testRecipeLinkFromJavaScript() throws {
        let s = try RecipeLink.decode("FcixCoMwEIDhVzn--RYzyW3du3UsDiVGerS5QBQX8d3Fb_wOdmxQNoxnqS0kfz3_SqAsGI-ID8qKJcWxN0nmv3TPhUlZt7teXmvpsrQuwyjVg-m8AA")
        XCTAssertEqual(s, SharedRecipe(title: "Lemon chicken", from: "Anna", servings: 2, ingredients: ["2 dl rice"], steps: ["Simmer for 18 min"]))
    }
}

final class KindTests: XCTestCase {
    func testKindGuessAndChosenKindWins() {
        XCTAssertEqual(RecipeKind.of(Recipe(title: "Tomato soup, the quick one")), "soup")
        XCTAssertEqual(RecipeKind.of(Recipe(title: "Lemon chicken with rice")), "meat")
        var r = Recipe(title: "Lemon chicken with rice"); r.kind = "greens"
        XCTAssertEqual(RecipeKind.of(r), "greens")
        XCTAssertEqual(RecipeKind.of(Recipe(title: "Something")), "")
    }
    func testSharedRecipeArrivesUnreadWithKindAndOldFilesStillOpen() throws {
        let r = SharedRecipe(title: "Fish pie", from: "Sam", kind: "fish", steps: ["Bake at 200 °C for 30 min"]).recipe()
        XCTAssertTrue(r.unread); XCTAssertEqual(r.kind, "fish"); XCTAssertEqual(r.source.kind, .shared); XCTAssertEqual(r.ovenC, 200)
        let old = try RecipeJSON.decoder.decode(Recipe.self, from: Data(#"{"title":"Old one"}"#.utf8))
        XCTAssertFalse(old.unread); XCTAssertEqual(old.kind, "")
    }
}

final class AutosaveCopyTests: XCTestCase {
    /// The notes editor saves every few seconds; each save uses the time stamp of its own last save (0.4 fix),
    /// so no "(other device)" copies appear. The old way (always the first stamp) made one per save.
    func testAutosaveWithItsOwnLastStampMakesNoCopies() throws {
        let store = RecipeStore(root: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        var notes = Recipe(title: "Live notes", status: .draft)
        var base = notes.updatedAt
        for i in 0..<4 {
            notes.notes = "line \(i)"
            var x = notes; x.updatedAt = base
            base = try store.save(x).updatedAt
            Thread.sleep(forTimeInterval: 0.6)
        }
        XCTAssertEqual(store.loadAll().map(\.title), ["Live notes"])
        XCTAssertEqual(store.loadAll().first?.notes, "line 3")
    }
    // 0.5: a small photo and the "to" name travel with the link; a photo that is not a JPEG is left out.
    func testSharedPhotoTravelsAndOnlyJPEGIsKept() throws {
        let jpeg = Data([0xFF, 0xD8, 0xFF, 0xE0] + Array(repeating: 7, count: 3000))
        let back = try RecipeLink.decode(RecipeLink.encode(SharedRecipe(title: "Soup", from: "Anna", ingredients: ["1 onion"], to: "Martin", photo: jpeg)))
        XCTAssertEqual(back.photo, jpeg); XCTAssertEqual(back.to, "Martin")
        XCTAssertEqual(back.recipe().photos.first?.jpeg, jpeg)
        let png = try RecipeLink.decode(RecipeLink.encode(SharedRecipe(title: "Soup", photo: Data([0x89, 0x50, 0x4E, 0x47]))))
        XCTAssertNil(png.photo); XCTAssertTrue(png.recipe().photos.isEmpty)
    }
    // 0.5.1: the step highlight pattern is valid and finds a time joined by a no-break space, and an oven temperature.
    func testStepHighlightFindsTimes() throws {
        let re = try XCTUnwrap(TimeTemp.highlightRegex)
        let t = "Fry the garlic for 1\u{00A0}min, then bake at 200 °C for 18 min."
        XCTAssertEqual(re.matches(in: t, range: NSRange(t.startIndex..., in: t)).count, 3)
    }
}
