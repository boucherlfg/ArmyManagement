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


# ---------------------------------------------------------------------------
# Archer: reuses the militia legs and clothes layers; own hooded head + bow.
# ---------------------------------------------------------------------------
OUT_A = "assets/archer/"
# body: bare head (face) and hands. The hood is its own tintable layer on top.
ab = Image.new("RGBA", (16, 24), T)
d = ImageDraw.Draw(ab)
d.ellipse((4, 0, 11, 7), fill=SKIN, outline=SKIN_D)            # head
d.point([(6, 4), (9, 4)], fill=DARK)                           # eyes
d.point([(7, 6), (8, 6)], fill=SKIN_D)                         # mouth
d.rectangle((0, 9, 1, 10), fill=SKIN, outline=SKIN_D)          # left hand
d.rectangle((14, 9, 15, 10), fill=SKIN, outline=SKIN_D)        # right hand
ab.save(OUT_A + "body.png")

# hood: grayscale (tinted per faction at runtime), with a face-shaped opening
hd = Image.new("RGBA", (16, 24), T)
d = ImageDraw.Draw(hd)
d.ellipse((4, 0, 11, 7), fill=BASE, outline=OUTLINE)
d.rectangle((6, 3, 9, 6), fill=T)                              # face opening (cleared)
d.rectangle((6, 3, 9, 6), fill=(0, 0, 0, 0))
for x in range(6, 10):                                         # punch the opening out
    for y in range(3, 7):
        hd.putpixel((x, y), T)
d.line((5, 7, 10, 7), fill=SHADE)                              # hood collar
d.line((5, 1, 10, 1), fill=LIGHT)                              # highlight
hd.save(OUT_A + "hood.png")

# bow, vertical, held at its middle (grip at y=12)
bw = Image.new("RGBA", (5, 24), T)
d = ImageDraw.Draw(bw)
WOOD, STRING = (130, 88, 46, 255), (225, 225, 215, 255)
arc = [(3, 1), (3, 2), (2, 3), (2, 4), (1, 5), (1, 6), (1, 7), (1, 8), (1, 9), (0, 10), (0, 11),
       (0, 12), (0, 13), (0, 14), (1, 15), (1, 16), (1, 17), (1, 18), (1, 19), (2, 20), (2, 21), (3, 22)]
for pt in arc:
    bw.putpixel(pt, WOOD)
d.line((3, 1, 3, 22), fill=STRING)                             # bowstring
bw.save(OUT_A + "bow.png")


# ---------------------------------------------------------------------------
# Cavalry: 20x28 front view. Horse (fixed colours), rider tunic + saddle
# blanket (grayscale, tinted), rider head/hands. Uses the militia spear as a lance.
# ---------------------------------------------------------------------------
OUT_C = "assets/cavalry/"
W, H = 20, 28
HORSE, HORSE_D, HORSE_L = (140, 92, 52, 255), (92, 58, 32, 255), (166, 114, 68, 255)
MANE, HOOF = (48, 34, 24, 255), (36, 28, 24, 255)

hs = Image.new("RGBA", (W, H), T)
d = ImageDraw.Draw(hs)
d.ellipse((1, 13, 18, 24), fill=HORSE, outline=HORSE_D)          # body
d.rectangle((4, 22, 6, 27), fill=HORSE, outline=HORSE_D)         # front legs
d.rectangle((13, 22, 15, 27), fill=HORSE, outline=HORSE_D)
d.rectangle((4, 26, 6, 27), fill=HOOF)
d.rectangle((13, 26, 15, 27), fill=HOOF)
d.ellipse((7, 15, 12, 25), fill=HORSE_L, outline=HORSE_D)        # head
d.polygon([(7, 15), (8, 12), (9, 15)], fill=HORSE_D)             # ears
d.polygon([(10, 15), (11, 12), (12, 15)], fill=HORSE_D)
d.line((9, 14, 9, 17), fill=MANE)                                # mane / forelock
d.line((10, 14, 10, 17), fill=MANE)
d.point([(8, 22), (11, 22)], fill=HORSE_D)                       # nostrils
d.point([(8, 18), (11, 18)], fill=MANE)                          # eyes
hs.save(OUT_C + "legs.png")

cl = Image.new("RGBA", (W, H), T)
d = ImageDraw.Draw(cl)
d.rectangle((2, 15, 4, 20), fill=SHADE, outline=OUTLINE)         # saddle blanket, left
d.rectangle((15, 15, 17, 20), fill=SHADE, outline=OUTLINE)       # saddle blanket, right
d.rectangle((4, 8, 6, 10), fill=SHADE, outline=OUTLINE)          # sleeves
d.rectangle((13, 8, 15, 10), fill=SHADE, outline=OUTLINE)
d.rectangle((6, 7, 13, 16), fill=BASE, outline=OUTLINE)          # tunic
d.line((7, 14, 12, 14), fill=SHADE)
d.line((7, 8, 7, 12), fill=LIGHT)
cl.save(OUT_C + "clothes.png")

bd = Image.new("RGBA", (W, H), T)
d = ImageDraw.Draw(bd)
d.ellipse((7, 0, 12, 7), fill=SKIN, outline=SKIN_D)              # head
d.rectangle((7, 0, 12, 2), fill=HAIR)
d.point([(8, 4), (11, 4)], fill=DARK)
d.rectangle((2, 9, 3, 10), fill=SKIN, outline=SKIN_D)            # hands
d.rectangle((16, 9, 17, 10), fill=SKIN, outline=SKIN_D)
bd.save(OUT_C + "body.png")
