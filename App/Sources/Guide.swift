import Foundation

struct GuideSection: Identifiable {
    let id: String
    let title: String
    let symbol: String
    let lines: [String]
}

struct WhatsNewEntry: Identifiable {
    let id: String
    let date: String
    let items: [String]
}

enum Guide {
    static let howItWorks: [GuideSection] = [
        GuideSection(
            id: "library",
            title: "Library",
            symbol: "square.grid.2x2",
            lines: [
                "Every recipe is a card with its photo, title, time and servings.",
                "Type in the search box to find a recipe.",
                "Switch between All, Notes in progress and Favourites at the top.",
                "Tap a card to open the recipe."
            ]
        ),
        GuideSection(
            id: "add",
            title: "Add",
            symbol: "plus.circle",
            lines: [
                "From a web link reads the recipe from the page.",
                "From a photo or scan reads a cookbook page or a handwritten card.",
                "Take notes live is for when you are out at a restaurant.",
                "Write by hand opens an empty recipe."
            ]
        ),
        GuideSection(
            id: "live-notes",
            title: "Live notes",
            symbol: "pencil.and.list.clipboard",
            lines: [
                "Title, chef, place and date sit in one summary line; tap it to change them.",
                "The notes box fills the space above the keyboard, so what you type is never hidden.",
                "Dictate sits in the middle with Camera on its left and Photo on its right; Ingredient, Step, Time and Temp are a slim row.",
                "Make recipe turns notes and photos into a recipe you check before saving."
            ]
        ),
        GuideSection(
            id: "recipe-page",
            title: "Recipe page",
            symbol: "book",
            lines: [
                "Change the servings and all amounts change with them.",
                "Tick an ingredient when you have it, and tap a time to start a timer.",
                "Cooked it adds today's date and a short note, listed oldest first; each can be removed.",
                "Share makes a one-page PDF to send by Messages, Mail or AirDrop; the star makes a favourite.",
                "Remove puts the recipe in the Removed folder, not gone at once."
            ]
        ),
        GuideSection(
            id: "videos",
            title: "Videos",
            symbol: "video",
            lines: [
                "In Edit, the Videos part sits below Photos.",
                "Record a clip with the camera on iPhone and iPad, or choose one from your photos or a file, also on Mac.",
                "Give each clip a short caption, like how the dough should feel.",
                "One or two clips per recipe is the idea, but there is no limit.",
                "A clip that is still arriving from iCloud shows Waiting for iCloud.",
                "The recipe page plays the clips with their captions, and Cook mode has a small Videos button."
            ]
        ),
        GuideSection(
            id: "cook-mode",
            title: "Cook mode",
            symbol: "flame",
            lines: [
                "Cook mode shows one step at a time in very large text.",
                "The ingredients are one tap away.",
                "You can run several timers at once, and you get a ping when one ends.",
                "The screen stays on while you cook."
            ]
        ),
        GuideSection(
            id: "edit",
            title: "Edit",
            symbol: "square.and.pencil",
            lines: [
                "Write each ingredient on its own line, like 200 g flour.",
                "Write each step on its own line too.",
                "Set the times and servings, and add or remove photos.",
                "Save keeps your changes and Cancel throws them away."
            ]
        ),
        GuideSection(
            id: "settings-sync",
            title: "Settings and sync",
            symbol: "gearshape",
            lines: [
                "Paste your Anthropic key once in Settings and all your devices have it.",
                "Your recipes sit in iCloud and show up on every device.",
                "Everything works without internet, and changes arrive later.",
                "Settings also holds this guide, What's new and the version number."
            ]
        ),
        GuideSection(
            id: "signs",
            title: "Signs in this app",
            symbol: "info.circle",
            lines: [
                "A filled star means a favourite recipe.",
                "A tick box means the ingredient is already at hand.",
                "A timer chip means tap it to start a timer.",
                "A pencil with a dot and Notes in progress means the recipe is not finished yet.",
                "Cooked 3 times means the recipe has three Cooked it entries."
            ]
        )
    ]

    static let whatsNew: [WhatsNewEntry] = [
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
