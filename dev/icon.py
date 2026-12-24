"""Puts a picture on the white rounded square of a Mac icon: icon.py PICTURE ICON"""

import sys

from PIL import Image, ImageDraw

# Apple's template: the square leaves a margin, or the icon looks too big among others.
ICON = 1024
SQUARE = 824
CORNER = 185
SMOOTHING = 4

picture = Image.open(sys.argv[1]).convert("RGBA")
if picture.width != picture.height:
    sys.exit(f"the picture is not square but {picture.width}x{picture.height}")
picture = picture.resize((SQUARE, SQUARE), Image.Resampling.LANCZOS)

square = Image.new("RGBA", picture.size, "white")
square.alpha_composite(picture)

large = SQUARE * SMOOTHING
shape = Image.new("L", (large, large))
ImageDraw.Draw(shape).rounded_rectangle((0, 0, large - 1, large - 1), CORNER * SMOOTHING, fill=255)

square.putalpha(shape.resize(picture.size, Image.Resampling.LANCZOS))
icon = Image.new("RGBA", (ICON, ICON))
margin = (ICON - SQUARE) // 2
icon.paste(square, (margin, margin))
icon.save(sys.argv[2], optimize=True)
