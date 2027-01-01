#!/usr/bin/env python3
# Erzeugt die Bilder (nur nötig, wenn sich das Motiv ändert) des GRUB-Startmenüs aus wallpaper.png und logo-256.png (braucht python3-pil, python3-numpy).
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from pathlib import Path
here = Path(__file__).resolve().parent; b = here.parent
W, H = 1920, 1080
wall = Image.open(b/'wallpaper.png').convert('RGB')
# Hintergrund: Farbverlauf des Bildes ohne Motiv, darauf das Motiv kleiner und nach oben gerückt
full = wall.resize((W, H), Image.LANCZOS)
base = full.resize((48, 27), Image.BOX)
a = np.asarray(base, float); edge = (a[:, :6].mean(1) + a[:, -6:].mean(1)) / 2; mid = a[1:3].mean((0, 1))
x = np.linspace(-1, 1, W)[None, :, None]; y = np.linspace(-1, 1, H)[:, None, None]
v = np.clip(1 - (x**2 * .9 + (y + .35)**2 * .35), 0, 1)
bg = edge.mean(0) * .8 * (1 - v) + mid * .95 * v + np.random.default_rng(0).normal(0, 1.1, (H, W, 1))
s = .60; m = wall.resize((int(W*s), int(H*s)), Image.LANCZOS); mw, mh = m.size
fx = np.minimum(np.arange(mw), np.arange(mw)[::-1]) / (mw * .22); fy = np.minimum(np.arange(mh) / (mh * .10), np.arange(mh)[::-1] / (mh * .12))
mask = np.clip(fx, 0, 1)[None, :] * np.clip(fy, 0, 1)[:, None]; mask = (mask * mask * (3 - 2 * mask))[..., None]
# Helligkeit außerhalb des Kopfes an den Verlauf angleichen, damit kein Rand sichtbar wird
ox, oy = (W - mw) // 2, -36; cut = -oy
M = np.asarray(m, float)[cut:]; low = np.asarray(m.filter(ImageFilter.GaussianBlur(70)), float)[cut:]
yy, xx = np.mgrid[cut:mh, 0:mw]; c = np.clip(1.6 - 1.25 * np.hypot((xx - mw/2) / (mw*.24), (yy - mh*.47) / (mh*.50)), 0, 1)[..., None]
M = M * c + (1 - c) * (bg[0:mh-cut, ox:ox+mw] + M - low)
reg = bg[0:mh-cut, ox:ox+mw]; bg[0:mh-cut, ox:ox+mw] = reg * (1 - mask[cut:]) + M * mask[cut:]
Image.fromarray(np.clip(bg, 0, 255).astype('uint8')).save(here/'background.png', optimize=True)

def slices(name, size, c, fill, line, r):
    """Kasten mit runden Ecken, in neun Teile zerlegt (so erwartet es GRUB)."""
    k = 4; im = Image.new('RGBA', (size*k, size*k), line[:3] + (0,)); d = ImageDraw.Draw(im)
    d.rounded_rectangle((0, 0, size*k-1, size*k-1), r*k, fill=line); d.rounded_rectangle((k, k, size*k-1-k, size*k-1-k), (r-1)*k, fill=fill)
    im = im.resize((size, size), Image.LANCZOS); e = size - c
    for n, box in dict(nw=(0,0,c,c), n=(c,0,e,c), ne=(e,0,size,c), w=(0,c,c,e), c=(c,c,e,e), e=(e,c,size,e), sw=(0,e,c,size), s=(c,e,e,size), se=(e,e,size,size)).items():
        im.crop(box).save(here/f'{name}_{n}.png')
slices('menu', 32, 12, (13, 20, 28, 205), (58, 90, 112, 255), 10)
slices('select', 24, 8, (31, 111, 153, 255), (92, 200, 245, 255), 6)
slices('item', 24, 8, (0, 0, 0, 0), (0, 0, 0, 0), 6)  # unsichtbar, hält nur die Abstände gleich

def icon(name, draw):
    im = Image.new('RGBA', (128, 128), (0, 0, 0, 0)); draw(ImageDraw.Draw(im)); im.resize((32, 32), Image.LANCZOS).save(here/'icons'/f'{name}.png')
wolf = Image.open(b/'logo-256.png').resize((32, 32), Image.LANCZOS)
for n in ('metal', 'gnu-linux'): wolf.save(here/'icons'/f'{n}.png')
c = (200, 214, 224, 255)
def win(d):
    for x in (16, 68):
        for y in (16, 68): d.rectangle((x, y, x+44, y+44), fill=c)
def screen(d): d.rounded_rectangle((12, 20, 116, 92), 8, outline=c, width=10); d.rectangle((44, 100, 84, 110), fill=c)
def term(d): d.rounded_rectangle((10, 18, 118, 110), 8, outline=c, width=10); d.line((32, 46, 52, 64, 32, 82), fill=c, width=10); d.rectangle((62, 76, 92, 86), fill=c)
for n, f in dict(windows=win, screen=screen, terminal=term).items(): icon(n, f)
