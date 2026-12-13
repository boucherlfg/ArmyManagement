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


# ---------------------------------------------------------------------------
# Sword (militia / heavy infantry), pike (pikemen)
# ---------------------------------------------------------------------------
STEEL, STEEL_D, STEEL_L = (205, 210, 220, 255), (140, 146, 158, 255), (240, 243, 248, 255)
sw = Image.new("RGBA", (3, 14), T)
for y in range(0, 9):
    sw.putpixel((1, y), STEEL)
    if 1 <= y <= 7:
        sw.putpixel((0, y), STEEL_D) if y > 5 else None
sw.putpixel((1, 0), STEEL_L)
for y in range(1, 7):
    sw.putpixel((1, y), STEEL_L if y % 2 else STEEL)
for x in range(3):
    sw.putpixel((x, 9), (120, 96, 40, 255))                      # crossguard
for y in (10, 11, 12):
    sw.putpixel((1, y), (96, 62, 36, 255))                       # grip
sw.putpixel((1, 13), (150, 120, 50, 255))                        # pommel
sw.save("assets/militia/sword.png")

pk = Image.new("RGBA", (3, 36), T)
d = ImageDraw.Draw(pk)
d.line((1, 6, 1, 35), fill=(122, 84, 48, 255))
d.polygon([(1, 0), (2, 6), (0, 6)], fill=STEEL)
pk.putpixel((1, 2), STEEL_L)
pk.save("assets/pikeman/pike.png")

# pikeman head: skin with an iron cap
pb = Image.new("RGBA", (16, 24), T)
d = ImageDraw.Draw(pb)
d.ellipse((4, 0, 11, 7), fill=SKIN, outline=SKIN_D)
d.rectangle((5, 0, 10, 2), fill=STEEL_D)
d.line((5, 3, 10, 3), fill=STEEL_D)                              # cap rim
d.point([(6, 4), (9, 4)], fill=DARK)
d.point([(7, 6), (8, 6)], fill=SKIN_D)
d.rectangle((0, 9, 1, 10), fill=SKIN, outline=SKIN_D)
d.rectangle((14, 9, 15, 10), fill=SKIN, outline=SKIN_D)
pb.save("assets/pikeman/body.png")

# ---------------------------------------------------------------------------
# Heavy infantry: armoured tunic (tinted), full helm, tinted shield
# ---------------------------------------------------------------------------
hc = Image.new("RGBA", (16, 24), T)
d = ImageDraw.Draw(hc)
d.rectangle((3, 7, 12, 17), fill=BASE, outline=OUTLINE)          # breastplate / tunic
d.rectangle((1, 7, 4, 10), fill=SHADE, outline=OUTLINE)          # pauldrons
d.rectangle((11, 7, 14, 10), fill=SHADE, outline=OUTLINE)
d.line((4, 14, 11, 14), fill=SHADE)
d.line((5, 9, 5, 13), fill=LIGHT)
hc.save("assets/heavy/clothes.png")

hb = Image.new("RGBA", (16, 24), T)
d = ImageDraw.Draw(hb)
IRON, IRON_D = (150, 156, 168, 255), (92, 98, 110, 255)
d.ellipse((4, 0, 11, 7), fill=IRON, outline=IRON_D)              # full helm
d.line((6, 4, 9, 4), fill=DARK)                                  # visor slit
d.line((7, 0, 8, 0), fill=(200, 60, 50, 255))                    # small crest
d.rectangle((0, 9, 1, 10), fill=IRON, outline=IRON_D)            # gauntlets
d.rectangle((14, 9, 15, 10), fill=IRON, outline=IRON_D)
hb.save("assets/heavy/body.png")

hs = Image.new("RGBA", (16, 24), T)
d = ImageDraw.Draw(hs)
d.polygon([(0, 8), (5, 8), (5, 15), (3, 19), (2, 19), (0, 15)], fill=BASE, outline=OUTLINE)  # shield
d.rectangle((2, 11, 3, 12), fill=LIGHT)                          # boss
d.line((2, 9, 2, 17), fill=SHADE)
hs.save("assets/heavy/shield.png")

# ---------------------------------------------------------------------------
# Catapult: 28x22. Wooden frame + wheels (fixed), tinted flag/cloth, arm + bucket.
# ---------------------------------------------------------------------------
CW, CH = 28, 22
WOOD, WOOD_D, WOOD_L = (128, 88, 50, 255), (84, 56, 32, 255), (156, 112, 68, 255)
cf = Image.new("RGBA", (CW, CH), T)
d = ImageDraw.Draw(cf)
d.ellipse((0, 11, 7, 21), fill=WOOD_D, outline=(52, 36, 22, 255))    # wheels
d.ellipse((20, 11, 27, 21), fill=WOOD_D, outline=(52, 36, 22, 255))
d.ellipse((2, 14, 5, 18), fill=WOOD_L)
d.ellipse((22, 14, 25, 18), fill=WOOD_L)
d.rectangle((4, 13, 23, 18), fill=WOOD, outline=WOOD_D)              # base frame
d.rectangle((7, 5, 9, 14), fill=WOOD, outline=WOOD_D)                # uprights
d.rectangle((18, 5, 20, 14), fill=WOOD, outline=WOOD_D)
d.line((9, 7, 18, 7), fill=WOOD_L)                                   # axle
cf.save("assets/catapult/legs.png")

cc = Image.new("RGBA", (CW, CH), T)
d = ImageDraw.Draw(cc)
d.rectangle((5, 14, 22, 15), fill=SHADE, outline=OUTLINE)            # cloth trim on the frame
d.line((24, 1, 24, 8), fill=WOOD_D)                                  # flag pole (fixed colour not needed)
d.polygon([(25, 1), (27, 3), (25, 5)], fill=BASE, outline=OUTLINE)   # tinted pennant
cc.save("assets/catapult/clothes.png")

cb = Image.new("RGBA", (CW, CH), T)
d = ImageDraw.Draw(cb)
d.line((13, 14, 14, 3), fill=WOOD_L, width=2)                        # throwing arm
d.polygon([(10, 1), (17, 1), (16, 4), (11, 4)], fill=WOOD_D, outline=(52, 36, 22, 255))  # bucket
d.ellipse((12, 0, 15, 2), fill=(120, 120, 124, 255))                 # loaded stone
d.rectangle((12, 13, 15, 15), fill=WOOD_D)                           # pivot
cb.save("assets/catapult/body.png")


# ---------------------------------------------------------------------------
# UI icons: each unit type composited (player blue) onto a 48x48 canvas.
# ---------------------------------------------------------------------------
def tint_img(img, col):
    t = Image.new("RGBA", img.size)
    src, dst = img.load(), t.load()
    for x in range(img.size[0]):
        for y in range(img.size[1]):
            r, g, b, a = src[x, y]
            dst[x, y] = (r * col[0] // 255, g * col[1] // 255, b * col[2] // 255, a)
    return t

BLUE = (58, 111, 216)
def op(path):
    return Image.open(path).convert("RGBA")

# type: (layers bottom->top as (path, tinted?, darker?), weapon (path, pivot_x, pivot_y, hand_x, hand_y) or None,
#        sprite size, where the sprite's top-left goes on the 48x48 canvas, weapon is drawn under the tunic)
ICON_DEFS = {
    "militia": ([("assets/militia/legs.png", False), ("assets/militia/clothes.png", True), ("assets/militia/body.png", False)],
                ("assets/militia/sword.png", 1.5, 11, 14.5, 9.5), (16, 24), (16, 20)),
    "pikeman": ([("assets/militia/legs.png", False), ("assets/militia/clothes.png", True), ("assets/pikeman/body.png", False)],
                ("assets/pikeman/pike.png", 1.5, 24, 14.5, 9.5), (16, 24), (16, 20)),
    "heavy": ([("assets/militia/legs.png", False), ("assets/heavy/clothes.png", True), ("assets/heavy/body.png", False), ("assets/heavy/shield.png", True)],
              ("assets/militia/sword.png", 1.5, 11, 14.5, 9.5), (16, 24), (16, 20)),
    "cavalry": ([("assets/cavalry/legs.png", False), ("assets/cavalry/clothes.png", True), ("assets/cavalry/body.png", False)],
                ("assets/militia/spear.png", 1.5, 14, 16.5, 9.5), (20, 28), (14, 18)),
    "archer": ([("assets/militia/legs.png", False), ("assets/militia/clothes.png", True), ("assets/archer/body.png", False), ("assets/archer/hood.png", True)],
               ("assets/archer/bow.png", 2.5, 12, 14.5, 9.5), (16, 24), (16, 20)),
    "catapult": ([("assets/catapult/legs.png", False), ("assets/catapult/clothes.png", True), ("assets/catapult/body.png", False)],
                 None, (28, 22), (10, 20)),
}
for name, (layers, weapon, size, origin) in ICON_DEFS.items():
    canvas = Image.new("RGBA", (48, 48), T)
    if weapon:
        path, px, py, hx, hy = weapon
        w = op(path)
        canvas.alpha_composite(w, (int(origin[0] + hx - px), int(origin[1] + hy - py)))
    for path, tinted in layers:
        layer = op(path)
        canvas.alpha_composite(tint_img(layer, BLUE) if tinted else layer, origin)
    canvas.save(f"assets/icons/{name}.png")
