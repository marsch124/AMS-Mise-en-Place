# Draws the app icon: flat soft terracotta, a white hand-drawn pot with steam. Opaque RGB, 1024 px.
import math, random
from PIL import Image, ImageDraw
random.seed(7)
S = 4096; img = Image.new("RGB", (S, S), (196, 122, 95)); d = ImageDraw.Draw(img)
W = 150
def wob(pts, amp=14):
    return [(x + random.uniform(-amp, amp), y + random.uniform(-amp, amp)) for x, y in pts]
def stroke(pts, w=W):
    for a, b in zip(pts, pts[1:]): d.line([a, b], fill="white", width=w)
    for p in (pts[0], pts[-1]): d.ellipse([p[0]-w/2, p[1]-w/2, p[0]+w/2, p[1]+w/2], fill="white")
    for p in pts[1:-1]: d.ellipse([p[0]-w/2+8, p[1]-w/2+8, p[0]+w/2-8, p[1]+w/2-8], fill="white")
def curve(f, n=60): return wob([f(i / n) for i in range(n + 1)], 6)
stroke(wob([(1000, 2000), (3096, 2000)], 8))
# bowl sides
stroke(curve(lambda t: (1000 + 2096 * t, 2000 + 1250 * math.sin(math.pi * t) ** 0.45)))
# lid knob and handles
stroke(wob([(2048, 1500), (2048, 1950)], 8)); stroke(curve(lambda t: (1900 + 296 * t, 1500)))
stroke(curve(lambda t: (1000 - 360 * math.sin(math.pi * t), 2200 + 250 * t)))
stroke(curve(lambda t: (3096 + 360 * math.sin(math.pi * t), 2200 + 250 * t)))
# steam
for x in (1650, 2450):
    stroke(curve(lambda t, x=x: (x + 110 * math.sin(t * 2 * math.pi), 1250 - 650 * t)))
img.resize((1024, 1024), Image.LANCZOS).save("App/Resources/Assets.xcassets/AppIcon.appiconset/icon-1024.png")
