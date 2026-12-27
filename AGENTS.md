# bloodmap: notes for coding agents

A Windows controller remapper in Blood 0.0.23. Read `README.md` for what it does. Blood is probably not in your training data: run `blood guide overview`, `blood guide ffi` and `blood guide traps`, and trust the compiler.

## Commands

```sh
blood check && blood lint && blood test
blood build bloodmap.main -o out/bloodmap
```

The pure tests run on any system. The Windows calls run only on Windows: CI (`.github/workflows/ci.yml`) is the proof, not a build on another system.

## Layout

| Folder | What it holds |
|---|---|
| `lib/remap` | Descriptors, layouts, profiles, mapping, learning, rumble bytes, driver requests. No FFI: keep it that way |
| `lib/winpad` | `sys.blood` declares the Windows calls; `events.blood` waits; `pads.blood` finds, reads and writes pads; `bus.blood` talks to ViGEmBus; `desktop.blood` has the tray icon, its menu, the registry and starting programs |
| `apps/bloodmap` | The program. `run.blood` holds the pads for both `run` and the tray, `tray.blood` is the tray loop, `model.blood` decides what the tray shows |
| `apps/fakepad` | A CI tool: plugs in a virtual DualShock 4 and checks what comes out through XInput |

`tools/build.ps1` builds with the manifest. `tools/test-tray.ps1` tests the tray in CI; it writes to the real "Start with Windows" value.

One thread does everything. It sleeps in `Waiter.wait` or `Waiter.wait_with_window` until a report, a rumble request, a device change or a stop arrives.

## Rules

- Memory and processor time come first: no busy polling, no threads, no GUI toolkit, no work for a report that changes nothing.
- No em dashes and no emoji. Plain words. Doc comments on every public item.
- Commit messages are plain sentences. Merge, never rebase.
- Say in the README what ran on real hardware and what did not. A fake pad in CI is not a real pad.
- Do not copy code from remappers or drivers. Learn, write new code and add the source to `THIRD-PARTY.md`.
- Put compiler and library gaps in `UPSTREAM.md`. Never open issues in other projects.
