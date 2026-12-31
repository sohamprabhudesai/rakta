# Rakta

A private dictation app for Mac, then Android, written in Blood.

Hold Fn, speak, let go, and the words appear in the app you are using. Speech is recognised on your device.

> **Status: early development.** There is no download yet, but you can [build the Mac app](docs/MAC-APP.md). The current work is [stage 0](https://github.com/sohamprabhudesai/rakta/milestone/1), which tests the riskiest parts on real devices.

![Design for the Rakta home window](design/screens/Main.png)

*This is a design, not a screenshot. The dictations in it are samples.*

## What it will do

- Recognise speech on the device with [TinyASR](https://github.com/dkaraush/tinyasr).
- Make no network requests except model downloads, update checks and servers you add yourself.
- Save every transcript before inserting it, so words are not lost.
- Never type into, read or log password fields.

## How it is built

Rakta is written in [Blood](https://blood-lang.org), with small native shells for macOS and Android. Blood is pre-alpha, so the version is pinned to 0.0.28.

| Read | For |
| --- | --- |
| [Plan](docs/PLAN.md) | Stages, tasks and the gates between them |
| [Architecture](docs/ARCHITECTURE.md) | Layers, dictation states and the speech engine |
| [Design](docs/DESIGN.md) | Screens, the artery line and the logo |
| [References](docs/REFERENCES.md) | Source code worth reading first |

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Report security problems [privately](SECURITY.md).

## Licence

No licence has been chosen yet. Until one is added, the code is public to read but not licensed for reuse.
