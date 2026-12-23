# Contributing to Lidless

Thanks for stopping by. Lidless is deliberately tiny: one Swift file,
zero dependencies, no network calls.

## Ground rules

- Keep it light. A change that adds a dependency or a second source file
  needs a very good reason.
- Native first: system controls, system colours, system fonts.
  If it looks like a web page, it doesn't belong here.
- Honest state: never claim sleep is disabled without verifying `pmset`.
- Quitting must always restore normal sleep. No exceptions.

## Building

```bash
./install.sh
open ~/Applications/Lidless.app
```

Requires macOS 13+ and Xcode Command Line Tools.

## Bugs and ideas

Open an issue with your macOS version, what you expected, and what
happened. Screenshots of the panel help a lot.
