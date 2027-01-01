# The Android bubble

**Status: waiting for the owner's yes.** Nothing here is built. `PLAN.md` and the issues still say "voice keyboard first" until this is approved.

Tap a text field in any app and a small bubble slides in at the side. Your own keyboard stays. Hold the bubble, speak, let go, and the words appear at the cursor.

Open `design/source/AndroidBubble.html` in a browser to try it. The words in it are scripted.

![Six moments of the bubble](../design/screens/AndroidBubble.png)

## Why the bubble first

The owner chose it on 1 January 2027, after comparing it with a voice keyboard.

- Nobody has to switch keyboards. Android does not let Rakta add a button to Gboard, and Gboard's microphone only opens Google's voice typing.
- It is the closest thing to holding Fn on the Mac.
- Wispr Flow and Superwhisper both use a bubble on Android, so people know it.

The voice keyboard becomes the fallback, for when Google Play or a phone refuses the bubble.

## How it behaves

| You do | Rakta does |
| --- | --- |
| Tap a text field | The bubble slides in at the side. After three seconds alone it tucks into the edge |
| Hold | Listens. The line opens above the bubble with the words live under it |
| Let go | Inserts the words. Undo shows for four seconds |
| Hold, then slide away | Cancels |
| Tap | Listens hands free. The bubble becomes a tick, with Cancel beside it |
| Drag quickly | Moves it. It settles on the nearer side and stays there |
| Drag to the bottom | Hides it for 10 minutes |

- It never appears in password fields, or in apps the user has chosen to leave out.
- If an app refuses the words, they are already saved in Home, and the bubble offers Copy text.
- Everything in `DESIGN.md` about the line, Undo and Reduce Motion applies here too.

## How it would work

To be proved by the trial below.

- **Permissions:** the microphone and Accessibility. An accessibility service can show its own window (`TYPE_ACCESSIBILITY_OVERLAY`) without "display over other apps".
- **Inserting:** `commitText` from the accessibility service's input method, which puts text at the cursor. It needs Android 13, and KDE Connect avoids it there because of a crash, so Android 14 is the suggested minimum for 1.0. `commitText` does not report failure, so Rakta reads the field back.
- **Microphone:** a foreground service of type `microphone`, started by touching the bubble. Google's pages do not say this is allowed for an accessibility service. DictateKeyboard, an open-source app, does it.
- **Privacy:** ask for the smallest access that works, ideally without reading the whole screen. The text beside the cursor is used for spacing and never logged or stored.

## Speed changes what is heard

TinyASR runs a live stage and a fuller pass over the audio. In the pinned commit it turns the live stage off for the rest of the session if a fuller pass takes more than 45% of real time, or if the live stage alone takes more than 55%. Words can then be lost: #103 found "Ask what you can do for your country." written without "Ask".

The phone is close enough to that limit to matter. On the Galaxy S24 the 11 second clip took 3.0 to 4.3 seconds, 27 to 39% of its length. That is the total for everything, with audio pushed as fast as it was accepted, so it does not say how long each pass takes in real use. A slower or hot phone may cross the limit.

So every measurement from now on:

- feeds audio at real speaking speed
- records how long each pass takes as a share of its audio, and whether the live stage was turned off
- is repeated on a warm phone, with battery saver on, and with another app in front
- compares TinyASR's normal and `low_cpu` modes, for words as well as time

If a phone cannot keep up, we pick a mode or model that it can run before building more on top.

## Order of work

1. **Trial on the owner's phone.** A plain bubble that measures sound without keeping it and inserts a fixed phrase. Separately, the clip from #8 is played to TinyASR at real speaking speed.
   - Does the bubble appear beside Gboard, with Gboard still open?
   - Does the microphone start while another app is in front?
   - Do words land at the cursor in WhatsApp, Gmail and Chrome, and does Undo work?
   - Does it stay away from password fields?
   - Can it do this without reading the whole screen?
   - Can `BloodView` draw it over other apps, or does this part need Kotlin?
   - Do Google Pay and a bank app still work with it turned on? The owner checks this.
   - Does TinyASR keep its live stage on?
   - **Stop if** the microphone fails, or inserting fails in two of the three apps. Then the keyboard comes first after all.
2. **Speech in the bubble.** Microphone, model downloads, storage and live words, with the shared core. Done when real speech reaches all three apps and a refused insert is still in Home.
3. **The full bubble.** The line, hands free, cancel, Undo, moving, hiding and apps to leave out. Done when every moment in the design works on the phone, with TalkBack and Reduce Motion.
4. **Setup and the app.** First run, Home, Words, Models, Settings, and words shared with the Mac.
5. **Three phones and Google Play.** A Pixel, a Samsung and a mid-range phone, then the accessibility declaration, the consent video and an internal test.

The trial would run before the stage 3 gate (#34). That is an exception for the owner to allow; the rest still waits for the gate.

## What changes once this is approved

| Where | Now | After |
| --- | --- | --- |
| `PLAN.md`, stage 4 | "The same core, as a voice keyboard" | "The same core, as a bubble" |
| `PLAN.md`, 4.1 | Voice keyboard | Floating bubble, starting with the trial |
| `PLAN.md`, 5.5 | Floating bubble | Voice keyboard, as the fallback |
| `PLAN.md`, risks | The keyboard is complete without the bubble | If Google Play refuses the bubble, 5.5 moves up |
| #45 | Stage 5, waits for #40 | Stage 4, task 4.1. The trial may start before #34 |
| #35 | Stage 4, task 4.1 | Stage 5, task 5.5. Waits for #40 |
| #36, #39, #40 | | #36 measures at real speaking speed. #39 and #40 list #45 instead of #35 |
| `ARCHITECTURE.md`, trigger on Android | Voice keyboard | Bubble |
| `CLAUDE.md`, decisions | "Android ships as a voice keyboard first" | "Android ships as a bubble first" |

The Android issues are assigned to hemanthreddy55, so they need to know before the issues change.

## Risks

| Risk | What to do |
| --- | --- |
| Google Play refuses it | Ship the voice keyboard there, and offer the bubble as a download |
| Payment or bank apps object | Wispr Flow reports that Google Pay blocks UPI on a few phones while its access is on. Hiding the bubble may not be enough, so the trial checks early |
| Android 17's Advanced Protection | It allows only approved accessibility tools. Those people need the voice keyboard |
| The phone is too slow | See "Speed changes what is heard" |

## Sources

- [Google Play's accessibility rules](https://support.google.com/googleplay/android-developer/answer/10964491)
- [Starting a foreground service from the background](https://developer.android.com/develop/background-work/services/fgs/restrictions-bg-start)
- [Input methods for accessibility services](https://developer.android.com/reference/android/accessibilityservice/InputMethod)
- [DictateKeyboard](https://github.com/DevEmperor/DictateKeyboard), to read, not to copy
- [KDE Connect's note on the Android 13 crash](https://github.com/KDE/kdeconnect-android/blob/master/src/main/res/xml/mouse_receiver_service.xml)
- [Wispr Flow on Google Pay](https://docs.wisprflow.ai/articles/4856480115-google-pay-blocks-a-upi-payment-while-wispr-flow-is-enabled-on-android)
- [Advanced Protection](https://support.google.com/android/answer/16339980)
