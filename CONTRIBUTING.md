# Contributing to Rakta

Rakta is at an early stage, and the plan is worked through in order. Before you write code, comment on an [issue](https://github.com/sohamprabhudesai/rakta/issues) or open one, so nobody does the same work twice.

## Before you start

- Read [the plan](docs/PLAN.md) and [the architecture](docs/ARCHITECTURE.md).
- Work on the current stage. Later stages wait until the gate before them has passed on real hardware.
- Ask in an issue before adding a dependency or changing the pinned Blood version.

## Making a change

1. Branch from `main`. Name the branch after the change, such as `feat/mic-capture` or `fix/clipboard-restore`.
2. Keep the pull request to one task and link its issue with `Closes #123`.
3. Say how you tested it. Anything that uses the microphone, a permission or a phone needs a test on a real device.
4. Pull requests are squashed, so the title becomes the commit message.

Titles follow [Conventional Commits](https://www.conventionalcommits.org):

| Prefix | For |
| --- | --- |
| `feat:` | Something new |
| `fix:` | A bug fix |
| `docs:` | Documentation only |
| `test:` | Tests only |
| `refactor:` | No change in behaviour |
| `build:`, `ci:`, `chore:` | Tooling and housekeeping |

## Rules for the code

- App logic goes in `core/`, with tests and no system calls. Native code only talks to the system.
- Never log transcripts, audio or anything from a password field.
- Use only the colours, sizes and shadows in `design/tokens.json`.
- Respect Reduce Motion.
- If you copy code from another project, check that its licence works with the GPL and keep its notice in `THIRD-PARTY.md`.

## Licence

Rakta is under the [GNU GPL](LICENSE), version 3 or any later version. You keep the copyright to what you contribute, and by opening a pull request you agree to share it under the same licence.

## Conduct

Everyone taking part is expected to follow the [code of conduct](CODE_OF_CONDUCT.md).
