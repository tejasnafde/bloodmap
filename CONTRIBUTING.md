# Contributing

Bloodmap is written in Blood **0.0.23**, the version CI uses. [AGENTS.md](AGENTS.md) has the layout, the debug loop and all the rules, for people as well as for coding agents.

## Before you push

```sh
blood check --all-errors
blood lint
blood test
blood build bloodmap.main -o out/bloodmap
```

These run on any system, but the tests that call Windows are skipped elsewhere. On Windows, `tools\build.ps1 out\bloodmap.exe` builds the program with its manifest, as CI does.

`tools\test-tray.ps1` is for CI: it changes the real "Start with Windows" value.

## What CI proves

[CI](.github/workflows/ci.yml) runs on every pull request:

- Check, tests, lint and build on Windows Server 2025, and a replay of every file in `recordings` gives the expected result.
- With the ViGEmBus driver and a fake pad, on Windows 11 and Windows Server 2025: the commands for scripts and the tray.
- On Windows 11 only: what the fake pad sends comes out through XInput, the way games read it.

It does not prove that a real pad, a rumble motor or a game works. If you tried one of those, say in the pull request what you used and what you saw.

## Main rules

- No busy polling, no extra threads, no GUI toolkit.
- `lib/remap` stays free of Windows calls, so that its tests run anywhere.
- Do not copy code from other remappers or drivers. Name what you learned from in [THIRD-PARTY.md](THIRD-PARTY.md).
- The README says what ran on real hardware and what did not. Keep it true.
- Plain words, no em dashes, no emoji. Merge, never rebase.

Report security problems as [SECURITY.md](SECURITY.md) says, not in an issue.
