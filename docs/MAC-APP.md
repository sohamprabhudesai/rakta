# The Mac app

```sh
scripts/build-app.sh
```

This builds `build/Rakta.app` for this Mac and prints the commands that install or update it. Rakta lives in the menu bar: look for र.

## The window

Choose Open Rakta in the menu, or open the app again. Rakta has a Dock icon while the window is open. Closing the window leaves Rakta running.

## Speech packs

Choose Speech Pack or Letters for Hindi in the menu. The change is remembered and starts within a few seconds, or after the next dictation if one is in progress.

The script puts the English pack, the pack you last chose and any other pack already in `models/` in the app. If you choose a pack the app does not have, Rakta says so and stays open. Choose another one, or build and update the app: the script then downloads and adds the pack you chose.

## Updating

Rakta has no signing certificate for now. That is the current choice, and it means allowing Microphone and Accessibility again after each update:

1. Quit Rakta from its menu.
2. Run the commands the script prints. They clear Rakta's old permissions, replace the app and open it.
3. Allow Microphone and Accessibility when macOS asks.

4. If Rakta opened at login before, look at "Open at login" in Settings. macOS may not recognise the new build. The switch shows what macOS says, so turn it on again if it is off. If the row says it was turned off in System Settings, turn Rakta on there, under Login Items.

### Why the old permissions are cleared

Without a certificate, a signature describes one exact build. macOS remembers which signature you allowed, and a new build does not match it. The old Accessibility entry can still look turned on in System Settings, but it does not apply to the new build, and turning it off and on may not help.

`tccutil reset All io.github.sohamprabhudesai.rakta` removes Rakta's entries and leaves every other app's alone. Run it before deleting the old app, because `tccutil` only accepts apps macOS can find.

If Rakta says it needs Accessibility although its switch is on, quit Rakta, run that command and open it again.

## Optional: keep permissions between builds

A certificate you make yourself, free and only for your Mac, gives every build a matching signature. macOS should then keep the permissions.

1. Open Keychain Access. In its menu, choose Certificate Assistant, then Create a Certificate.
2. Name it `Rakta`. Set Identity Type to Self-Signed Root and Certificate Type to Code Signing.
3. Turn on "Let me override defaults" and set the validity to 3650 days. Without this it lasts one year. Accept the other steps as they are and keep it in the login keychain.
4. Run `scripts/build-app.sh`. When macOS asks to use the key, enter your password and choose Always Allow.

The script uses a certificate named `Rakta` when it finds one. For another name, set `RAKTA_SIGN_IDENTITY`. The first build with it still needs the permissions cleared once, and the script says so.

Anything signed with this certificate as Rakta gets Rakta's permissions, so do not share its key. To undo this, delete the certificate and its key in Keychain Access.

Sharing the app with other people needs a paid Apple Developer account instead.
