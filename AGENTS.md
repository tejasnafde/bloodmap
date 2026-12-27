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
| `recordings` | What real pads sent, with the states games must get. CI replays them |
| `apps/bloodmap` | The program. `run.blood` holds the pads for both `run` and the tray, `tray.blood` is the tray loop, `model.blood` decides what the tray shows |
| `apps/fakepad` | A CI tool: plugs in a virtual DualShock 4 and checks what comes out through XInput |

`tools/build.ps1` builds with the manifest. `tools/test-tray.ps1` tests the tray in CI; it writes to the real "Start with Windows" value.

One thread does everything. It sleeps in `Waiter.wait` or `Waiter.wait_with_window` until a report, a rumble request, a device change or a stop arrives.

## Debug loop

No step needs a person, except pressing buttons once for a recording. Every command ends by itself, and the README lists the exit codes and the JSON.

1. **Doctor.** `scripts/dock.sh doctor --json` copies the newest build that passed CI to the Windows laptop and runs it there. The last line is the verdict, and its exit code names the first broken step.
2. **Record.** `scripts/dock.sh --keep --get pad.rec record pad.rec --for 30`. With somebody at the pad, `bloodmap learn --record pad.rec` records the answer to every question. Without anybody, use a file from `recordings`.
3. **Replay.** `bloodmap replay pad.rec --json` shows raw, pad and Xbox side of every report, on any system. `learn --from pad.rec` repeats the learning. `replay --to-driver` on Windows also reads the result back through XInput.
4. **Fix** the code or the profile, and keep the case: put the recording in `recordings`, run `tools/check-recordings.ps1 -Update`, and read the `.expected` file before you commit it.
5. **CI** proves it: push, and read the `ok` and `FAIL` lines. Then go back to 1 with the new build.

`dock.sh` works over SSH, in a session without a desktop. [Over SSH](README.md#over-ssh) says what that changes.

## Rules

- Memory and processor time come first: no busy polling, no threads, no GUI toolkit, no work for a report that changes nothing.
- No em dashes and no emoji. Plain words. Doc comments on every public item.
- Commit messages are plain sentences. Merge, never rebase.
- Say in the README what ran on real hardware and what did not. A fake pad in CI is not a real pad.
- Do not copy code from remappers or drivers. Learn, write new code and add the source to `THIRD-PARTY.md`.
- Put compiler and library gaps in `UPSTREAM.md`. Never open issues in other projects.
