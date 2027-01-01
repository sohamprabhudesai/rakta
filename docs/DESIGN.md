# Design

Everything grows from the logo: one artery. While you speak, your voice swells a red line and releases blood cells into it. Let go, and the line closes as your words appear. Around it, near-black panels and quiet type leave red for your voice and the main action.

Images are in `design/screens/` at twice the real size. `design/source/Artery.html` is a working prototype of every Mac screen: open it in a browser and hold the button. Use it for exact sizes, words and motion, not as code to ship.

## Screens

| Image | What it is |
| --- | --- |
| `Main.png` | Home: a journal of what you said, each entry under its own vessel |
| `Languages.png` | Home in English, Hindi, Marathi and Telugu, for the README. Open `design/source/Artery.html#languages` |
| `Dictate.png` | The line and live words over another app |
| `LineStates.png` | The six states of the line |
| `Words.png` | Dictionary and snippets |
| `Models.png` | Choosing, downloading and connecting models. A download fills a vessel |
| `Settings.png` | Trigger, text, cleanup and privacy |
| `Onboarding.png` | First run, step 1 of 3. Blood flows through the logo |
| `AndroidKeyboard.png`, `AndroidHome.png` | The phone. These still show the old blob and need redrawing |
| `Logo.png` | Logo versions |

All dictations, names and counts in them are samples.

## The line

`design/artery-line.json` has every size, spring and time.

- **The voice is the shape.** Each new level enters at the left and travels right, so the line shows the last two seconds of speech. Louder speech releases more cells.
- **At rest it is a sliver of artery.** The line in miniature: dark inside, a thin red wall and four still cells.
- **Then it gets out of the way.** After three seconds at rest it fades out. It is back the moment Fn goes down or something goes wrong. The menu bar icon shows that Rakta is running.
- **It goes where you put it.** Drag the resting line anywhere on the screen. The open line, its box and the Undo chip appear there too, moved in from the edges as far as they need. It stays while the pointer is over it or dragging it. In the menu, "Move the line" shows it until it has been placed, and "Put the line back" returns it to the usual place.
- **Let go, and it closes.** The line shrinks back to rest where it is. Nothing travels to the cursor: the words appearing are the answer.
- **Never cover the text being written.** The line and its box open above the cursor when they would meet it, or below it near the top of the screen.
- **Words hang below the line.** Settled words are white, words that may still change are dimmed. The box shows the newest two rows. A settled word keeps its place, and rows only move up.
- **Undo is a chip of its own.** It takes the place of the resting line for four seconds, never covers the text cursor, and only appears where Undo can work.
- **Only two things answer the mouse:** the small resting line and the Undo chip. Clicks beside them, and clicks while the line is hidden or listening, reach the app underneath. Neither takes the keyboard from the app in front.
- **Cells obey the line.** They tumble where it is wide and pass in single file where it is thin.
- **Motion never holds up the text.** Insert the text as soon as it is ready, even while the line is still moving.
- **The skin keeps the line visible** over any background.
- **Nothing moves without a reason.** In the main window, cells are still. They flow only while listening, downloading and on the first-run logo.

Draw the line as a triangle strip and each cell as two small triangle fans with `View.tris`, not `v.canvas`, which stops at 128 triangles.

## What Blood can draw

Available: flat fills, two-colour gradients, borders, per-corner radius, one shadow per element, springs, scale and opacity, triangle meshes. The frosted effect works only on Mac. Hindi and Odia, joined letters included, draw correctly in the system font. Anek works from font files with one fixed weight; the variable files open as Thin Condensed. Give each script its own Anek font, because a fallback font can be cut off at the bottom. Blood draws strokes thinner than the browser that made the pictures in `design/screens/`, so `kit/theme.blood` uses the next heavier Anek file for each weight. Not found in Blood's style options: blur of arbitrary content, radial gradients, several shadows on one element.

## Logo

The word रक्त written by one artery that folds over itself, with faint capillaries behind.

| Size | Use |
| --- | --- |
| 60 px and up | `app-icon.svg`, with capillaries |
| 32 to 59 px | `app-icon-small.svg`, without them |
| Under 32 px | `app-icon-tiny.svg`, the folded र on red |
| Menu bar | `menubar-ra.svg`, used as a template image |

`design/logo/artery.json` has the path for drawing and animating it in Blood.

The lettering is drawn from scratch, so it needs a trademark check but no font licence. Anek is under the SIL Open Font License; ship its licence with the app.

## Behaviour

- Controls are at least 44 px high, reachable by keyboard and labelled for screen readers.
- State is never shown by colour alone.
- Errors say what is wrong and offer one action.
- Words: "Insert", "Undo", "Copy text", "Add word". Sentence case, no jargon.

## Opening

The first time the main window opens after Rakta starts, the logo draws itself across the window, then gives way to Home. It takes 1.5 seconds: 1.1 to draw, 0.1 to rest, 0.14 for the logo to fade and 0.16 for Home to appear. The drawing eases in and out like the one in `design/source/Logo.html`, with the vessel and cells of `design/source/Artery.html`.

Home is already there underneath. Any click or key ends the opening at once and still does its job in Home. Opening the window again, or Reduce Motion, goes straight to Home.

## Changing what was said

- **Delete** replaces the entry with "Deleted" and Undo for six seconds. ⌘Z does the same as Undo. There is no question to answer first.
- **Fix a word** turns the words of the entry into buttons. Choose a word, or neighbouring words, type the right one and press Enter or Save. Escape leaves everything as it was. **Always change**, a switch that starts off, replaces the word every time instead of favouring the right one.
- **Change back** shows when the chosen word is one Rakta changed: “Rakta heard versal” and a quiet **Change back** button, above Always change.
- **Questions** take one line under the entry, with two quiet buttons: “Stop listening for Nikhil?” **Stop**, **Keep**. Fixing the same pair a second time asks “Always change cloud to Claude?” **Always change**, **No**. One at a time. Starting another fix dismisses it.
- **Suggestions** use the same line: “Did you mean Claude?” **Change**, **Dismiss**. They stay until answered, at most one for each entry. No notification, no sound, and the window does not open for them.
- **Words that never reached an app** say "not inserted". When there are any, a button under the heading shows only those.
- **Words** lists what Rakta writes and what it hears. Choose a row to change it. A removed word can be brought back until you leave the page. A name that was stopped says “off” and has **Turn on** in its row. Snippets join the page when they work.

## See the main window

`tools/window` shows the main window with made-up dictations. It does not listen to Fn or read your history.

```sh
blood build rakta.window.main -o build/window && build/window
```

`RAKTA_SHOW=bin`, `choose`, `fix`, `stop` or `unsent` opens it with that part showing. With `RAKTA_PAGE=words`, use `add`, `change`, `off` or `remove`.

Set `RAKTA_MADE_UP=10000` for a long made-up history, `RAKTA_PICTURE=home.png` to save a picture instead of opening a window, and `RAKTA_PAGE=words` to start on another page. `RAKTA_OPENING_MS=650` with `RAKTA_PICTURE` saves that moment of the opening.
