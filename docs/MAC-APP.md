# The Mac app

```sh
scripts/build-app.sh
```

This builds `build/Rakta.app` for this Mac and prints the command that installs it. The app has no Dock icon: look for र in the menu bar.

## Keep permissions between builds

macOS ties the Microphone and Accessibility permissions to the app's signature. Without a certificate, every build has a new signature, so macOS asks again each time. A certificate you make yourself, free and only for your Mac, keeps the signature the same.

| Choice | Permissions after an update | Cost |
| --- | --- | --- |
| No certificate | Asked for again | Nothing to set up |
| Your own certificate | Should be kept | Two minutes, once |
| Apple Developer certificate | Should be kept | Paid account; needed to share the app |

To make your own:

1. Open Keychain Access. In its menu, choose Certificate Assistant, then Create a Certificate.
2. Name it `Rakta`. Set Identity Type to Self-Signed Root and Certificate Type to Code Signing.
3. Turn on "Let me override defaults" and set the validity to 3650 days. Without this it lasts one year. Accept the other steps as they are and keep it in the login keychain.
4. Run `scripts/build-app.sh`. When macOS asks to use the key, enter your password and choose Always Allow.

The script uses a certificate named `Rakta` when it finds one. For another name, set `RAKTA_SIGN_IDENTITY`.

Permissions given to a build without the certificate do not carry over. In System Settings > Privacy & Security, remove Rakta from Accessibility with the minus button, then open the new build and allow it again.

Anything signed with this certificate as Rakta gets Rakta's permissions, so do not share its key. To undo this, delete the certificate and its key in Keychain Access.
