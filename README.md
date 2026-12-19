# Oyster Button Box

One key switch on a Waveshare RP2040-Zero that acts as a USB keyboard's
**F19** key, for starting Claude's voice mode. F19 isn't used by macOS or most
apps, so it won't clash with anything.

Each click taps F19 once. **Oyster Button Helper**, a small Mac app in
`helper/`, catches F19 from any app and presses Claude's voice mode button: click to start voice mode, click again to end it. The board's LED
glows purple while the switch is down.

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
3. Copy `firmware/code.py` onto `CIRCUITPY`, replacing the one there. No
   `lib` folder is needed.

The board starts working as soon as the file is saved. The first time it's
plugged in, macOS may open the Keyboard Setup Assistant: close it, there is
nothing to set up.

## Set up the Mac helper

Try without the helper first: set Claude's own voice shortcut to F19 by
pressing the button while the shortcut is recording. If that starts and ends
voice mode everywhere you need it, skip this section.

1. Build and install it (needs Xcode's command line tools):
   `helper/build.sh`. It goes in `~/Applications/Oyster Button Helper.app`.
2. Open it. It has no window or Dock icon.
3. macOS asks to give it Accessibility access: allow it in System Settings >
   Privacy & Security > Accessibility. After a rebuild, remove it from that
   list and add it again.
4. Take F19 off Claude's own shortcut settings. Otherwise both may act on the
   same press, and one could undo the other.

To start it when you log in, add it in System Settings > General > Login Items
& Extensions. If you use a launch agent named
`~/Library/LaunchAgents/local.oysterbuttonbox.helper.plist` instead,
`helper/build.sh` restarts it after a rebuild.

To check it without pressing anything, run
`~/Applications/"Oyster Button Helper.app"/Contents/MacOS/OysterButtonHelper --list`:
it prints the buttons it can see in Claude's window and which one F19 would
press. Each press is logged in `~/Library/Logs/OysterButtonHelper.log`.

## Changing it

Settings are at the top of `code.py`:

| To change | Edit |
|-----------|------|
| The pin | `KEY_PIN`, e.g. `board.GP14` |
| The key | `KEY_CODE`: F13 is `0x68`, F14 `0x69` ... F19 `0x6E` ... F24 `0x73` |
| The LED colour | `LED_COLOR`; set `LED_ORDER = "GRB"` if the colour comes out wrong |

## If something is off

| Problem | Fix |
|---------|-----|
| LED doesn't light when pressed | Check both switch wires; GP29 is on the row of pins marked 26-29 |
| LED blinks red | Keyboard support is turned off: delete any `boot.py` on `CIRCUITPY` that disables `usb_hid`, then unplug and replug |
| LED lights but Claude does nothing | Check the helper is running and has Accessibility access, then read its log |
| Log says "no voice button found" | Claude's window must be showing a conversation. The log lists the buttons it saw: add the right name to `startLabels` or `stopLabels` in `helper/main.swift`, then rebuild |
| Voice mode starts but the button won't end it | Run `--list` during a voice call and add the end button's name to `stopLabels` |
