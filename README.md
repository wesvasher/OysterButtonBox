# Oyster Button Box

A one-button USB key that starts and ends voice mode in the Claude app for Mac.
Build it from a Waveshare RP2040-Zero (or a compatible board) and any key switch.

Each click taps **F19**, a key that macOS and most apps don't use. **Oyster
Button Helper**, a small Mac menu bar app, catches F19 from any app and presses
Claude's voice mode button: click to start, click again to end. The board's LED
glows purple while the switch is down.

This is an independent project, not made or endorsed by Anthropic.

## What you need

- An RP2040-Zero board and a USB-C cable that carries data, not just power
- A key switch or any push button, and two wires
- A Mac with macOS 13 or later and the Claude desktop app

Other RP2040 boards can work if they run CircuitPython, but their pins differ:
see [Changing it](#changing-it).

## Download

Get both files from the
[Releases page](https://github.com/wesvasher/OysterButtonBox/releases/latest):

- **code.py**: the program for the board
- **Oyster-Button-Helper-*.dmg**: the Mac app

## Wiring

Unplug the board from USB first.

| Key switch | RP2040-Zero |
|------------|-------------|
| one leg    | GP29        |
| other leg  | GND         |

The legs can go either way round. No resistor is needed: the pin's pull-up is
turned on inside the chip.

## Set up the board

1. Hold BOOT while plugging in the board. A drive called `RPI-RP2` appears.
2. Copy the CircuitPython `.uf2` for the **Waveshare RP2040-Zero** onto it, from
   <https://circuitpython.org/board/waveshare_rp2040_zero/>. The drive comes
   back as `CIRCUITPY`. (Skip this if the board already runs CircuitPython.)
3. Copy `code.py` onto `CIRCUITPY`, replacing the one there. If you've used the
   board for something else, save a copy of the old one first. No `lib` folder
   is needed.

The board starts working as soon as the file is saved. The first time it's
plugged in, macOS may open the Keyboard Setup Assistant: close it, there is
nothing to set up.

## Install the Mac app

Try without it first: set Claude's own voice shortcut to F19 by pressing the
button while the shortcut is recording. If that starts and ends voice mode
everywhere you need it, you don't need the app.

1. Open the DMG and drag **Oyster Button Helper** into **Applications**.
2. Open it. macOS will say it can't verify the app, because it isn't notarized
   by Apple.
3. Go to **System Settings > Privacy & Security**, scroll down, and click
   **Open Anyway**.
4. Turn on **Oyster Button Helper** in **System Settings > Privacy & Security >
   Accessibility**. It needs this to press the button in Claude's window.
5. Take F19 off Claude's own shortcut settings. Otherwise both may act on the
   same press, and one could undo the other.
6. Click the microphone icon in the menu bar and choose **Start at Login**.

**Updating:** quit the app, replace it in Applications, then remove it from the
Accessibility list with **-** and add it again.

**Uninstalling:** turn off Start at Login, quit the app from its menu, and move
it to the Trash.

## Changing it

Settings are at the top of `code.py`:

| To change | Edit |
|-----------|------|
| The pin | `KEY_PIN`, e.g. `board.GP14` |
| The key | `KEY_CODE`: F13 is `0x68`, F14 `0x69` ... F19 `0x6E` ... F24 `0x73` |
| The LED pin (`GP16` on the RP2040-Zero) | `board.GP16` in the `led =` line |
| The LED colour | `LED_COLOR`; set `LED_ORDER = "GRB"` if the colour comes out wrong |

## If something is off

| Problem | Fix |
|---------|-----|
| LED doesn't light when pressed | Check both switch wires; GP29 is on the row of pins marked 26-29 |
| LED blinks red | Keyboard support is turned off: delete any `boot.py` on `CIRCUITPY` that disables `usb_hid`, then unplug and replug |
| LED lights but Claude does nothing | Click the app's menu bar icon: it says whether it has Accessibility access. **Show Log** lists each press |
| Voice mode starts and ends straight away | Claude's own shortcut is also set to F19: take it off |
| Log says "no voice button found" | Claude's window must be open, not minimized. If it is, Claude may have renamed the button: please open an issue with the voice button's name |

The log is `~/Library/Logs/OysterButtonHelper.log`. It can include chat titles
from Claude's window, so check it before sharing it.

## Build it yourself

With Xcode's command line tools installed, `helper/build.sh` builds the app and
installs it in `~/Applications`, and `scripts/make-dmg.sh` makes the DMG. The
names of the buttons it presses are at the top of `helper/main.swift`. To list
the buttons it can see, without pressing any:

```bash
~/Applications/"Oyster Button Helper.app"/Contents/MacOS/OysterButtonHelper --list
```

## License

[MIT](LICENSE)
