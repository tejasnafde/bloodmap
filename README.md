# bloodmap

[![CI](https://github.com/tejasnafde/bloodmap/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/tejasnafde/bloodmap/actions/workflows/ci.yml)

Use any USB game controller as an Xbox 360 controller on Windows. It is a small background program, written in [Blood](https://github.com/anomalyco/blood) 0.0.23, that sits next to the clock, without a runtime to install or a service.

Cheap pads often show up in Windows as a plain "USB joystick". Games that expect an Xbox pad ignore them, or get the buttons wrong. Bloodmap reads such a pad and presents a virtual Xbox 360 pad with the controls in the right places.

## Status

Early work. It has been tested on Windows 11 with one game, [Voidstrike](https://github.com/tejasnafde/voidstrike). What was tried:

| | Tried with |
|---|---|
| A real pad, 0079:0006 "USB Joystick" | On an x64 Windows 11 laptop (build 26300): found, layout read, virtual Xbox pad in XInput, everything centred while the pad was at rest. Its owner pressed every control for `learn`, then played Voidstrike with it |
| In CI on every change: plugging in, reading, mapping, unplugging, plugging in again | A fake pad on Windows 11: a virtual DualShock 4, which Windows treats like any plain HID pad |
| The virtual Xbox pad | The real ViGEmBus 1.22.0 driver, read back through XInput, the way games do |
| Rumble from a game | Arrives at bloodmap. **No motor has run** |
| `learn` and `show` | The same fake pad, with a script in place of a person |
| Descriptors, profiles, mapping, learning, driver requests | Unit tests |
| The built in profile for 0079:0006 | `learn` on that real pad gave the same 20 controls. The rumble commands are **not verified** |
| The tray | In CI on both Windows versions: starting, a second start, learning, pause, sleep and wake messages, start with Windows, quit. **Nobody has looked at the icon, clicked it, or put a computer to sleep with it yet** |
| The commands for scripts | In CI with the fake pad, and `doctor`, `show`, `record` and `run` over SSH on that laptop with the real pad at rest |
| A real game | [Voidstrike](https://github.com/tejasnafde/voidstrike), on Windows 11 with that pad and v0.2.0. The game's log shows it using the virtual Xbox pad, and a full left trigger pull launching a missile |

The Windows 11 machine in CI is an ARM one that emulates x64.

## Install

1. Install the [ViGEmBus driver](https://github.com/nefarius/ViGEmBus/releases/tag/v1.22.0), if it is not there yet. It provides the virtual pad. The project is retired, but 1.22.0 works on Windows 11.
2. Download `bloodmap.exe` from the [releases](https://github.com/tejasnafde/bloodmap/releases) and put it in any folder. It is not signed, so Windows may ask before it runs.

Bloodmap needs no administrator rights.

## Use

Double click `bloodmap.exe`. It sits in the notification area next to the clock, maybe behind the small arrow, and every pad with a profile is now an Xbox pad. No window opens.

| Icon | |
|---|---|
| Green, with a d-pad and buttons | A pad is being remapped |
| Amber, with two bars | Paused |
| Grey, with a line through it | No pad, or none with a profile |

Click the icon for the menu:

![The bloodmap menu: the pad and its profile, Pause, Learn this pad, Open profiles folder, Start with Windows, Quit](docs/tray-menu.png)

This picture is from the CI test on Windows 11, with the fake pad. The menu has:

- the pads that are plugged in, and which profile each one uses
- **Pause** removes the virtual pads until **Resume**
- **Learn this pad** opens a window that asks for each control, and uses the new profile when that window closes
- **Open profiles folder**
- **Start with Windows**, for your account only
- **Quit**

Remapping stops while the menu is open: the virtual pads rest until it closes. A second double click does not start a second bloodmap; the first one says that it is there.

### In a terminal

```powershell
.\bloodmap.exe          # the same as a double click; the terminal is free at once
.\bloodmap.exe list     # which pads are there, with their ids
.\bloodmap.exe learn    # press each control when asked; saves a profile
.\bloodmap.exe show     # move things: what the pad sends, and what games get
.\bloodmap.exe run      # the virtual Xbox pad is there until Ctrl+C
```

`bloodmap stop` ends a bloodmap that runs in the tray or in another terminal. Only one runs at a time.

Bloodmap picks up pads that are plugged in later. A pad without a profile is left alone, except 0079:0006, which has a built in one. It reads profiles when a pad arrives, so after editing one, choose Pause and Resume.

In `learn`, let go of everything first. A control you do not touch for ten seconds is skipped.

Start bloodmap before the game: many games look for controllers only once.

### For scripts and agents

```powershell
.\bloodmap.exe doctor --json                  # is everything there, and does a virtual pad reach games?
.\bloodmap.exe run --json --until-idle 10     # one JSON object on each line; ends when nothing moves
.\bloodmap.exe record pad.rec --for 20        # what the pad sends, as a text file
.\bloodmap.exe replay pad.rec --json          # what games would get from it, on any system
.\bloodmap.exe replay pad.rec --to-driver     # the same on a virtual pad, read back through XInput
.\bloodmap.exe learn --from pad.rec           # learn from a recording made with: learn --record pad.rec
```

No command waits for a key, except `learn --wait`. `run` and `show` go on until they are stopped, unless `--for` or `--until-idle` ends them.

| Exit code | |
|---|---|
| 0 | All went well |
| 1 | Something failed; the message says what |
| 2 | Wrong command line |
| 3 | No such pad is plugged in, or it cannot be opened |
| 4 | The ViGEmBus driver does not work |
| 5 | Another bloodmap is running |
| 6 | The pad has no profile, or one with a mistake |
| 7 | The virtual pad does not show up in XInput |

Every JSON line has an `event`. `ms` counts from the start.

| `event` | From | |
|---|---|---|
| `device` | `list`, `doctor` | A pad, its profile and `why` that one; `doctor` adds every control with its place in the report |
| `found`, `gone` | `run` | A pad got or lost its virtual pad |
| `report` | `run`, `show`, `replay` | `raw` bytes, the `pad` side, and the `xbox` side |
| `sent` | `run`, `replay --to-driver` | A state the driver took |
| `rumble` | `run` | A game asked for `strong` and `weak`, 0 to 255 |
| `problem`, `driver_error` | `run`, `show` | What is wrong, in words |
| `program`, `driver`, `xinput`, `verdict` | `doctor` | The checks; `verdict` comes last and has the exit code |
| `end` | `list`, `show`, `run`, `replay` | The last line, with the `reason`: `time`, `idle`, `stopped`, `gone` or `done` |

A recording is a text file with every control's place in the report, and each report that differs from the one before it. Windows does not give programs the report descriptor itself, so the file has what Windows made of it.

`doctor` plugs in a virtual pad for a moment, unless bloodmap runs already.

### Over SSH

`scripts/dock.sh` copies a build to a Windows computer, runs one command there with a time limit, and prints the result. `BLOODMAP_HOST` and `BLOODMAP_HOME` choose the computer and the Windows profile.

A program started over SSH runs in session 0, away from the desktop. Tried on the Windows 11 laptop with the real pad:

- **Works:** finding and reading the pad, the ViGEmBus driver, and virtual pads, which appear in XInput. So `doctor`, `list`, `show`, `record`, `replay` and `run` all work.
- **Does not work:** the tray. `bloodmap tray` says so and ends with exit code 1, because nobody would see its icon.
- **Not tried:** a tray that runs on the desktop at the same time. By design `run` over SSH then ends with exit code 5, and `bloodmap stop` cannot end the tray of another user.

### One program for both

Windows marks a program as either a console program or a window program. Bloodmap is a console program, so that a terminal waits for its commands and shows what they print. Its manifest asks Windows not to open a console window for a double click. **That needs Windows 11 24H2 or later.** Older versions show a console window for a moment before the tray starts.

### Options

| | |
|---|---|
| `--device 0079:0006` | Pick a pad by its id, for `learn` and `show` |
| `--wait` | `learn` keeps its window open at the end |
| `--profiles FOLDER` | Where profiles are. Normally `%APPDATA%\bloodmap` |
| `--verbose` | `run` prints rumble requests |
| `--for N`, `--until-idle N` | Stop after N seconds, or after N seconds without a change |

## The game sees two controllers

Windows still shows the real pad next to the virtual one. Most games that want an Xbox pad ignore the real one. A game that reads both may move twice.

Bloodmap cannot hide the real pad. Opening it for exclusive use, the only way without another driver, was tried: Windows keeps every pad open itself and refuses with error 32, on Windows 11 and on Server 2025. What helps:

- Choose the Xbox controller in the game's settings, or switch off "generic" or "DirectInput" controllers. In Steam, leave Steam Input off for the real pad.
- Install [HidHide](https://github.com/nefarius/HidHide), a separate driver. Hide the pad in it and add `bloodmap.exe` to its list of allowed programs. This combination has not been tried.

## Profiles

One text file for each kind of pad, named after its vendor and product id, such as `%APPDATA%\bloodmap\0079-0006.profile`. `learn` writes it. `bloodmap profile 0079:0006` prints the one in use, which is a good start for your own.

```ini
device = 0079:0006        # required
name = My pad
verified = yes            # yes once you checked it

a = button 3              # xbox control = physical control
lt = button 7             # a button as a trigger: all or nothing
rt = axis rz              # an analog trigger that rests at one end
dpad_up = hat up
left_x = axis x
left_y = axis y invert    # Xbox sticks count upward, most pads downward
right_x = axis z.2        # the second of two axes that are both called z
rb = axis slider+         # half an axis as a button

left_deadzone = 0.10      # 0 to 0.9 of the stick's travel
right_deadzone = 0.10
trigger_deadzone = 0.05
rumble = dragonrise       # or none
```

- **Xbox controls:** `a b x y lb rb lt rt back start ls rs guide dpad_up dpad_down dpad_left dpad_right left_x left_y right_x right_y`. Leave one out, or write `none`, and it stays at rest.
- **Physical controls:** `button N` from 1; `hat up`, `down`, `left` or `right`; `axis` with `x y z rx ry rz slider dial wheel accelerator brake`. After an axis, `+` or `-` takes one half and `invert` turns it around. When a pad has several axes with one name, `z` is the last of them, and `z.1` and `z.2` pick one.

A mistake in a file is reported with its line, and the pad is not used until it is fixed.

### The generic pad 0079:0006

This DragonRise pad is sold under many names. The built in button order agrees with several SDL mappings for the same id. The right stick is the weak spot: the pad is known to describe two axes with the same name, and versions differ. On the one that was tried, Windows reports only one of the two, and it rests in the middle as a stick should. If anything is wrong, run `bloodmap learn`. If the pad has an Analog or Mode button, switch its light on first: without it, such pads usually send the left stick as the d-pad.

Its rumble uses the commands known from the Linux driver. They have not run on a real pad from here.

## Limits

- Up to four pads at once, as in XInput.
- Pads that games see as Xbox controllers already are left alone.
- While Start or the gamepad keyboard of Windows 11 is open, Windows gives no other program anything from a pad, and so neither from the virtual one. The Guide button opens Start on the desktop. Seen in CI on build 26200.
- Rumble works only for pads that use the DragonRise commands. There is no standard way for the others.
- No macros, turbo, layers, or keyboard and mouse output.
- Controls that a pad lists as an array of pressed buttons are not read. That is common for keyboards and rare for pads.

## Memory and processor time

Measured in CI on x64 Windows Server 2025, over 20 seconds each, with the fake pad:

| | Private memory | Working set | Processor time |
|---|---|---|---|
| In the tray, no pad | 3.7 MB | 11.6 MB | none measured |
| In the tray, one pad, untouched | 4.7 MB | 11.9 MB | 31 to 109 ms, about 0.5% of one core |
| `run`, no pad | 3.4 MB | 9.3 MB | none measured |
| `run`, one pad, untouched | 4.4 MB | 9.5 MB | 16 to 47 ms |
| `run`, one pad, stick moving all the time | 4.4 MB | 9.5 MB | up to 297 ms, about 1.5% of one core |

Version 0.1.0, without the tray and `doctor`, needed 2.4 MB without a pad. The rest is what the Windows libraries for the desktop and XInput take; most of the working set is shared with other programs. These numbers have not been measured on the laptop yet.

Windows counts processor time in steps of about 16 ms. A console window, when there is one, is a separate program with its own memory. That server has no driver for Xbox pads, so the last step into XInput is missing from these numbers; it happens outside bloodmap.

One thread sleeps until Windows has a report, a rumble request or a device change. Reports that change nothing go no further.

## Work on it

```sh
blood check
blood test
blood lint
blood build bloodmap.main -o bloodmap
```

On Windows, `tools\build.ps1` builds the program and adds the manifest. A plain `blood build` leaves it out, and then a double click shows a console window for a moment.

[CONTRIBUTING.md](CONTRIBUTING.md) says what to run before a pull request and what CI proves. [AGENTS.md](AGENTS.md) has the layout and the rules, and [UPSTREAM.md](UPSTREAM.md) what came up with Blood itself.

Bloodmap talks to ViGEmBus directly instead of through ViGEmClient. That library is C++ and would have to be built and shipped along, while the driver needs only five kinds of request, each a few bytes long, all in its public header.

## Licence and credits

[MIT](LICENSE), the same licence as Blood. The virtual pad is the work of [ViGEmBus](https://github.com/nefarius/ViGEmBus) by Nefarius. [THIRD-PARTY.md](THIRD-PARTY.md) lists everything this was built with and learned from.
