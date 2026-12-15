"""Makes the demo's wallpaper and album covers: abstract, nothing copied."""
import random, sys
from PIL import Image, ImageDraw, ImageFilter

out = sys.argv[1]

def blobs(size, base, colours, count, blur, seed):
    rnd = random.Random(seed)
    img = Image.new("RGB", size, base)
    d = ImageDraw.Draw(img)
    w, h = size
    for i in range(count):
        c = colours[i % len(colours)]
        r = rnd.uniform(0.25, 0.6) * max(w, h)
        x, y = rnd.uniform(-0.1, 1.1) * w, rnd.uniform(-0.1, 1.1) * h
        d.ellipse([x - r, y - r, x + r, y + r], fill=c)
    return img.filter(ImageFilter.GaussianBlur(blur))

# Wallpaper: dark, with soft colour far from the top centre where the notch sits.
wall = blobs((1600, 900), (14, 14, 22), [(52, 30, 92), (20, 52, 88), (88, 30, 70), (18, 60, 64)], 7, 160, 4)
shade = Image.linear_gradient("L").resize((1600, 900)).point(lambda v: 90 + v * 0.65)
wall = Image.composite(wall, Image.new("RGB", wall.size, (8, 8, 12)), shade)
wall.save(f"{out}/wall.png")

covers = [
    ((40, 10, 60), [(255, 92, 140), (255, 170, 70), (150, 60, 255)], 11),
    ((6, 26, 40), [(40, 200, 220), (40, 110, 255), (120, 255, 200)], 23),
    ((30, 34, 8), [(190, 240, 60), (255, 220, 60), (40, 170, 90)], 31),
]
for i, (base, colours, seed) in enumerate(covers):
    img = blobs((480, 480), base, colours, 6, 50, seed)
    d = ImageDraw.Draw(img)
    rnd = random.Random(seed)
    for _ in range(3):  # a few crisp rings, so it reads as artwork, not a blur
        r = rnd.uniform(60, 200)
        x, y = rnd.uniform(100, 380), rnd.uniform(100, 380)
        d.ellipse([x - r, y - r, x + r, y + r], outline=(255, 255, 255), width=3)
    img.save(f"{out}/cover{i + 1}.png")
