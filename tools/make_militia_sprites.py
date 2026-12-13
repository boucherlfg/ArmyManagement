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


# ---------------------------------------------------------------------------
# Flag bearer (26x40): militia figure + a tall pole in the right hand (in the
# legs layer, so the hand covers it) + a tinted flag overlay.
# ---------------------------------------------------------------------------
def shifted(path, size, offset, tint=None):
    img = op(path)
    if tint:
        img = tint_img(img, tint)
    out = Image.new("RGBA", size, T)
    out.alpha_composite(img, offset)
    return out

BW, BH, BOFF = 26, 40, (5, 16)
bl = shifted("assets/militia/legs.png", (BW, BH), BOFF)
d = ImageDraw.Draw(bl)
d.line((19, 2, 19, 36), fill=(122, 84, 48, 255))                 # pole
d.line((20, 2, 20, 36), fill=(90, 60, 34, 255))
d.rectangle((18, 0, 21, 2), fill=(200, 170, 70, 255))            # gold finial
bl.save("assets/bearer/legs.png")
shifted("assets/militia/clothes.png", (BW, BH), BOFF).save("assets/bearer/clothes.png")
shifted("assets/militia/body.png", (BW, BH), BOFF).save("assets/bearer/body.png")
fl = Image.new("RGBA", (BW, BH), T)
d = ImageDraw.Draw(fl)
d.polygon([(21, 3), (25, 5), (25, 10), (21, 12)], fill=BASE, outline=OUTLINE)   # flag cloth (tinted)
d.line((22, 6, 24, 6), fill=LIGHT)
d.line((22, 9, 24, 9), fill=SHADE)
fl.save("assets/bearer/flag.png")

# ---------------------------------------------------------------------------
# Mage (16x28): tall pointed hat (tinted overlay), long robe (tinted), staff with a fire orb
# ---------------------------------------------------------------------------
MH = 28
ml = Image.new("RGBA", (16, MH), T)
d = ImageDraw.Draw(ml)
d.rectangle((5, 25, 7, 27), fill=(52, 38, 30, 255))              # boots peeking out
d.rectangle((9, 25, 11, 27), fill=(52, 38, 30, 255))
ml.save("assets/mage/legs.png")

mc = Image.new("RGBA", (16, MH), T)
d = ImageDraw.Draw(mc)
d.polygon([(4, 11), (11, 11), (14, 26), (1, 26)], fill=BASE, outline=OUTLINE)    # robe
d.polygon([(2, 12), (5, 11), (5, 17), (1, 17)], fill=SHADE, outline=OUTLINE)     # wide sleeves
d.polygon([(10, 11), (13, 12), (14, 17), (10, 17)], fill=SHADE, outline=OUTLINE)
d.line((4, 19, 11, 19), fill=SHADE)
d.line((7, 12, 7, 25), fill=LIGHT)
mc.save("assets/mage/clothes.png")

mb = Image.new("RGBA", (16, MH), T)
d = ImageDraw.Draw(mb)
d.ellipse((4, 4, 11, 11), fill=SKIN, outline=SKIN_D)             # head
d.point([(6, 8), (9, 8)], fill=DARK)
d.polygon([(5, 10), (10, 10), (8, 15), (7, 15)], fill=(226, 226, 230, 255))      # white beard
d.rectangle((0, 14, 1, 15), fill=SKIN, outline=SKIN_D)           # hands
d.rectangle((14, 13, 15, 14), fill=SKIN, outline=SKIN_D)
mb.save("assets/mage/body.png")

mh = Image.new("RGBA", (16, MH), T)
d = ImageDraw.Draw(mh)
d.polygon([(8, 0), (12, 6), (4, 6)], fill=BASE, outline=OUTLINE)  # pointed hat (tinted)
d.rectangle((2, 5, 13, 6), fill=SHADE, outline=OUTLINE)           # brim
d.line((6, 4, 10, 4), fill=(235, 200, 80, 255))                   # gold band
mh.save("assets/mage/hat.png")

stf = Image.new("RGBA", (3, 32), T)
d = ImageDraw.Draw(stf)
d.line((1, 4, 1, 31), fill=(110, 76, 44, 255))
d.ellipse((0, 0, 2, 3), fill=(255, 120, 30, 255))                 # fire orb
stf.putpixel((1, 1), (255, 230, 120, 255))
stf.save("assets/mage/staff.png")

# ---------------------------------------------------------------------------
# Priest (16x24): long robe (tinted), bald head with a gold circlet, cross staff
# ---------------------------------------------------------------------------
pl = Image.new("RGBA", (16, 24), T)
d = ImageDraw.Draw(pl)
d.rectangle((5, 22, 7, 23), fill=(60, 46, 36, 255))
d.rectangle((9, 22, 11, 23), fill=(60, 46, 36, 255))
pl.save("assets/priest/legs.png")

pc = Image.new("RGBA", (16, 24), T)
d = ImageDraw.Draw(pc)
d.polygon([(4, 7), (11, 7), (13, 22), (2, 22)], fill=BASE, outline=OUTLINE)       # robe
d.rectangle((2, 8, 4, 11), fill=SHADE, outline=OUTLINE)                           # sleeves
d.rectangle((11, 8, 13, 11), fill=SHADE, outline=OUTLINE)
d.line((7, 8, 7, 21), fill=LIGHT)
pc.save("assets/priest/clothes.png")

pbd = Image.new("RGBA", (16, 24), T)
d = ImageDraw.Draw(pbd)
d.ellipse((4, 0, 11, 7), fill=SKIN, outline=SKIN_D)
d.line((5, 2, 10, 2), fill=(236, 200, 72, 255))                   # gold circlet
d.point([(6, 4), (9, 4)], fill=DARK)
d.point([(7, 6), (8, 6)], fill=SKIN_D)
d.rectangle((6, 7, 9, 8), fill=(236, 200, 72, 255))               # gold collar
d.rectangle((0, 9, 1, 10), fill=SKIN, outline=SKIN_D)
d.rectangle((14, 9, 15, 10), fill=SKIN, outline=SKIN_D)
pbd.save("assets/priest/body.png")

cs = Image.new("RGBA", (5, 30), T)
d = ImageDraw.Draw(cs)
d.line((2, 6, 2, 29), fill=(122, 84, 48, 255))
d.line((2, 0, 2, 5), fill=(236, 200, 72, 255))                    # gold cross
d.line((0, 2, 4, 2), fill=(236, 200, 72, 255))
cs.save("assets/priest/staff.png")

# ---- icons for the new types ----
NEW_ICONS = {
    "bearer": ([("assets/bearer/legs.png", False), ("assets/bearer/clothes.png", True), ("assets/bearer/body.png", False), ("assets/bearer/flag.png", True)],
               None, (26, 40), (11, 6)),
    "mage": ([("assets/mage/legs.png", False), ("assets/mage/clothes.png", True), ("assets/mage/body.png", False), ("assets/mage/hat.png", True)],
             ("assets/mage/staff.png", 1.5, 20, 14.5, 13.5), (16, 28), (16, 16)),
    "priest": ([("assets/priest/legs.png", False), ("assets/priest/clothes.png", True), ("assets/priest/body.png", False)],
               ("assets/priest/staff.png", 2.5, 18, 14.5, 9.5), (16, 24), (16, 20)),
}
for name, (layers, weapon, size, origin) in NEW_ICONS.items():
    canvas = Image.new("RGBA", (48, 48), T)
    if weapon:
        path, px, py, hx, hy = weapon
        canvas.alpha_composite(op(path), (int(origin[0] + hx - px), int(origin[1] + hy - py)))
    for path, tinted in layers:
        layer = op(path)
        canvas.alpha_composite(tint_img(layer, BLUE) if tinted else layer, origin)
    canvas.save(f"assets/icons/{name}.png")


# ---------------------------------------------------------------------------
# Necromancer (16x28): dark tinted robe + tinted hood over a skull face, skull staff.
# Skeleton (16x24): bones, with a tinted rag so its side is visible.
# ---------------------------------------------------------------------------
BONE, BONE_D, SOCKET = (226, 222, 204, 255), (150, 146, 128, 255), (30, 24, 30, 255)

nl = Image.new("RGBA", (16, 28), T)
d = ImageDraw.Draw(nl)
d.rectangle((5, 25, 7, 27), fill=(40, 30, 40, 255))
d.rectangle((9, 25, 11, 27), fill=(40, 30, 40, 255))
nl.save("assets/necromancer/legs.png")
Image.open("assets/mage/clothes.png").save("assets/necromancer/clothes.png")      # same robe shape, tinted darker in game

nb = Image.new("RGBA", (16, 28), T)
d = ImageDraw.Draw(nb)
d.ellipse((4, 4, 11, 11), fill=BONE, outline=BONE_D)                                # skull face
d.rectangle((5, 6, 6, 8), fill=SOCKET)
d.rectangle((9, 6, 10, 8), fill=SOCKET)
d.point([(7, 9), (8, 9)], fill=BONE_D)
d.line((5, 11, 10, 11), fill=BONE_D)                                                # jaw
d.point([(6, 11), (8, 11), (10, 11)], fill=SOCKET)                                  # teeth gaps
d.rectangle((0, 14, 1, 15), fill=BONE, outline=BONE_D)                              # bony hands
d.rectangle((14, 13, 15, 14), fill=BONE, outline=BONE_D)
nb.save("assets/necromancer/body.png")

nh = Image.new("RGBA", (16, 28), T)
d = ImageDraw.Draw(nh)
d.ellipse((2, 1, 13, 13), fill=BASE, outline=OUTLINE)                               # hood
d.rectangle((4, 5, 11, 12), fill=T)
for x in range(4, 12):                                                              # open the face
    for y in range(5, 13):
        nh.putpixel((x, y), T)
d.line((4, 3, 11, 3), fill=LIGHT)
nh.save("assets/necromancer/hood.png")

ns = Image.new("RGBA", (5, 32), T)
d = ImageDraw.Draw(ns)
d.line((2, 6, 2, 31), fill=(58, 44, 52, 255))
d.ellipse((0, 0, 4, 5), fill=BONE, outline=BONE_D)                                  # skull on top
ns.putpixel((1, 2), (90, 255, 140, 255))
ns.putpixel((3, 2), (90, 255, 140, 255))
ns.save("assets/necromancer/staff.png")

sl = Image.new("RGBA", (16, 24), T)
d = ImageDraw.Draw(sl)
d.rectangle((6, 17, 7, 22), fill=BONE, outline=BONE_D)                              # leg bones
d.rectangle((9, 17, 10, 22), fill=BONE, outline=BONE_D)
d.rectangle((5, 22, 7, 23), fill=BONE_D)
d.rectangle((9, 22, 11, 23), fill=BONE_D)
sl.save("assets/skeleton/legs.png")
scl = Image.new("RGBA", (16, 24), T)
d = ImageDraw.Draw(scl)
d.polygon([(5, 15), (11, 15), (12, 19), (9, 18), (7, 19), (4, 19)], fill=BASE, outline=OUTLINE)   # tattered rag (tinted)
scl.save("assets/skeleton/clothes.png")
sb = Image.new("RGBA", (16, 24), T)
d = ImageDraw.Draw(sb)
d.ellipse((4, 0, 11, 7), fill=BONE, outline=BONE_D)                                 # skull
d.rectangle((5, 3, 6, 4), fill=SOCKET)
d.rectangle((9, 3, 10, 4), fill=SOCKET)
d.point([(7, 5), (8, 5)], fill=BONE_D)
d.rectangle((5, 8, 10, 14), fill=(0, 0, 0, 0), outline=BONE_D)                      # ribcage
for y in (9, 11, 13):
    d.line((6, y, 9, y), fill=BONE)
d.line((7, 8, 7, 15), fill=BONE_D)                                                  # spine
d.line((2, 9, 4, 9), fill=BONE)                                                     # arms
d.line((11, 9, 13, 9), fill=BONE)
d.rectangle((0, 9, 1, 10), fill=BONE, outline=BONE_D)
d.rectangle((14, 9, 15, 10), fill=BONE, outline=BONE_D)
sb.save("assets/skeleton/body.png")

canvas = Image.new("RGBA", (48, 48), T)
canvas.alpha_composite(op("assets/necromancer/staff.png"), (int(16 + 14.5 - 2.5), int(16 + 13.5 - 22)))
for path, tinted in [("assets/necromancer/legs.png", False), ("assets/necromancer/clothes.png", True),
                     ("assets/necromancer/body.png", False), ("assets/necromancer/hood.png", True)]:
    layer = op(path)
    canvas.alpha_composite(tint_img(layer, (30, 50, 110)) if tinted else layer, (16, 16))
canvas.save("assets/icons/necromancer.png")


# ---------------------------------------------------------------------------
# Cultist (16x24): tinted robe + tinted hood over a shadowed face with red eyes.
# Demon (32x40): big red brute with horns, tinted loincloth/pauldrons, flaming blade.
# ---------------------------------------------------------------------------
cu_l = Image.new("RGBA", (16, 24), T)
d = ImageDraw.Draw(cu_l)
d.rectangle((5, 22, 7, 23), fill=(40, 30, 40, 255))
d.rectangle((9, 22, 11, 23), fill=(40, 30, 40, 255))
cu_l.save("assets/cultist/legs.png")

cu_c = Image.new("RGBA", (16, 24), T)
d = ImageDraw.Draw(cu_c)
d.polygon([(4, 7), (11, 7), (14, 22), (1, 22)], fill=BASE, outline=OUTLINE)       # long robe
d.rectangle((2, 8, 4, 12), fill=SHADE, outline=OUTLINE)                           # sleeves
d.rectangle((11, 8, 13, 12), fill=SHADE, outline=OUTLINE)
d.line((5, 15, 10, 15), fill=(120, 20, 30, 255))                                  # blood-red sash
d.line((5, 8, 5, 20), fill=LIGHT)
d.line((10, 9, 12, 20), fill=SHADE)
cu_c.save("assets/cultist/clothes.png")

cu_b = Image.new("RGBA", (16, 24), T)
d = ImageDraw.Draw(cu_b)
d.ellipse((4, 1, 11, 8), fill=(24, 16, 24, 255))                                  # shadowed face
d.point([(6, 4), (9, 4)], fill=(255, 40, 40, 255))                                # glowing eyes
d.rectangle((0, 12, 1, 13), fill=(200, 170, 150, 255))                            # hands
d.rectangle((14, 12, 15, 13), fill=(200, 170, 150, 255))
cu_b.save("assets/cultist/body.png")

cu_h = Image.new("RGBA", (16, 24), T)
d = ImageDraw.Draw(cu_h)
d.polygon([(8, 0), (13, 4), (13, 10), (3, 10), (3, 4)], fill=BASE, outline=OUTLINE)   # hood
for x in range(5, 11):                                                            # open the face
    for y in range(3, 9):
        cu_h.putpixel((x, y), T)
d.line((6, 1, 9, 1), fill=LIGHT)
cu_h.save("assets/cultist/hood.png")

canvas = Image.new("RGBA", (48, 48), T)
for path, tinted in [("assets/cultist/legs.png", False), ("assets/cultist/clothes.png", True),
                     ("assets/cultist/body.png", False), ("assets/cultist/hood.png", True)]:
    layer = op(path)
    canvas.alpha_composite(tint_img(layer, (50, 70, 130)) if tinted else layer, (16, 20))
canvas.save("assets/icons/cultist.png")

RED, RED_D, RED_L, HORN = (190, 45, 40, 255), (110, 18, 20, 255), (225, 90, 70, 255), (40, 30, 34, 255)
dl = Image.new("RGBA", (32, 40), T)
d = ImageDraw.Draw(dl)
d.rectangle((9, 28, 14, 36), fill=RED, outline=RED_D)
d.rectangle((18, 28, 23, 36), fill=RED, outline=RED_D)
d.rectangle((8, 36, 14, 39), fill=HORN)
d.rectangle((18, 36, 24, 39), fill=HORN)
dl.save("assets/demon/legs.png")
dc = Image.new("RGBA", (32, 40), T)
d = ImageDraw.Draw(dc)
d.polygon([(10, 24), (22, 24), (21, 31), (11, 31)], fill=BASE, outline=OUTLINE)   # loincloth (tinted)
d.rectangle((2, 10, 8, 14), fill=BASE, outline=OUTLINE)                           # pauldrons (tinted)
d.rectangle((23, 10, 29, 14), fill=BASE, outline=OUTLINE)
d.line((11, 24, 21, 24), fill=LIGHT)
dc.save("assets/demon/clothes.png")
db = Image.new("RGBA", (32, 40), T)
d = ImageDraw.Draw(db)
d.rectangle((3, 14, 7, 25), fill=RED, outline=RED_D)                              # arms
d.rectangle((24, 14, 28, 25), fill=RED, outline=RED_D)
d.rectangle((2, 25, 8, 28), fill=RED_D)                                           # fists
d.rectangle((23, 25, 29, 28), fill=RED_D)
d.rectangle((8, 12, 23, 26), fill=RED, outline=RED_D)                             # torso
d.line((15, 13, 15, 25), fill=RED_D)
d.rectangle((9, 14, 14, 17), fill=RED_L)                                          # chest highlight
d.rectangle((17, 14, 22, 17), fill=RED_L)
d.line((10, 20, 21, 20), fill=RED_D)                                              # abs
d.ellipse((10, 2, 21, 13), fill=RED, outline=RED_D)                               # head
d.polygon([(10, 5), (8, 0), (13, 3)], fill=HORN)                                  # horns
d.polygon([(21, 5), (23, 0), (18, 3)], fill=HORN)
d.rectangle((12, 6, 14, 7), fill=(255, 220, 60, 255))                             # eyes
d.rectangle((17, 6, 19, 7), fill=(255, 220, 60, 255))
d.line((13, 11, 18, 11), fill=(255, 235, 200, 255))                               # fangs
d.point([(13, 12), (18, 12)], fill=(255, 235, 200, 255))
db.save("assets/demon/body.png")
dw = Image.new("RGBA", (5, 28), T)
d = ImageDraw.Draw(dw)
d.polygon([(2, 0), (4, 4), (4, 18), (0, 18), (0, 4)], fill=(255, 120, 30, 255), outline=(120, 30, 10, 255))   # flaming blade
d.line((2, 3, 2, 16), fill=(255, 225, 90, 255))
d.rectangle((0, 18, 4, 19), fill=HORN)
d.line((2, 20, 2, 27), fill=(70, 40, 30, 255))
dw.save("assets/demon/blade.png")


# ---------------------------------------------------------------------------
# Undo icon (32x32): a curved arrow pointing back.
# ---------------------------------------------------------------------------
ui = Image.new("RGBA", (32, 32), T)
d = ImageDraw.Draw(ui)
WHITE = (240, 240, 240, 255)
d.arc((6, 8, 28, 28), start=180, end=360 + 90, fill=WHITE, width=4)           # the curve
d.polygon([(1, 13), (13, 3), (13, 23)], fill=WHITE)                           # arrow head
ui.save("assets/icons/undo.png")
