"""האייקון: אלומת שיבולים קשורה בסרט אדום על צהוב חול. הרצה: python tools/icon.py"""
import math
from pathlib import Path
from PIL import Image, ImageDraw

S = 3072  # מציירים פי 3 ומקטינים, לקצוות חלקים
img = Image.new("RGB", (S, S))
d = ImageDraw.Draw(img)
for y in range(S):
    t = y / S
    d.line([(0, y), (S, y)], fill=(int(250 - 14 * t), int(232 - 36 * t), int(178 - 66 * t)))
u = S / 1024
STRAW, GOLD, DARK = (176, 112, 22), (214, 142, 24), (132, 78, 10)
RED, RED_DARK = (158, 27, 50), (112, 14, 34)


def bez(p0, p1, p2, n=60):
    return [tuple((1 - t) ** 2 * p0[i] + 2 * (1 - t) * t * p1[i] + t * t * p2[i] for i in (0, 1))
            for t in (k / n for k in range(n + 1))]


def kernel(c, angle, length, width):
    a = math.radians(angle)
    ax, ay, bx, by = math.sin(a), -math.cos(a), math.cos(a), math.sin(a)
    pts = []
    for k in range(48):
        th = 2 * math.pi * k / 48
        x, y = math.sin(th) * width / 2, math.cos(th) * length / 2
        pts.append(((c[0] + ax * y + bx * x) * u, (c[1] + ay * y + by * x) * u))
    d.polygon(pts, fill=GOLD, outline=DARK, width=int(5 * u))


tie = (512, 690)
for i, (tx, ty) in enumerate([(190, 330), (300, 215), (412, 160), (512, 140), (612, 160), (724, 215), (834, 330)]):
    bottom = (512 - (tx - 512) * 0.55, 930 - abs(tx - 512) * 0.1)
    for seg in (bez(bottom, (tie[0], 800), tie), bez(tie, (512 + (tx - 512) * 0.12, 500), (tx, ty + 30))):
        d.line([(x * u, y * u) for x, y in seg], fill=STRAW, width=int(24 * u), joint="curve")
    lean = math.degrees(math.atan2(tx - 512, 560))
    a = math.radians(lean)
    for k in range(4):
        base = (tx - math.sin(a) * (k * 48 - 40), ty + math.cos(a) * (k * 48 - 40))
        for side in (-1, 1):
            c = (base[0] + side * 24 * math.cos(a), base[1] + side * 24 * math.sin(a))
            kernel(c, lean + side * 27, 84, 40)
    kernel((tx + math.sin(a) * 95, ty - math.cos(a) * 95), lean, 90, 40)


def poly(pts, fill):
    d.polygon([(x * u, y * u) for x, y in pts], fill=fill)


poly([(500, 710), (380, 905), (440, 885), (470, 935), (545, 715)], RED_DARK)
poly([(524, 710), (650, 890), (592, 878), (568, 930), (482, 715)], RED)
d.rounded_rectangle([372 * u, 648 * u, 652 * u, 732 * u], radius=34 * u, fill=RED)
d.ellipse([466 * u, 640 * u, 558 * u, 736 * u], fill=RED_DARK)
img.resize((1024, 1024), Image.LANCZOS).save(Path(__file__).resolve().parent.parent / "Assets.xcassets/AppIcon.appiconset/icon.png")
