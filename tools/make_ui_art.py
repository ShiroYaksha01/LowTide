"""Draws the tile the death transition is cut from: one diamond, white in the middle and black at
the corners. Run from the project root: python tools/make_ui_art.py"""
import pathlib
from PIL import Image

SIZE = 64
OUT = pathlib.Path("assets/sprites/ui/transition_diamond.png")

tile = Image.new("L", (SIZE, SIZE))
for y in range(SIZE):
    for x in range(SIZE):
        off = abs((x + 0.5) / SIZE - 0.5) + abs((y + 0.5) / SIZE - 0.5)
        tile.putpixel((x, y), round(255 * (1.0 - off)))
OUT.parent.mkdir(parents=True, exist_ok=True)
tile.save(OUT)
