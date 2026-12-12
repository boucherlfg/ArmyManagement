"""Generates the militia sprite layers (front view, 16x24 px) into assets/militia/.

Layers are separate so the game can tint them:
  clothes.png - tunic + sleeves, grayscale, tinted per faction at runtime
  body.png    - head, hair, face and hands (fixed colours)
  legs.png    - trousers and boots (fixed colours)
  spear.png   - separate so it can swing during attacks
Run: python3 tools/make_militia_sprites.py
"""
from PIL import Image, ImageDraw

OUT = "assets/militia/"
T = (0, 0, 0, 0)

def rgba(v):
    return (v, v, v, 255)

# ---- clothes (grayscale so modulate gives the faction colour) ----
cl = Image.new("RGBA", (16, 24), T)
d = ImageDraw.Draw(cl)
OUTLINE, BASE, SHADE, LIGHT = rgba(90), rgba(225), rgba(180), rgba(250)
d.rectangle((2, 8, 4, 10), fill=SHADE, outline=OUTLINE)    # left sleeve
d.rectangle((11, 8, 13, 10), fill=SHADE, outline=OUTLINE)  # right sleeve
d.rectangle((4, 7, 11, 16), fill=BASE, outline=OUTLINE)    # tunic
d.line((5, 14, 10, 14), fill=SHADE)                        # belt
d.line((5, 8, 5, 12), fill=LIGHT)                          # highlight
d.line((10, 9, 10, 13), fill=SHADE)                        # side shading
cl.save(OUT + "clothes.png")

# ---- body: head, hair, hands ----
bd = Image.new("RGBA", (16, 24), T)
d = ImageDraw.Draw(bd)
SKIN, SKIN_D, HAIR, DARK = (232, 184, 140, 255), (160, 110, 80, 255), (86, 56, 36, 255), (50, 34, 26, 255)
d.ellipse((4, 0, 11, 7), fill=SKIN, outline=SKIN_D)        # head
d.rectangle((5, 0, 10, 2), fill=HAIR)                      # hair
d.point([(5, 3), (10, 3)], fill=HAIR)                      # sideburns
d.point([(6, 4), (9, 4)], fill=DARK)                       # eyes
d.point([(7, 6), (8, 6)], fill=SKIN_D)                     # mouth
d.rectangle((6, 7, 9, 7), fill=SKIN_D)                     # neck
d.rectangle((0, 9, 1, 10), fill=SKIN, outline=SKIN_D)      # left hand
d.rectangle((14, 9, 15, 10), fill=SKIN, outline=SKIN_D)    # right hand
bd.save(OUT + "body.png")

# ---- legs ----
lg = Image.new("RGBA", (16, 24), T)
d = ImageDraw.Draw(lg)
PANTS, PANTS_D, BOOT = (112, 88, 62, 255), (80, 62, 44, 255), (52, 38, 30, 255)
d.rectangle((5, 17, 7, 21), fill=PANTS, outline=PANTS_D)
d.rectangle((8, 17, 10, 21), fill=PANTS, outline=PANTS_D)
d.rectangle((4, 22, 7, 23), fill=BOOT)
d.rectangle((8, 22, 11, 23), fill=BOOT)
lg.save(OUT + "legs.png")

# ---- spear (vertical, tip up; grip is ~14px from the top) ----
sp = Image.new("RGBA", (3, 22), T)
d = ImageDraw.Draw(sp)
d.line((1, 4, 1, 21), fill=(122, 84, 48, 255))
d.point([(0, 8)], fill=T)
d.polygon([(1, 0), (2, 4), (0, 4)], fill=(215, 218, 224, 255))
sp.save(OUT + "spear.png")
