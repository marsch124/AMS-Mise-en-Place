import Foundation

struct GuideSection: Identifiable {
    let id: String
    let title: String
    let symbol: String
    let lines: [String]
    /// 0.5.1: how many of the first lines match a numbered circle in the picture (0 = a plain picture).
    var marked = 0
    /// The picture in the asset catalogue (day and night): guide-<id>, when there is one.
    var picture: String? { Guide.pictured.contains(id) ? "guide-\(id)" : nil }
}

struct WhatsNewEntry: Identifiable {
    let id: String
    let date: String
    let items: [String]
}

enum Guide {
    static let pictured: Set<String> = ["front", "sent", "recipe-page", "cook-mode", "add", "edit", "settings-sync"]
    static let howItWorks: [GuideSection] = [
        GuideSection(id: "front", title: "Front page", symbol: "house.fill", lines: [
            "Recipes someone sent you sit on top, newest first; NEW means you have not opened it yet.",
            "Tap a kind (Soup, Pasta, Fish…) to see only those; the number is how many you have.",
            "Cook again shows what you cooked most recently, All recipes lists everything A to Z.",
            "Search finds a title, an ingredient, a chef or a word in the notes."
        ], marked: 4),
        GuideSection(id: "sent", title: "Recipes sent to you", symbol: "heart.fill", lines: [
            "In Settings, write your name and theirs, then tap Send the recipe page.",
            "They open the page in their browser, write the recipe and tap Send — no app needed.",
            "They can add one photo of the dish; it becomes the recipe's cover.",
            "It arrives in Messages; tap it, then Open in Mise en Place, then Save.",
            "Once you have cooked it, Say thanks sends them a short message."
        ]),
        GuideSection(id: "recipe-page", title: "Recipe page", symbol: "book.fill", lines: [
            "The coloured head shows the dish; the tiles show prep, cook, oven and servings.",
            "Their tip sits in a rose card with a quote mark.",
            "Change the servings with − and + and every amount changes with them.",
            "Tick what you have; Shopping list sends the rest to Messages, Reminders or Notes.",
            "Tap Start 18 min under a step to start a timer."
        ], marked: 4),
        GuideSection(id: "cook-mode", title: "Cooking", symbol: "flame.fill", lines: [
            "Start cooking shows one step at a time in big words; swipe or use Back and Next.",
            "Tap the yellow time inside the words to start its timer; it shows at the top.",
            "You need now lists the ingredients this step uses; the green carrot shows them all.",
            "The screen stays on while you cook."
        ], marked: 3),
        GuideSection(id: "add", title: "Add", symbol: "plus.circle.fill", lines: [
            "From a web link reads a recipe page, or a recipe link someone sent you.",
            "From a photo or scan reads a cookbook page or a handwritten card.",
            "Take notes live is for cooking with a chef; Make recipe tidies the notes.",
            "Write by hand opens an empty recipe."
        ]),
        GuideSection(id: "edit", title: "Edit, photos and videos", symbol: "square.and.pencil", lines: [
            "Write each ingredient and each step on its own line.",
            "A time like 20 min becomes a timer, 180 °C becomes the oven.",
            "Add photos and short videos with captions.",
            "Save keeps your changes and Cancel throws them away."
        ]),
        GuideSection(id: "settings-sync", title: "Settings and sync", symbol: "gearshape.fill", lines: [
            "Your recipes sit in iCloud and show up on all your devices.",
            "Paste your Anthropic key once; all your devices have it.",
            "Removed recipes wait in Removed until you bring them back.",
            "Settings also holds this guide, What's new and the version."
        ]),
        GuideSection(id: "signs", title: "Signs in this app", symbol: "info.circle.fill", lines: [
            "Heart (rose): a recipe someone sent you; NEW: you have not opened it yet.",
            "Star (yellow): a favourite.",
            "Yellow time or a yellow Start chip: tap to start a timer.",
            "Green circle with a tick: you have this ingredient; it stays off the shopping list.",
            "Rose Say thanks button: a message back to whoever sent the recipe.",
            "Purple NOTES: notes in progress, not a finished recipe.",
            "Coloured tile and cover: the recipe's kind — Soup red, Pasta yellow, Fish blue, Meat orange, Greens green, Baking brown, Sweet purple, Morning olive.",
            "Full-colour button: the main thing to do on that screen.",
            "Dark circle with a number (here in How it works): points to the line with the same number."
        ])
    ]

    static let whatsNew: [WhatsNewEntry] = [
        WhatsNewEntry(
            id: "0.5.1",
            date: "14 Dec 2026",
            items: [
                "New: pictures in How it works. Before: each part was only words. Now: 7 of the 8 parts show a picture of the real screen with invented recipes, by day or by night as your phone is set; tap a picture to see it bigger.",
                "New: the busy pictures (Front page, Recipe page, Cooking) have numbered circles that match numbered lines under them.",
                "Fixed: times in the steps were not yellow and could not be tapped since 0.4. Now: \u{201C}18 min\u{201D} in a step is yellow again, and in cooking a tap on it starts its timer, as the screen says.",
                "Changed: Signs in this app explains the numbered circles.",
                "Your recipes are untouched."
            ]
        ),
        WhatsNewEntry(
            id: "0.5",
            date: "14 Dec 2026",
            items: [
                "New: a photo with a recipe. Before: a recipe sent from the web page had no picture. Now: the page has Photo of the dish; the photo travels inside the link, shows on the page, and in the app it becomes the recipe's cover.",
                "New: Say thanks. On a recipe someone sent you, after Cooked it, a rose button \u{201C}Say thanks to Anna\u{201D} writes \u{201C}I cooked your … today. Thank you, Anna!\u{201D} (with your note) and opens Messages.",
                "New: Shopping list under the ingredients. Tick what you have at home; Shopping list · 5 sends the 5 you still need, in the amounts for your servings, to Messages, Reminders or Notes.",
                "Changed on the web page: the banner now shows the Mise en Place logo and says \u{201C}A recipe from Anna to Martin\u{201D} (was \u{201C}A recipe for Martin\u{201D}).",
                "Changed on the web page: the Send button is green (was pink).",
                "Removed from the web page: the Oven field, the Kind chips (8) and the word \u{201C}Sent?\u{201D} above Copy the link. You still pick a kind in the app when the recipe arrives.",
                "Changed: How it works tells about the photo, Say thanks and the shopping list; Signs in this app has the Say thanks button.",
                "Your recipes are untouched."
            ]
        ),
        WhatsNewEntry(
            id: "0.4",
            date: "14 Dec 2026",
            items: [
                "New: recipes sent to you. Before: only you could put recipes in. Now: in Settings, Send the recipe page gives someone a web page where they write a recipe (no app) and send it to you in Messages.",
                "New: a recipe that arrives by link opens a sheet — \u{201C}… sent you a recipe\u{201D} — with its cover, how many ingredients, steps and timers, their tip and a Kind picker; Save keeps it, Cancel lets it go.",
                "New: a recipe link pasted into Add › From a web link opens the same sheet.",
                "New look, the whole app. Before: one soft terracotta colour, a grid of photo cards and small grey marks. Now: warm paper, white cards, strong kitchen colours and large coloured badges on every fact.",
                "New front page. Before: filters All, Notes and Favourites over a card grid. Now: what someone sent you on top (NEW until opened), eight kind tiles with counts, Cook again, then All recipes A to Z; Favourites is a button beside Kinds.",
                "New: every recipe has a kind (Soup, Pasta, Fish, Meat, Greens, Baking, Sweet, Morning). It is guessed from the title and ingredients until you pick one.",
                "Changed: the recipe page has a full-colour head in the kind's colour (or the photo), four fact tiles (Prep, Cook, Oven, Serves), the sender's tip in a rose card, ingredient rows with round ticks and green amounts, and each step in its own card with times in yellow.",
                "Changed: servings change with − and + beside Ingredients (was a stepper row).",
                "Changed: cooking shows the step in big serif words; the yellow time inside the words starts its timer (was a separate button); running timers sit at the top as yellow pills; You need now shows this step's ingredients; Back and Next sit at the bottom.",
                "Changed: How it works has new parts for the front page, recipes sent to you and cooking, and a longer Signs in this app.",
                "Your recipes are untouched; older recipes simply get a guessed kind."
            ]
        ),
        WhatsNewEntry(
            id: "0.3.1",
            date: "8 Dec 2026",
            items: [
                "New: How it works starts with a line, \u{201C}Course: learn it with a practice screen\u{201D}, that opens this app\u{2019}s course in the browser. Before: the guide began with Library. Now: tap the first line and a practice screen opens where you try every part without touching your own recipes.",
                "Nothing else changes. Your recipes are untouched.",
            ]
        ),
        WhatsNewEntry(
            id: "0.3",
            date: "3 Dec 2026",
            items: [
                "New: Videos in a recipe, in a Videos part of the editor below Photos.",
                "New: record a clip with the camera on iPhone and iPad, or choose one from your photo library or a file (also on Mac).",
                "New: each clip has a short caption, like \"how the dough should feel\"; there is no limit, but one or two per recipe is the idea.",
                "New: clips are saved as their own files in the iCloud Recipes folder (Videos/<id>.mov), not inside the recipe file, and reach your other devices through iCloud.",
                "New: a clip that is still arriving shows Waiting for iCloud.",
                "New: the recipe page has a Videos block that plays the clips with their captions.",
                "New: Cook mode has a small Videos button that opens the clips in a sheet.",
                "Changed: removing a clip from a recipe deletes its file.",
                "Changed: removing a recipe keeps its videos until you delete it forever from Removed.",
                "Changed: How it works has a new Videos part."
            ]
        ),
        WhatsNewEntry(
            id: "0.2",
            date: "3 Dec 2026",
            items: [
                "Changed: the live notes page is reorganised so what you type is never hidden.",
                "Changed: title, chef, place and date are now one tappable summary line.",
                "Changed: the notes box fills the space above the keyboard.",
                "Changed: photos show as a thin strip.",
                "Changed: Ingredient, Step, Time and Temp are a slim row of buttons.",
                "Changed: the Dictate pill sits in the middle of a row, with a Camera icon button on its left and a Photo icon button on its right (icons only).",
                "New: a Date for each recipe or set of notes, set on the notes page beside Place and shown on the recipe page after the chef and place.",
                "New: Cooked it, a button on the recipe page that adds an entry with the date and a short note such as \"less salt next time\".",
                "New: the Cooked it entries are listed on the recipe page, oldest first, and each can be removed; the library card does not change.",
                "New: Share, a button on the recipe page that makes a clean one-page PDF with photo, ingredients, steps and notes, to send by Messages, Mail or AirDrop."
            ]
        ),
        WhatsNewEntry(
            id: "0.1",
            date: "3 Dec 2026",
            items: [
                "New: the first version of AMS Mise en Place for iPhone, iPad and Mac.",
                "New: a library of recipe cards with photo, title, time and servings, in a soft terracotta look for day and night.",
                "New: search, and the filters All, Notes in progress and Favourites.",
                "New: an Add screen with four ways in: From a web link, From a photo or scan, Take notes live, and Write by hand.",
                "New: From a web link reads the recipe from the page for free, and if the page has no recipe data, Claude tidies the page text.",
                "New: From a photo or scan for a cookbook page or a handwritten card, with the camera on iPhone and iPad or a picked photo.",
                "New: with an Anthropic key, Claude reads the picture; without a key, the text is read on your device and put in the notes for you to fix by hand.",
                "New: live notes for the restaurant, with title, chef, place, date, free text and photos with captions.",
                "New: buttons that add a line starting with Ingredient, Step, Time or Temperature.",
                "New: a big Dictate button for one-handed notes, in English; press it, talk, press again.",
                "New: Make recipe sends your notes and photos to Claude, and the result opens in the editor so you can check it before saving.",
                "New: a recipe page with a big photo and chips for total time, oven temperature and servings.",
                "New: a servings scaler that recalculates the amounts and shows fractions like 1/2.",
                "New: ingredient groups with tick boxes, and numbered steps with timer chips and temperatures.",
                "New: a photo gallery, a source line (chef, web link or book), notes and a favourite star.",
                "New: Remove moves a recipe to a Removed folder, so nothing is deleted at once.",
                "New: an editor with one ingredient per line, one step per line, times, servings and photos to add or remove.",
                "New: Cook mode in full screen with one step at a time and very large text.",
                "New: Cook mode has an ingredients sheet and several timers at once, with a notification when one ends, and the screen stays on.",
                "New: recipes are stored in iCloud Drive, one file per recipe, and changes from your other devices appear by themselves.",
                "New: everything works offline.",
                "New: Settings with your Anthropic key, saved in iCloud Keychain so all your devices have it.",
                "New: How it works, What's new and the version number in Settings."
            ]
        )
    ]
}
