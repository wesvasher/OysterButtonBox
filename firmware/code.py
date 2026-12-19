# Oyster Button Box: one key switch that acts as the F19 key.
#
# Board: Waveshare RP2040-Zero running CircuitPython.
# Wiring: one leg of the key switch to GP29, the other to GND.
#
# Each click taps F19 once (press and release), so holding the switch never
# repeats the key. Oyster Button Helper on the Mac turns F19 into a press of
# Claude's voice mode button: click to start, click again to end.
# The board's LED glows while the switch is down.
#
# Needs no libraries: it sends keyboard reports straight to USB.

import time

import board
import digitalio
import keypad
import neopixel_write
import usb_hid

# --- Settings ----------------------------------------------------------------
KEY_PIN = board.GP29
# USB HID key codes: F13 = 0x68 ... F19 = 0x6E ... F24 = 0x73
KEY_CODE = 0x6E  # F19
LED_COLOR = (90, 0, 120)  # purple while the key is down, (red, green, blue)
# Change to "GRB" if the colour comes out wrong.
LED_ORDER = "RGB"
# -----------------------------------------------------------------------------

# keypad scans the pin in the background and debounces it for us.
# The pin is pulled up inside the chip; the switch connects it to GND.
keys = keypad.Keys((KEY_PIN,), value_when_pressed=False, pull=True)

keyboard = None
for device in usb_hid.devices:
    if device.usage_page == 0x01 and device.usage == 0x06:
        keyboard = device

led = digitalio.DigitalInOut(board.GP16)
led.direction = digitalio.Direction.OUTPUT


def set_led(color):
    values = dict(zip("RGB", color))
    neopixel_write.neopixel_write(led, bytearray(values[c] for c in LED_ORDER))


def tap_key():
    # Keyboard report: modifiers, reserved, then up to six keys held down.
    down = bytearray(8)
    down[2] = KEY_CODE
    try:
        keyboard.send_report(down)
        time.sleep(0.02)
        keyboard.send_report(bytearray(8))  # all keys up
    except OSError:
        pass  # USB not ready yet (just plugged in, or the computer is asleep)


set_led((0, 0, 0))
if keyboard is None:
    print("No USB keyboard device: is usb_hid turned off in boot.py?")
    while True:
        set_led((60, 0, 0))
        time.sleep(0.5)
        set_led((0, 0, 0))
        time.sleep(0.5)

while True:
    event = keys.events.get()
    if event:
        if event.pressed:
            tap_key()
        set_led(LED_COLOR if event.pressed else (0, 0, 0))
    time.sleep(0.002)
