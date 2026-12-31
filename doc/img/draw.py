# SPDX-License-Identifier: MIT
"""Draws the pictures of the boards and of the pairing codes: python doc/img/draw.py

The parts are where they are on Nordic's nRF52840 dongle (PCA10059) and on the common ESP32-C6 mini board,
both with the USB plug to the right."""
from pathlib import Path

HERE = Path(__file__).parent
INK, SOFT, BLUE, GREEN, RED = "#1f2933", "#52606d", "#1769aa", "#1a8f3c", "#c62828"


def text(x, y, value, size=17, color=INK, weight="normal", anchor="middle"):
    return f'<text x="{x}" y="{y}" font-size="{size}" fill="{color}" font-weight="{weight}" text-anchor="{anchor}">{value}</text>'


def page(name, width, height, title, body):
    (HERE / f"{name}.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}" width="{width}" height="{height}" role="img" '
        f'font-family="Segoe UI, Helvetica, Arial, sans-serif">\n<title>{title}</title>\n<defs>'
        '<marker id="tip" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse">'
        f'<path d="M0 0L10 5L0 10z" fill="{SOFT}"/></marker>'
        '<radialGradient id="shine"><stop offset="0" stop-color="#fff"/><stop offset=".45" stop-color="#fff" stop-opacity=".7"/>'
        '<stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>'
        '<radialGradient id="glow"><stop offset="0" stop-color="#ff5252"/><stop offset="1" stop-color="#ff5252" stop-opacity="0"/></radialGradient>'
        '<radialGradient id="cool"><stop offset="0" stop-color="#4aa8ff"/><stop offset="1" stop-color="#4aa8ff" stop-opacity="0"/></radialGradient>'
        f'</defs>\n<rect x="1" y="1" width="{width - 2}" height="{height - 2}" rx="14" fill="#fff" stroke="#d9e2ec" stroke-width="2"/>\n'
        + "\n".join(body) + "\n</svg>\n", encoding="utf-8", newline="\n")


def dongle(lamp="#eceff1", halo=None, status="#cfd8dc", press=None):
    """The board from x 180 to 660 and y 130 to 270."""
    parts = ['<path d="M190 130H505L530 146H660V254H530L505 270H190Q180 270 180 260V140Q180 130 190 130Z" fill="#17567f"/>']
    for y, long in ((160, True), (184, False), (204, False), (228, True)):
        parts.append(f'<rect x="{570}" y="{y}" width="{82 if long else 72}" height="13" fill="#d8a848"/>')
    parts += [f'<rect x="{x}" y="{y}" width="16" height="12" fill="#d8a848"/>' for x in range(236, 500, 29) for y in (130, 258)]
    parts.append('<rect x="332" y="166" width="70" height="70" rx="3" fill="#263238"/>')
    # RESET is pressed from the end of the board, SW1 from above
    parts.append('<rect x="220" y="172" width="12" height="20" fill="#d7ccc8"/><rect x="231" y="162" width="30" height="40" rx="2" fill="#546e7a"/>')
    parts.append(text(246, 219, "RESET", 11, "#fff"))
    parts.append(f'<rect x="272" y="158" width="38" height="48" rx="3" fill="#546e7a"/><ellipse cx="291" cy="182" rx="13" ry="17" fill="{"#ffd54f" if press else "#f5f0e1"}"/>')
    parts.append(text(291, 219, "SW1", 11, "#fff"))
    if halo:
        parts.append(f'<circle cx="480" cy="166" r="46" fill="url(#{halo})"/>')
    parts.append(f'<rect x="470" y="160" width="20" height="12" rx="2" fill="{lamp}" stroke="#fff"/>')
    parts.append(f'<rect x="470" y="236" width="20" height="10" rx="2" fill="{status}" stroke="#fff"/>')
    return parts


def callout(x1, y1, x2, y2):
    return f'<path d="M{x1} {y1}L{x2} {y2}" stroke="{SOFT}" stroke-width="2" fill="none" marker-end="url(#tip)"/>'


def note(x, y, head, line, color=INK, anchor="middle"):
    return [text(x, y, head, 18, color, "bold", anchor), text(x, y + 22, line, 15, SOFT, anchor=anchor)]


USB = text(612, 288, "USB plug", 14, SOFT)

page("light", 780, 370, "Light dongle: the colour LED near the USB plug is the lamp, the round button SW1 switches it", [
    text(390, 36, "The light", 22, INK, "bold"),
    *dongle("#ffffff", "shine", "#43d15f"), USB,
    *note(520, 74, "This LED is the lamp", "White when on, dark when off", BLUE), callout(500, 104, 484, 152),
    *note(210, 74, "Press the round button", "Switches the lamp on and off", BLUE), callout(262, 104, 286, 158),
    *note(430, 325, "Green LED: the connection", "Steady when paired, a short blink each second when not", GREEN), callout(464, 304, 477, 252),
])

page("button", 780, 370, "Button dongle: the round button SW1 is the push button, the colour LED is blue while it is pressed", [
    text(390, 36, "The button", 22, INK, "bold"),
    *dongle("#4aa8ff", "cool", "#43d15f", True), USB,
    *note(210, 74, "This is the push button", "Once, twice, three times, or long", BLUE), callout(262, 104, 286, 158),
    *note(520, 74, "Blue while you press", "The dongle noticed it", BLUE), callout(500, 104, 484, 152),
    *note(430, 325, "Green LED: the connection", "Steady when paired, a short blink each second when not", GREEN), callout(464, 304, 477, 252),
])

page("flash", 780, 330, "Before flashing: push the RESET button towards the USB plug, the colour LED then fades in and out in red", [
    text(390, 36, "Ready to flash", 22, INK, "bold"),
    *dongle("#ff5252", "glow"), text(612, 288, "in the computer", 14, SOFT),
    '<path d="M130 182H212" stroke="#c62828" stroke-width="7"/><path d="M204 168L222 182L204 196z" fill="#c62828"/>',
    *note(20, 74, "1. Push RESET sideways", "With a fingernail, from the end towards the USB plug", RED, "start"), callout(170, 104, 172, 164),
    *note(560, 74, "2. Red, fading in and out", "Now it can be flashed", RED), callout(520, 104, 488, 152),
])


def c6(lamp="#eceff1", halo=None, status="#cfd8dc", press=None):
    """The ESP32-C6 mini board from x 220 to 548 and y 125 to 352, without soldered pins."""
    parts = ['<rect x="220" y="125" width="328" height="227" rx="4" fill="#20262b"/>']
    parts += [f'<circle cx="{240 + 32 * i}" cy="{y}" r="9" fill="#d8a848"/><circle cx="{240 + 32 * i}" cy="{y}" r="4" fill="#fff"/>'
              for i in range(10) for y in (137, 340)]
    parts.append('<rect x="229" y="177" width="20" height="88" rx="2" fill="#e8a0a0"/>')
    parts.append('<path d="M356 188L406 238L356 288L306 238Z" fill="#6b747b"/>' + text(356, 243, "C6", 16, "#fff"))
    for y, name, color in ((181, "BOOT", "#ffd54f" if press else "#f5f0e1"), (295, "RST", "#f5f0e1")):
        parts.append(f'<rect x="421" y="{y - 27}" width="26" height="54" rx="2" fill="#8d99a3"/><ellipse cx="434" cy="{y}" rx="9" ry="14" fill="{color}"/>')
        parts.append(text(434, y + (44 if y < 200 else -34), name, 11, "#fff"))
    parts.append('<rect x="469" y="180" width="112" height="116" rx="8" fill="#b0bec5" stroke="#78909c"/>')
    if halo:
        parts.append(f'<circle cx="359" cy="167" r="46" fill="url(#{halo})"/>')
    parts.append(f'<rect x="348" y="156" width="22" height="22" rx="2" fill="{lamp}" stroke="#90a4ae"/>')
    parts.append(f'<rect x="529" y="155" width="10" height="18" rx="2" fill="{status}" stroke="#fff"/>')
    return parts


C6_STATUS = [*note(600, 398, "Small blue LED: the connection", "Steady when paired, a short blink each second when not", BLUE),
             f'<path d="M640 376V164H546" stroke="{SOFT}" stroke-width="2" fill="none" marker-end="url(#tip)"/>', text(525, 245, "USB", 14, INK)]

page("c6-light", 860, 440, "Light on an ESP32-C6 mini board: the colour LED is the lamp, the BOOT button switches it", [
    text(430, 36, "The light, on an ESP32-C6 board", 22, INK, "bold"),
    *c6("#ffffff", "shine", "#4aa8ff"), *C6_STATUS,
    *note(270, 74, "This LED is the lamp", "White when on, dark when off", BLUE), callout(300, 104, 346, 154),
    *note(540, 74, "Press BOOT", "Switches the lamp on and off", BLUE), callout(500, 104, 444, 160),
    *note(170, 398, "RST only restarts", "It does not switch anything", SOFT), callout(250, 380, 424, 306),
])

page("c6-button", 860, 440, "Button on an ESP32-C6 mini board: BOOT is the push button, the colour LED is blue while it is pressed", [
    text(430, 36, "The button, on an ESP32-C6 board", 22, INK, "bold"),
    *c6("#4aa8ff", "cool", "#4aa8ff", True), *C6_STATUS,
    *note(270, 74, "Blue while you press", "The board noticed it", BLUE), callout(300, 104, 346, 154),
    *note(540, 74, "BOOT is the push button", "Once, twice, three times, or long", BLUE), callout(500, 104, 444, 160),
    *note(170, 398, "RST only restarts", "It sends nothing", SOFT), callout(250, 380, 424, 306),
])


def box(x, y, width, height, head, lines, fill="#f0f4f8", stroke="#9fb3c8"):
    parts = [f'<rect x="{x}" y="{y}" width="{width}" height="{height}" rx="10" fill="{fill}" stroke="{stroke}" stroke-width="2"/>',
             text(x + width / 2, y + 28, head, 17, INK, "bold")]
    return parts + [text(x + width / 2, y + 52 + 20 * i, line, 14, SOFT) for i, line in enumerate(lines)]


page("codes", 860, 400, "The computer makes a random code once. It goes into the device, onto a label and into the private list. The label or the list is used for pairing", [
    text(430, 36, "Where a pairing code goes", 22, INK, "bold"),
    *box(30, 160, 220, 92, "unit.sh new light", ["Makes a random code, once", "for each dongle or board"], "#e3f2fd", "#1769aa"),
    *box(330, 70, 230, 92, "In the device", ["Flashed with the firmware.", "Holds a check value, not the code"]),
    *box(330, 180, 230, 72, "On a label", ["QR code to stick on the device"]),
    *box(330, 270, 230, 92, "In the private list", ["Google Drive, never in Git.", "Bought devices go there too"]),
    *box(640, 160, 190, 92, "Pairing", ["The server gets the code", "and lets the device in"], "#e8f5e9", "#1a8f3c"),
    callout(250, 195, 324, 120), callout(250, 207, 324, 214), callout(250, 220, 324, 310),
    callout(560, 214, 634, 207), callout(560, 310, 634, 226),
    f'<path d="M560 116L634 188" stroke="{SOFT}" stroke-width="2" stroke-dasharray="5 4" fill="none" marker-end="url(#tip)"/>',
])
