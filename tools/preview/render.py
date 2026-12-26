"""Draws the screens tools/preview/pocket.lua wrote down, as one contact sheet.

    python3 tools/preview/render.py shots.txt sheet.png [columns] [scale]

ComputerCraft's cells are 6x9 pixels; 128-159 are its 2x3 block characters.
"""
import sys
from PIL import Image, ImageDraw, ImageFont

PALETTE = ["f0f0f0", "f2b233", "e57fd8", "99b2f2", "dede6c", "7fcc19", "f2b2cc", "4c4c4c",
           "999999", "4c99b2", "b266e5", "3366cc", "7f664c", "57a64e", "cc4c4c", "111111"]
RGB = [tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) for c in PALETTE]


# ComputerCraft's font: code page 437 below 32, Latin-1 from 160.
LOW = "\0☺☻♥♦♣♠•◘○◙♂♀♪♫☼►◄↕‼¶§▬↨↑↓→←∟↔▲▼"


def shots(path):
    lines = open(path).read().split("\n")
    at = 0
    while at < len(lines):
        if lines[at].startswith("PALETTE "):
            for index, value in enumerate(lines[at].split()[1:]):
                if value != "000000":
                    RGB[index] = tuple(int(value[i:i + 2], 16) for i in (0, 2, 4))
            at += 1
        elif lines[at].startswith("SHOT "):
            name = lines[at][5:]
            width, height = map(int, lines[at + 1].split())
            rows = [lines[at + 2 + y].split(" ") for y in range(height)]
            yield name, width, height, rows
            at += 2 + height
        else:
            at += 1


def draw(width, height, rows, scale):
    cw, ch = 6 * scale, 9 * scale
    image = Image.new("RGB", (width * cw, height * ch))
    pen = ImageDraw.Draw(image)
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf",
                              int(8.2 * scale))
    for y, (chars, fores, backs) in enumerate(rows):
        for x in range(width):
            code = int(chars[x * 2:x * 2 + 2], 16)
            fore, back = RGB[int(fores[x], 16)], RGB[int(backs[x], 16)]
            left, top = x * cw, y * ch
            pen.rectangle([left, top, left + cw - 1, top + ch - 1], fill=back)
            if 128 <= code < 160:
                for bit in range(5):
                    if (code - 128) >> bit & 1:
                        px, py = left + (bit % 2) * cw // 2, top + (bit // 2) * ch // 3
                        pen.rectangle([px, py, px + cw // 2 - 1, py + ch // 3 - 1], fill=fore)
            elif 0 < code < 127 and code != 32 or code >= 160:
                glyph = LOW[code] if code < 32 else chr(code)
                pen.text((left + cw / 2, top + ch / 2), glyph, font=font, fill=fore,
                         anchor="mm")
            elif code not in (32, 0):
                pen.rectangle([left + scale, top + scale * 2, left + cw - scale,
                               top + ch - scale * 2], outline=fore)
    return image


def main():
    source, target = sys.argv[1], sys.argv[2]
    columns = int(sys.argv[3]) if len(sys.argv) > 3 else 5
    scale = int(sys.argv[4]) if len(sys.argv) > 4 else 2
    tiles = [(name, draw(w, h, rows, scale)) for name, w, h, rows in shots(source)]
    if not tiles:
        sys.exit("no screens in " + source)
    pad, label = 12, 18
    tile_w = max(image.width for _, image in tiles)
    tile_h = max(image.height for _, image in tiles)
    columns = min(columns, len(tiles))
    count = (len(tiles) + columns - 1) // columns
    sheet = Image.new("RGB", (columns * (tile_w + pad) + pad,
                              count * (tile_h + pad + label) + pad), (40, 44, 52))
    pen = ImageDraw.Draw(sheet)
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 12)
    for index, (name, image) in enumerate(tiles):
        x = pad + (index % columns) * (tile_w + pad)
        y = pad + (index // columns) * (tile_h + pad + label)
        pen.text((x, y), name, font=font, fill=(230, 230, 230))
        sheet.paste(image, (x, y + label))
    sheet.save(target)
    print(target, sheet.size, len(tiles), "screens")


main()
