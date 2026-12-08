# AMS Mise en Place — Specification, version 0.3

Platforms: iPhone, iPad, Mac (SwiftUI). Data in iCloud Drive. Version shown in Settings.

## 1. Look
- Soft terracotta main colour. Each part has its own accent for headings, buttons and marks. Light and dark mode both supported.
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

## 3. Library
- Grid of cards. Each card: photo (placeholder if none), title, total time, servings.
- Search box filters by title, ingredient text, chef and notes.
- Filter control with three choices: All, Notes in progress, Favourites.
  - All: every recipe with status ready or draft, not removed.
  - Notes in progress: recipes with status draft.
  - Favourites: recipes with favourite true.
- A card of a draft recipe shows the "Notes in progress" badge (pencil with a dot).
- A favourite card shows a filled star.
- Tap a card opens the Recipe page (a draft opens the Edit screen).
- Toolbar: + Add, Settings (gear). A Removed entry opens the Removed folder.
- Sorted by last changed, newest first.
- Empty library shows a short hint pointing to Add.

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

## 6. Recipe page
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

## 8. Cook mode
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
| Tick box | Ingredient already at hand |
| Timer chip | Tap to start a timer |
| Pencil with a dot, "Notes in progress" | Recipe is a draft, not finished |
| Temperature chip | Oven temperature |
| "Cooked N times" | N = number of Cooked it entries |
| Terracotta full-colour button | The main action of the screen |

Each mark means one thing in the whole app.

## 15. Guide and What's new
- How it works: one section per part (Library, Add, Live notes, Recipe page, Cook mode, Edit, Videos, Settings and sync) and "Signs in this app". Each section has at most four one-sentence lines and, in the app, one picture of the real screen in day and night with invented values. Content lives in `App/Sources/Guide.swift`.
- How it works (0.3.1): the first line, "Course: learn it with a practice screen" (`guide-course`), opens https://claude.ai/artifact/LmyXe8zX66GgszcwowqU6a in the browser.
- What's new: every version, newest first. Version 0.3.1 (8 Dec 2026) lists the course line; version 0.3 (3 Dec 2026) lists Videos; version 0.2 lists the live notes layout, Date, Cooked it and Share; version 0.1 lists all first features.

## 16. Out of scope for 0.3
Meal plans, shopping lists, keeping the chef's version separate from the cook's own changes (next idea), unit conversion between metric and imperial, import from other apps.

## 17. Tests
- Data tests: fractions and scaling, ingredient line parsing, time totals, file round trip, filters.
- One screen test per new screen, finding things by identifier.
