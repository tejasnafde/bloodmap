# bloodmap

Use any USB game controller as an Xbox 360 controller on Windows. It is a small background program, written in [Blood](https://github.com/anomalyco/blood), that sits next to the clock, without a runtime to install or a service.

Cheap pads often show up in Windows as a plain "USB joystick". Games that expect an Xbox pad ignore them, or get the buttons wrong. Bloodmap reads such a pad and presents a virtual Xbox 360 pad with the controls in the right places.

## Status

Early work. **Nobody has played a game with it yet.** What was tried:

| | Tried with |
|---|---|
| A real pad, 0079:0006 "USB Joystick" | On an x64 Windows 11 laptop (build 26300): found, layout read, virtual Xbox pad in XInput, everything centred while the pad was at rest. **No button was pressed yet** |
| In CI on every change: plugging in, reading, mapping, unplugging, plugging in again | A fake pad on Windows 11: a virtual DualShock 4, which Windows treats like any plain HID pad |
| The virtual Xbox pad | The real ViGEmBus 1.22.0 driver, read back through XInput, the way games do |
| Rumble from a game | Arrives at bloodmap. **No motor has run** |
| `learn` and `show` | The same fake pad, with a script in place of a person |
| Descriptors, profiles, mapping, learning, driver requests | Unit tests |
| The built in profile for 0079:0006 | **Not verified.** It is a researched guess, though the controls it names exist on the real pad |
| The tray | In CI on both Windows versions: starting, a second start, learning, pause, sleep and wake messages, start with Windows, quit. **Nobody has clicked the icon or put a computer to sleep with it yet** |
| A real game | **Not tried** |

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

### One program for both

Windows marks a program as either a console program or a window program. Bloodmap is a console program, so that a terminal waits for its commands and shows what they print. Its manifest asks Windows not to open a console window for a double click. **That needs Windows 11 24H2 or later.** Older versions show a console window for a moment before the tray starts.

### Options

| | |
|---|---|
| `--device 0079:0006` | Pick a pad by its id, for `learn` and `show` |
| `--wait` | `learn` keeps its window open at the end |
| `--profiles FOLDER` | Where profiles are. Normally `%APPDATA%\bloodmap` |
| `--verbose` | `run` prints rumble requests |
| `--seconds N` | `run` and `show` stop by themselves |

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
- Rumble works only for pads that use the DragonRise commands. There is no standard way for the others.
- No macros, turbo, layers, or keyboard and mouse output.
- Controls that a pad lists as an array of pressed buttons are not read. That is common for keyboards and rare for pads.

## Memory and processor time

Measured in CI on x64 Windows Server 2025, over 20 seconds each, with the fake pad:

| | Private memory | Working set | Processor time |
|---|---|---|---|
| No pad | 2.4 MB | 4.4 MB | none measured |
| One pad, untouched | 3.4 MB | 4.7 MB | 0 to 16 ms |
| One pad, stick moving all the time | 3.4 MB | 4.7 MB | 16 to 156 ms, under 1% of one core |

On the laptop, with the real pad at rest: 2.4 MB private, 5 MB working set, 94 ms of processor time in 15 seconds (0.6% of one core).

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

[AGENTS.md](AGENTS.md) has the layout and the rules, and [UPSTREAM.md](UPSTREAM.md) what came up with Blood itself.

Bloodmap talks to ViGEmBus directly instead of through ViGEmClient. That library is C++ and would have to be built and shipped along, while the driver needs only five kinds of request, each a few bytes long, all in its public header.

## Licence and credits

[MIT](LICENSE), the same licence as Blood. The virtual pad is the work of [ViGEmBus](https://github.com/nefarius/ViGEmBus) by Nefarius. [THIRD-PARTY.md](THIRD-PARTY.md) lists everything this was built with and learned from.
