# Rakta

**Say it "RUCK-tuh"** (रक्त, /ˈrək.t̪ə/). It means blood in Sanskrit. The app is written in a language called [Blood](https://blood-lang.org), so yeah, we had to.

Hold Fn, talk, let go. Your words show up in whatever app you're using. That's pretty much it.

It all runs on your own device, so your voice never leaves it. Mac first, Android after that.

> **Heads up: this is super early.** There's nothing to download yet, but you can [build the Mac app yourself](docs/MAC-APP.md). Right now we're testing the [riskiest parts](https://github.com/sohamprabhudesai/rakta/milestone/1) on real devices, before we build everything on top of them.

![Design for the Rakta home window, with dictations in English, Hindi, Marathi and Telugu](design/screens/Languages.png)

*This is the design, not a real screenshot, and the dictations are made up. They're in English, Hindi, Marathi and Telugu, the languages of the two of us building this. English and Hindi work today. Marathi and Telugu don't yet.*

## What we care about

- **Your voice stays with you.** Speech is recognised on your device with [TinyASR](https://github.com/dkaraush/tinyasr).
- **No sneaky internet stuff.** Rakta only goes online to download speech models, check for updates, or talk to servers you add yourself.
- **You don't lose your words.** Every transcript gets saved before it's typed anywhere.
- **Passwords are off limits.** Rakta never types into, reads or logs password fields.

## How it's built

Almost all of it is Blood, with a bit of native code to talk to macOS and Android. Blood is pre-alpha and changes a lot, so we're sticking to version 0.0.28 for now.

| Read | For |
| --- | --- |
| [Plan](docs/PLAN.md) | Stages, tasks and the gates between them |
| [Architecture](docs/ARCHITECTURE.md) | Layers, dictation states and the speech engine |
| [Design](docs/DESIGN.md) | Screens, the artery line and the logo |
| [References](docs/REFERENCES.md) | Source code worth reading first |

## Want to help?

Start with [CONTRIBUTING.md](CONTRIBUTING.md). Found a security problem? Please [tell us privately](SECURITY.md) instead of opening an issue.

## Licence

Copyright © 2026 Soham Prabhudesai and the Rakta contributors.

Rakta is free software under the [GNU GPL](LICENSE), version 3 or any later version. Use it, change it, share it. If you share your version, you have to share its code under the same licence too. It comes with no warranty.

The projects we build on keep their own licences, listed in [THIRD-PARTY.md](THIRD-PARTY.md).
