# AMS Mise en Place — Specification, version 0.5.1

Platforms: iPhone, iPad, Mac (SwiftUI). Data in iCloud Drive. Version shown in Settings.

## 1. Look (0.4)
- Page: warm paper (#FBF4E9 day, #1A1310 night); cards white (#2A201B night) with a 1-pt hairline (#EADDCB / #3A2D26); ink #2C1D16 / #F6EADD; soft #8B7466 / #B29C8C.
- Kitchen colours, one per part: tomato #D8432A (main buttons, steps), saffron #C98A0A (times, timers, oven), basil #3C8D40 (ingredients, ticks), rose #D42E66 (recipes sent to you, their tip), blue #3558D6 (servings, All recipes), plum #7B3F98 (notes in progress, videos, Cooked). Night uses lighter shades of the same colours for marks on the page.
- Kind colours: Soup #D8432A, Pasta #E0960F, Fish #2D6FB8, Meat #EE6B1C, Greens #3C8D40, Baking #7A4A2C, Sweet #7B3F98, Morning #7F9A12; no kind = Dish #C2502E.
- Headings and recipe titles in Apple's serif (New York), bold; everything else Apple's standard text sizes.
- Every part heading starts with a 24-pt badge (rounded square, full colour, white SF Symbol); every fact starts with a 26–40-pt badge.
- Covers (no photo): kind colour gradient, the kind's symbol large at 20 % white top right, title in white serif bottom left. With a photo: the photo with a dark fade at the bottom.
- Spacing: 10 pt at the page edge, 5–8 pt between things, 13-pt card corners.
- Icons are Apple SF Symbols. No emoji. No teal. Apple standard text sizes, compact spacing.
- The main button is always full colour, never grey.
- Every page where something is changed has Cancel and Save (or Done). On the Mac, Escape is Cancel.
- A button that is only a symbol gets a word, except the plus and the gear.

## 2. Screens overview
| Screen | Purpose |
|---|---|
| Library | Grid of recipe cards, search, filters |
| Add | Landing screen with four ways to start a recipe |
| Live notes | Restaurant mode notes with photos |
| Recipe page | Read a recipe, scale, tick, start timers |
| Edit | Change all fields of a recipe |
| Cook mode | Full-screen step-by-step cooking |
| Settings | Key, guide, what's new, version |
| Removed | Folder of removed recipes |

## 3. Front page (0.4, was Library)
- Top: today's date in small capitals, "What shall we cook?" in serif, the gear (Settings) at right.
- Search field (`search`): "Search N recipes, or an ingredient"; filters by title, ingredient name, source name and notes. While searching or filtering, the home parts are replaced by the found rows and filter chips (each with a cross, `clear-filter`) and "N found".
- "From <sender>" (or "Sent to you" when no sender name is set): only when there are shared recipes (source kind shared), newest first, as 140-pt covers in a sideways row; a rose "N new" capsule counts unread ones. Covers show NEW while unread (`shared-<title>`).
- "Notes in progress": rows of draft recipes, when any.
- "Kinds": eight tiles (`kind-<id>`) with name and count; a kind with 0 is faded and cannot be tapped. "Favourites" (yellow star word, `favourites`) sits at the right of the heading when there is a favourite and filters to favourites.
- "Cook again": up to three ready recipes that have Cooked entries, most recently cooked first, subtitle "Cooked N times · last D Mon".
- "All recipes" with the count: every ready recipe A to Z as rows (`card-<title>`): 40-pt badge in the kind colour (or the photo), serif title, subtitle time · servings, then NEW, a rose heart for shared ones, a yellow star for favourites.
- Add recipe: full-width tomato button fixed at the bottom (`add`).
- Kind of a recipe: its own `kind` when set, else guessed from title words, then ingredient words (RecipeKind.of); else none.
- A card of a draft recipe shows the "Notes in progress" badge (pencil with a dot).
- A favourite card shows a filled star.
- Tap a card opens the Recipe page (a draft opens the Edit screen).
- Toolbar: + Add, Settings (gear). A Removed entry opens the Removed folder.
- Sorted by last changed, newest first.
- Empty library shows a short hint pointing to Add.

## 3a. Recipes sent to you (0.4)
- Settings › "Recipes sent to you": Your name (`my-name`), Who sends you recipes (`sender-name`), both kept on the device (AppStorage myName, senderName). "Send the recipe page to <sender>" (`send-page`, rose) opens the share sheet with https://marsch124.github.io/AMS-Mise-en-Place/?to=<me>&from=<sender> and a short message; "Open the page to try it" opens it in the browser.
- The web page (Web/index.html, published by .github/workflows/pages.yml): write mode without #r=. Banner (0.5): the Mise en Place logo (Web/logo.png, 160 px from the app icon, 30 pt, rounded) with "MISE EN PLACE", then the heading "A recipe from <from> to <to>" (only to: "A recipe for <to>"; only from: "A recipe from <from>"; neither: "A recipe for you"); when there is no from in the address, the heading follows the Your name field as it is typed. Fields (0.5): Dish, For (people), Takes (min), Ingredients (one per line), Steps (one per line), Your tip, Photo of the dish (optional). Removed in 0.5: Oven °C and Kind. Draft (with the photo) kept in the browser; Send to <me> (green, basil #3C8D40, was rose) opens the share sheet (or Messages by sms:) with the link; under it a card "If Messages did not open:" with Copy the link (0.5: the word "Sent?" is gone). Read mode with #r=: the same banner with logo, the pill "From <from> to <to>", the photo under the banner when there is one, the recipe in full and "Open in Mise en Place" (amsmiseenplace://import#r=…). The read page no longer shows an Oven tile; an older link's kind still colours its banner.
- Link format: compact JSON {v:1, t, f, s, c, o, k, i[], st[], n, w, ph} → UTF-8 → raw DEFLATE → base64url without padding, after #r=. w (0.5) = who it is for; ph (0.5) = one JPEG as standard base64. o and k are still read from older links but the page no longer writes them. The app reads https links, amsmiseenplace:// links and bare payloads; damaged, too large (>400 KB unpacked, was 200 KB) or newer-version links give a plain message.
- Opening a link shows the arrival sheet: "<from> sent you a recipe", cover, counts of ingredients, steps, timers found, the tip, a Kind picker (`arrival-kind`); Cancel (`arrival-cancel`) and Save (`arrival-save`). Save stores the recipe as source kind shared, name = from, unread = true, and opens it. Opening the recipe page sets unread = false.
- Photo (0.5): the page shrinks the chosen picture in the browser to at most 640 px on the long side, JPEG quality 0.7 stepping down to 0.45, then smaller sides, until the base64 is at most 60 000 characters (about 45 KB); over 90 000 it says "This photo could not be read. Try another one." The app keeps it only if it starts with the JPEG mark (FF D8 FF) and is at most 150 KB; otherwise the recipe opens without it. It becomes the recipe's first photo, caption "Photo from <from>", so it is the cover and the head of the recipe page.

## 4. Add screen
Four large buttons, each with a symbol and a word.

### 4.1 From a web link
1. User pastes or types a web address.
2. App downloads the page and looks for recipe data (schema.org Recipe, JSON-LD). If found, the recipe is built from it. This is free and needs no key.
3. If the page has no recipe data, the page text is sent to Claude to tidy into a recipe (needs the key). Without a key the page text is placed in the notes of a draft.
4. The result opens in the Edit screen for checking. Source is set to the web link.
5. Errors (no internet, bad address) show a plain message and keep the typed address.

### 4.2 From a photo or scan
- iPhone and iPad: camera scan (document scanner) or pick a photo. Mac: pick a photo or file.
- With a key: the pictures go to Claude, which reads them and returns a recipe.
- Without a key: text is read on the device (Apple text recognition) and put in the notes of a draft recipe for hand-fixing. Status is draft.
- The result opens in the Edit screen for checking. The original picture is kept as a photo of the recipe. Source type is book.

### 4.3 Take notes live
Opens the Live notes screen with a new draft.

### 4.4 Write by hand
Opens the Edit screen with an empty recipe.

## 5. Live notes (restaurant mode)
- Layout (0.2), so typed text is never hidden: title, chef, place and date collapse into one tappable summary line; the notes box fills the space above the keyboard; photos show as a thin strip; Ingredient, Step, Time and Temperature are a slim row; the bottom row has the Dictate pill in the middle, a Camera icon button on its left and a Photo icon button on its right (icons only).
- Fields: title, chef, place, date (eventDate, date picker, default today, set beside Place), free text.
- Four buttons: Ingredient, Step, Time, Temperature. Each adds a new line to the free text that starts with that word and a colon, cursor placed after it.
- Photos: add from camera or library; each photo has a caption field. Photos can be removed.
- Notes save automatically as a draft recipe (status draft), so they show under "Notes in progress".
- Button "Make recipe": sends notes and photos to Claude (see section 12). While waiting a progress indicator is shown and the notes stay safe. On success the result opens in the Edit screen for checking before saving; the draft is replaced when the user saves. On failure a message appears and the notes are untouched.
- Without a key, Make recipe asks the user to paste a key in Settings.
- Cancel keeps the draft; the user can remove it from the Library.

## 6. Recipe page (0.4 look)
- Head card 210 pt (250 with a photo): kind colour or photo; a white pill with the source (rose "FROM <name> · date" for shared); the title in 30-pt white serif; the summary.
- Fact tiles: Prep (basil), Cook (tomato), Oven (saffron), Serves (blue) — only those present, Serves always.
- Shared recipes show their notes as the tip card (rose, quote mark, "<name>'s tip"); other recipes show Notes as a plain card lower down.
- Start cooking (tomato, `cook`). Ingredients card with − for N + (`servings`); rows with round ticks, amount in bold basil, name. Steps: each in a card with a tomato number circle; times and temperatures in the words are saffron; "Start 18 min" chip (`timer-N`).
- Under the ingredients (0.5): "Shopping list · N" (basil, `shopping`, cart) — N = ingredients not ticked; it opens the share sheet with "Shopping for <title> (for <servings>):" and one "- <amount> <name>" line per unticked ingredient, in the amounts for the servings shown. Beside it Clear ticks when something is ticked. A line under it says "Tick what you have at home; Shopping list sends the rest to Messages, Reminders or Notes." (all ticked: "You have everything ticked.").
- Then Videos, Notes, Cooked (plum; Cooked it button), Photos.
- Say thanks (0.5): on a recipe someone sent you that has at least one Cooked it entry, a rose full-colour "Say thanks to <name>" (`thanks`, heart) under Cooked it opens the share sheet with "I cooked your <title> today|yesterday|on <day month>. Thank you, <name>!" plus the newest entry's note on a second line; under it "Sends <name> a short message that you cooked it."

- Big photo at the top (first photo, or placeholder).
- Chips: total time, oven temperature, servings.
- Servings scaler: minus and plus buttons. All ingredient amounts recalculate from the original servings. Amounts show as fractions where natural (1/2, 1/4, 3/4, 1/3, 2/3) otherwise as a rounded decimal (at most one decimal). Lines with no amount stay unchanged. Scaling is a view setting and is not saved to the recipe.
- Ingredients: grouped, each group with a heading. Each line has a tick box. A tick means "already at hand". Ticks are kept on the device only and reset with a Clear ticks button.
- Steps: numbered. A step with a time shows a timer chip; tap starts a timer. A step with a temperature shows it.
- Photo gallery: all photos with captions; tap shows larger.
- Source: chef, web link (tappable) or book, with place and date (eventDate) where known; the date comes after chef and place.
- Cooked it: a "Cooked it" button adds an entry (date and a short note). Entries are listed on the page, oldest first; each can be removed. The library card does not change.
- Share: a Share button makes a clean one-page PDF (photo, ingredients, steps, notes) to send by Messages, Mail or AirDrop.
- Notes: free text.
- Favourite star in the toolbar, filled when favourite.
- Toolbar: Cook (opens Cook mode), Share, Edit, Remove.
- Remove asks for confirmation, then moves the file to Removed/ and sets removedAt. It is never deleted at once.

## 7. Edit screen
- Fields: title, source (type chosen from chef / web link / book, plus the details), servings, prep time, cook time, total time (see rules), oven temperature, notes, status.
- Ingredients: one line each in a plain text box, for example "200 g flour". A line that starts with "#" or ends with ":" starts a new group (heading). Lines are parsed into amount, unit and name on save; the original text is kept for display if parsing fails.
- Steps: one per line. Optional time and temperature typed in the line, such as "bake 20 min at 180 C", are found and shown as a timer chip and a temperature; the user can also set them in small fields on each step.
- Photos: add (camera or library) and remove; each has a caption.
- Cancel throws changes away. Save writes the file and sets status ready (a draft stays draft only if the user keeps the "Notes in progress" switch on).
- A recipe needs at least a title to be saved.

## 7a. Videos (0.3)
- Edit screen: a Videos section below Photos. Add by recording with the camera (iPhone/iPad only) or by choosing from the photo library or a file (also Mac). Each clip has a short caption (for example "how the dough should feel"). No limit; 1-2 per recipe is the intent.
- Storage: each clip is its own file at `Videos/<id>.mov` in the iCloud Recipes folder, never inside the recipe JSON (too large). The recipe holds only a list of video entries (id and caption). Clips sync through iCloud like recipes.
- A clip whose file is still downloading shows "Waiting for iCloud..." in place of the player.
- Recipe page: a Videos block, after the photo gallery, plays each clip with its caption.
- Cook mode: a small Videos button opens the clips in a sheet.
- Removing a clip from a recipe (Save in Edit) deletes its file. Removing a recipe keeps its video files; they are deleted when the recipe is deleted forever from the Removed folder. Restore keeps them.

## 8. Cook mode (0.4 look)
- Top: Close (round), running timers as saffron pills (a finished one is tomato and says Done), Videos (plum, only with videos), Ingredients (basil carrot, `cook-ingredients`).
- A bar of segments, one per step, done ones tomato; "STEP N OF M" and the title.
- The step in 31-pt serif; times in the words are saffron links that start a timer; a hint line "Tap the yellow time to start its timer"; a temperature chip.
- You need now: ingredients whose name (a word of 4+ letters) appears in the step.
- Back (soft tomato) and Next / Finish (tomato); swipe left and right; arrow keys on the Mac.

- Full screen. The screen stays on while open (idle timer disabled / display sleep prevented).
- One step at a time. Very large text. Previous and Next buttons; swipe left and right on iPhone/iPad; arrow keys on Mac.
- Shows the step number and total (e.g. 3 of 8).
- A step with a time shows a timer chip. Tap starts it.
- Ingredients sheet: a button opens a sheet with all ingredients (scaled to the chosen servings) with tick boxes.
- Several timers at once: a strip shows every running timer with its remaining time and a stop button. When a timer ends a local notification is sent (also when the app is in the background) with the recipe title and step number, plus a sound.
- First timer start asks permission for notifications.
- Close button (Escape on Mac) leaves Cook mode; running timers keep running.

## 9. Settings
- Anthropic key: secure text field, saved in iCloud Keychain (synchronizable) so all devices have it. Buttons Save and Remove key. The key is never written into recipe files and never shown in full.
- How it works (guide, one picture and short lines per part, including "Signs in this app").
- What's new (every version, newest first).
- Version number and build.
- A button to open the Removed folder.

## 10. Removed folder
- Lists removed recipes with their removal date.
- Each has Restore (moves the file back to Recipes/, clears removedAt) and Delete forever (asks to confirm, cannot be undone).
- Nothing is deleted automatically in version 0.1.

## 11. Data and file format
### 11.1 Storage
- iCloud Drive container of the app, with two folders: `Recipes/` and `Removed/`.
- One JSON file per recipe, named `<id>.json`, id being a UUID.
- If iCloud is not available, the app uses a local folder with the same layout and says so in Settings.

### 11.2 Recipe fields
| Field | Type | Notes |
|---|---|---|
| id | string | UUID |
| title | string | required |
| source | object | type (chef / web / book / none), chef, place, date, url, bookTitle |
| servings | number | original servings |
| times | object | prepMinutes, cookMinutes, totalMinutes (all optional) |
| ovenTemperatureC | number | optional |
| ingredients | array of groups | each group: title (optional), items |
| steps | array | each: text, timerSeconds (optional), temperatureC (optional) |
| photos | array | each: dataBase64 (JPEG), caption |
| eventDate | date or null | optional; the date of the restaurant visit or notes (0.2) |
| cooked | array | each: id (UUID), date, note (short text); 0.2 |
| notes | string | free text |
| status | string | draft or ready |
| favourite | bool | |
| removedAt | date or null | set when in Removed/ |
| createdAt | date | ISO 8601 |
| modifiedAt | date | ISO 8601 |
| schemaVersion | number | 1 |

Ingredient item: text (the line as typed), amount (number, optional), unit (string, optional), name (string).

### 11.3 Rules
- Total time: if totalMinutes is empty it is prepMinutes + cookMinutes.
- Photos are resized to at most 1600 px on the long side and saved as JPEG (quality about 0.8) before being embedded as base64.
- Dates are ISO 8601 text. Unknown fields in a file are kept when saving.
- A file that cannot be read is skipped and listed in Settings as unreadable; it is never overwritten or deleted.

## 12. Claude calls
- Endpoint: Anthropic Messages API. Model: `claude-sonnet-5-5`.
- The key is sent in the request header; nothing else about the user is sent.
- The call forces one tool: `save_recipe` (tool_choice set to that tool), so the answer is always structured data.
- Tool input: the recipe fields title, source, servings, times, ovenTemperatureC, ingredients (groups), steps (with timerSeconds and temperatureC), notes.
- Inputs by use:
  - Web page without recipe data: the page text.
  - Photo or scan: the pictures as images.
  - Live notes (Make recipe): the notes text, the title, chef, place, date and photos with captions.
- The instruction says: use only what is in the input, invent nothing, keep the original language, put amounts and units in the ingredient lines, split steps one per line, convert times to seconds and temperatures to Celsius.
- The result is turned into a recipe with status draft and opened in Edit. Photos from the input are kept on the recipe.
- Errors (wrong key, no internet, limit reached) show a plain message; the user's input is kept.

## 13. Sync
- iCloud Drive, one file per recipe, so two devices rarely change the same file.
- The app watches the folders and reloads the Library when a file is added, changed or removed by another device. Files that are still downloading show as loading and are fetched on demand.
- Works offline: reads and writes go to the local copy and iCloud syncs when online.
- If two devices changed the same recipe, the newer modifiedAt wins and the other version is kept as a copy titled "<title> (other device)" so nothing is lost.
- Writes are atomic (write to a temporary file, then replace).
- Moving between Recipes/ and Removed/ is a file move, so it syncs as well.

## 14. Marks and colours (Signs in this app)
| Mark | Meaning |
|---|---|
| Filled star | Favourite recipe |
| Temperature chip | Oven temperature |
| "Cooked N times" | N = number of Cooked it entries |
| Rose heart | A recipe someone sent you (also on Say thanks, the message back to them) |
| NEW (white on rose, or rose on white) | Sent to you, not opened yet |
| Yellow time in the words / yellow Start chip | Tap to start a timer |
| Green circle with a tick | Ingredient ready (you have it; it stays off the shopping list) |
| Purple NOTES | Notes in progress |
| Kind colour on a tile or cover | The recipe's kind (see Look) |
| Full-colour button | The main action of the screen |
| Dark circle with a number (How it works only) | Points to the line with the same number |

Each mark means one thing in the whole app.

## 15. Guide and What's new
- How it works: one section per part and "Signs in this app". Each section has a few one-sentence lines. Content lives in `App/Sources/Guide.swift`.
- Pictures (0.5.1): sections front, sent, recipe-page, cook-mode, add, edit, settings-sync show the asset `guide-<id>` (JPEG 603×1311, a light and a dark version; the phone's setting picks one), at most 300 pt high, rounded 12 pt, a "Bigger" capsule at the bottom right; a tap (`guide-picture-<id>`) opens a sheet with the picture at full width, Done (`guide-picture-done`, Escape on the Mac). Signs in this app has no picture. Pictures are made on the simulator with the -demo switches (-open, -cook -step 2, -link, and since 0.5.1 -showadd, -showsettings, -showedit), status bar 9:41.
- Numbered circles (0.5.1): front (4), recipe-page (4), cook-mode (3) have dark ink circles (#2C1D16, white number, white ring) drawn into the picture; the first `marked` lines of the section get the same numbers in 20-pt dark circles. Front: 1 From …, 2 Kinds, 3 Cook again, 4 Search. Recipe page: 1 head, 2 tip, 3 servings − / +, 4 Shopping list. Cooking: 1 the step words, 2 the yellow time, 3 You need now.
- How it works (0.3.1): the first line, "Course: learn it with a practice screen" (`guide-course`), opens https://claude.ai/artifact/LmyXe8zX66GgszcwowqU6a in the browser.
- What's new: every version, newest first. Version 0.5.1 (14 Dec 2026) lists the guide pictures and the yellow-time fix; version 0.5 (14 Dec 2026) lists the photo from the sender, Say thanks, the shopping list and the web page changes; version 0.4 (14 Dec 2026) lists the new look, the front page, kinds and recipes sent by link; version 0.3.1 (8 Dec 2026) lists the course line; version 0.3 (3 Dec 2026) lists Videos; version 0.2 lists the live notes layout, Date, Cooked it and Share; version 0.1 lists all first features.

## 16. Out of scope for 0.5
More than one photo by link; videos by link; a shopping list across several recipes.

## 16b. Out of scope for 0.4
Photos sent with a recipe link (built in 0.5).

## 16a. Out of scope for 0.3
Meal plans, shopping lists, keeping the chef's version separate from the cook's own changes (next idea), unit conversion between metric and imperial, import from other apps.

## 17. Tests
- Data tests: the step highlight pattern is valid and finds times (0.5.1); photo and "to" travel by link and only a JPEG is kept (0.5); recipe link round trip and a fixed payload made by the web page's method, kind guessing, shared recipes arrive unread; fractions and scaling, ingredient line parsing, time totals, file round trip, filters.
- One screen test per new screen, finding things by identifier.
