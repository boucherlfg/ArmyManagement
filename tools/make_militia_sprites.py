"""Generates the militia sprite layers (top-down, facing right) into assets/militia/.

Layers are separate so the game can tint them:
  clothes.png - grayscale, tinted per faction at runtime
  body.png    - head, hair and hands (fixed colours)
  spear.png   - drawn separately so it can thrust during attacks
Run: python3 tools/make_militia_sprites.py
"""
from PIL import Image, ImageDraw

OUT = "assets/militia/"
T = (0, 0, 0, 0)

def px(img, pts, c):
    for x, y in pts:
        img.putpixel((x, y), c)

# ---- clothes (grayscale so modulate gives the faction colour) ----
cl = Image.new("RGBA", (16, 16), T)
d = ImageDraw.Draw(cl)
OUTLINE, BASE, SHADE, LIGHT = (95,) * 3 + (255,), (225,) * 3 + (255,), (185,) * 3 + (255,), (250,) * 3 + (255,)
d.ellipse((3, 2, 10, 13), fill=BASE, outline=OUTLINE)          # torso / shoulders
d.rectangle((9, 3, 12, 5), fill=SHADE, outline=OUTLINE)        # right sleeve
d.rectangle((9, 10, 12, 12), fill=SHADE, outline=OUTLINE)      # left sleeve
d.line((5, 4, 5, 11), fill=SHADE)                              # back shading
d.line((8, 5, 8, 10), fill=LIGHT)                              # chest highlight
d.line((4, 8, 7, 8), fill=SHADE)                               # belt/seam
cl.save(OUT + "clothes.png")

# ---- body: head, hair, hands ----
bd = Image.new("RGBA", (16, 16), T)
d = ImageDraw.Draw(bd)
SKIN, SKIN_D, HAIR = (232, 184, 140, 255), (160, 110, 80, 255), (86, 56, 36, 255)
d.ellipse((6, 5, 11, 10), fill=SKIN, outline=SKIN_D)           # head
d.pieslice((6, 5, 11, 10), 90, 270, fill=HAIR)                 # hair on the back half
px(bd, [(10, 7), (10, 8)], (60, 40, 30, 255))                  # eyes/brow hint
d.rectangle((12, 5, 13, 6), fill=SKIN, outline=SKIN_D)         # right hand
d.rectangle((12, 9, 13, 10), fill=SKIN, outline=SKIN_D)        # left hand
bd.save(OUT + "body.png")

# ---- spear ----
sp = Image.new("RGBA", (16, 3), T)
d = ImageDraw.Draw(sp)
d.line((0, 1, 11, 1), fill=(122, 84, 48, 255))
d.line((0, 2, 11, 2), fill=(90, 60, 34, 255))
d.polygon([(11, 0), (15, 1), (11, 2)], fill=(215, 218, 224, 255))
sp.save(OUT + "spear.png")
