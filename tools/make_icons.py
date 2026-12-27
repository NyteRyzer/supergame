"""App icons, drawn from the same stepped tower as icon.png. Android crops its icon to a circle or a
rounded square, so the tower stays inside the middle two thirds and the sunburst runs to the edges."""
import math, sys
from PIL import Image, ImageDraw
OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/icons"
Q = 4
SUN, RAY, TEAL, LINE = (249, 200, 92), (242, 178, 50), (15, 92, 99), (38, 32, 47)
STEPS = [(.0, .10, .0, .30), (.115, .215, .27, .47), (.245, .33, .50, .70), (.36, .44, .73, .93)]      # half widths top and bottom, top and bottom edge


def rays(n):
    im = Image.new("RGBA", (n * Q, n * Q), SUN + (255,)); d = ImageDraw.Draw(im); c = n * Q / 2
    for k in range(18):
        a = k * math.tau / 18
        d.polygon([(c, c), (c + 3 * c * math.cos(a), c + 3 * c * math.sin(a)), (c + 3 * c * math.cos(a + math.tau / 36), c + 3 * c * math.sin(a + math.tau / 36))], fill=RAY + (255,))
    return im.resize((n, n), Image.LANCZOS)


def tower(n, share, fill=TEAL, line=LINE):
    im = Image.new("RGBA", (n * Q, n * Q), (0, 0, 0, 0)); d = ImageDraw.Draw(im); s = n * Q * share; ox = n * Q / 2; oy = (n * Q - s) / 2; w = max(2, int(s * .016))
    for dx, k in ([(s * .018, line)] if line else []) + [(0, fill)]:
        for a, b, t, u in STEPS:
            a, b = max(a, .012), b
            p = [(ox - s * a + dx, oy + s * t * 1.02 + dx), (ox + s * a + dx, oy + s * t * 1.02 + dx), (ox + s * b + dx, oy + s * u * 1.02 + dx), (ox - s * b + dx, oy + s * u * 1.02 + dx)]
            d.polygon(p, fill=k + (255,))
            if line: d.line(p + p[:2], fill=line + (255,), width=w, joint="curve")
    return im.resize((n, n), Image.LANCZOS)


def flat(n):
    im = rays(n); im.alpha_composite(tower(n, .74)); mask = Image.new("L", (n * Q, n * Q), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, n * Q - 1, n * Q - 1), n * Q * .18, fill=255); im.putalpha(mask.resize((n, n), Image.LANCZOS)); return im


rays(432).save(f"{OUT}/android_back.png"); tower(432, .52).save(f"{OUT}/android_front.png"); tower(432, .52, (255, 255, 255), None).save(f"{OUT}/android_mono.png"); flat(192).save(f"{OUT}/android_192.png"); flat(1024).save(f"{OUT}/app_1024.png")
