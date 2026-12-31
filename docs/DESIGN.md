# Design

Near-black panels, thin lines and blood red. The palette is close to Raycast's in spirit; nothing is copied from it. Each dictation has its own red voiceprint, and the live blob uses the same bars.

Images are in `design/screens/` at twice the real size. `design/source/` holds the markup behind them: use it for exact sizes and words, not as code to port.

## Screens

| Image | What it is |
| --- | --- |
| `Main.png` | Home: history on the left, the chosen dictation on the right |
| `Dictate.png` | The blob and live words over another app. The on-screen Fn key is a prototype aid, not part of the app |
| `PillStates.png` | The six blob states |
| `Words.png` | Dictionary and snippets |
| `Models.png` | Choosing, downloading and connecting models |
| `Settings.png` | Trigger, text, cleanup and privacy |
| `Onboarding.png` | First run, step 1 of 3 |
| `AndroidKeyboard.png`, `AndroidHome.png` | The phone |
| `Logo.png` | Logo versions |

All dictations, names and counts in them are samples. AI cleanup is shown on to demonstrate it; it is off by default.

## The blob

`design/blob.json` has every size, spring and time. `design/blob-reference.js` is the working prototype code.

Draw the body and its dark skin as triangle fans with `View.tris`, not `v.canvas`, which stops at 128 triangles. Give vertices the top or bottom gradient colour by height. The skin keeps the blob visible over any background.

## What Blood can draw

Available: flat fills, two-colour gradients, borders, per-corner radius, one shadow per element, springs, scale and opacity, triangle meshes. The frosted effect works only on Mac. Not found in its style options: blur of arbitrary content, radial gradients, several shadows on one element.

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
