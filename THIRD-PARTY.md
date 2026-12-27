# Third-party code and references

Bloodmap copies no third-party source.

## In the program

`bloodmap.exe` contains parts of the Blood standard library and runtime, from <https://github.com/anomalyco/blood>, under this licence:

    MIT License

    Copyright (c) 2026 Anomaly

    Permission is hereby granted, free of charge, to any person obtaining a copy
    of this software and associated documentation files (the "Software"), to deal
    in the Software without restriction, including without limitation the rights
    to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
    copies of the Software, and to permit persons to whom the Software is
    furnished to do so, subject to the following conditions:

    The above copyright notice and this permission notice shall be included in all
    copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
    IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
    FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
    AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
    LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
    OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
    SOFTWARE.

## Used at run time, not shipped here

- **[ViGEmBus](https://github.com/nefarius/ViGEmBus)** by Nefarius Software Solutions, BSD 3-Clause: the driver that provides the virtual Xbox pad. The user installs it. The project is retired and its last release is 1.22.0.
- hid.dll, cfgmgr32.dll, kernel32.dll, user32.dll, shell32.dll and advapi32.dll are parts of Windows.

## Learned from

- **[ViGEmClient](https://github.com/nefarius/ViGEmClient)**, MIT: the request numbers and structures come from its public header `BusShared.h`, and the order of the requests from its client code. The code here is written new.
- **[Linux `hid-dr.c`](https://github.com/torvalds/linux/blob/master/drivers/hid/hid-dr.c)** by Richard Walmsley and others, GPL-2.0-or-later: the facts of how the DragonRise motors are driven (the command bytes, and the odd value 10). No code was taken.
- A [2015 Linux patch](https://github.com/torvalds/linux/commit/18339f59c3a6698ee17d32970c9e1e450b16e7c3) for the same pad shows its report descriptor, whose shape one test uses.
- **[SDL](https://github.com/libsdl-org/SDL)** (Zlib) and **[SDL_GameControllerDB](https://github.com/mdqinc/SDL_GameControllerDB)** (Zlib): their entries for 0079:0006 are the basis of the built in button order.
- **[DS4Windows](https://github.com/Ryochan7/DS4Windows)**: the idea of opening the real pad for exclusive use to keep games away from it.
- **[bloodpad](https://github.com/tejasnafde/bloodpad)**, MIT, by the same owner: the project layout and the CI setup.
