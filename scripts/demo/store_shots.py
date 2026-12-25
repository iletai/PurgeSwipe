"""App Store pictures: captures of the real app with sample pictures flying around the phone.
python3 scripts/demo/store_shots.py [vi en es de ja fr pt-BR]   reads fastlane/raw/<language>, writes fastlane/screenshots/<locale>.
Needs Pillow and M PLUS Rounded 1c Black (OFL): put it at scripts/demo/.fonts/MPLUSRounded1c-Black.ttf."""
import json, pathlib, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont
HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[1]
W, H = 1320, 2868
FONT = str(HERE / '.fonts/MPLUSRounded1c-Black.ttf')
LOCALES = {'vi': ['vi'], 'en': ['en-US'], 'es': ['es-ES', 'es-MX'], 'de': ['de-DE'], 'ja': ['ja'], 'fr': ['fr-FR'], 'pt-BR': ['pt-BR']}
HEADS = json.loads((HERE / 'headlines.json').read_text())
# capture, ground (three stops), ink, cards behind the phone (file, x, y, width, turn), "Pro" tag
SHOTS = [
    ('deck', ('#14B8C6', '#2F6BFF', '#7B3FE4'), '#FFFFFF', (('shot-05-recipe', -70, 1250, 420, -13), ('shot-04-music', 1010, 760, 420, 12), ('photo-dog-1', 960, 2080, 470, 9)), False),
    ('home', ('#FFE9B0', '#FFD561', '#F7A83B'), '#0B1030', (('photo-beach-1', -90, 1720, 460, -10), ('shot-03-map', 1030, 1000, 400, 11), ('photo-cake-1', 930, 2230, 480, 8)), False),
    ('groups', ('#0B1030', '#1C2570', '#4A2AA8'), '#FFFFFF', (('photo-coffee-1', -80, 880, 440, -9), ('photo-city-1', 980, 1500, 450, 10), ('photo-beach-3', -100, 2160, 470, -7)), False),
    ('review', ('#FF8FA3', '#FF4D6A', '#C2246A'), '#FFFFFF', (('shot-02-receipt', -80, 980, 420, -12), ('shot-10-shop', 1010, 1700, 420, 11), ('shot-08-weather', -60, 2130, 400, 8)), False),
    ('videos', ('#7B3FE4', '#3B2BB0', '#0B1030'), '#FFFFFF', (('photo-dog-3', -90, 1500, 460, -9), ('photo-city-2', 980, 900, 450, 10), ('photo-cake-2', 950, 2160, 470, -8)), True),
]
def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
def ground(stops):
    a, b, c = map(rgb, stops); im = Image.new('RGB', (34, 72))
    for y in range(72):
        for x in range(34):
            t = (x / 33 * .35 + y / 71 * .65) * 2; p, q, k = (a, b, t) if t < 1 else (b, c, t - 1)
            im.putpixel((x, y), tuple(round(p[i] + (q[i] - p[i]) * k) for i in range(3)))
    return im.resize((W, H), Image.BICUBIC)
def rounded(im, r):
    m = Image.new('L', (im.width * 2, im.height * 2)); ImageDraw.Draw(m).rounded_rectangle((0, 0, m.width - 1, m.height - 1), r * 2, fill=255)
    im = im.convert('RGBA'); im.putalpha(m.resize(im.size, Image.LANCZOS)); return im
def drop(im, piece, x, y, blur=36, down=22, dark=120):
    pad = blur * 3; a = Image.new('L', (piece.width + pad * 2, piece.height + pad * 2)); a.paste(piece.getchannel('A').point(lambda v: v * dark // 255), (pad, pad))
    im.paste((8, 6, 30), (x - pad, y - pad + down), a.filter(ImageFilter.GaussianBlur(blur))); im.paste(piece, (x, y), piece)
def card(name, width, turn):
    p = Image.open(HERE / 'library' / f'{name}.jpg'); p = p.resize((width, p.height * width // p.width), Image.LANCZOS)
    if p.height > width * 1.75: p = p.crop((0, 0, width, int(width * 1.75)))
    f = Image.new('RGB', (width + 24, p.height + 24), '#FFFFFF'); f.paste(p, (12, 12)); return rounded(f, 44).rotate(turn, Image.BICUBIC, expand=True)
def shot(spec, lang, words):
    name, stops, ink, cards, pro = spec; im = ground(stops)
    for file, x, y, w, turn in cards: drop(im, card(file, w, turn), x, y)
    cap = Image.open(ROOT / 'fastlane/raw' / lang / f'{name}.png').convert('RGB'); pw = 960; cap = cap.resize((pw, cap.height * pw // cap.width), Image.LANCZOS)
    body = Image.new('RGB', (pw + 44, cap.height + 44), '#0A0C1C'); body = rounded(body, 158); inner = rounded(cap, 138); body.paste(inner, (22, 22), inner); drop(im, body, (W - body.width) // 2, 610, 60, 40, 150)
    d = ImageDraw.Draw(im); lines = words.split('\n'); size = 132
    while max(d.textlength(l, font=ImageFont.truetype(FONT, size)) for l in lines) > W - 150: size -= 2
    f = ImageFont.truetype(FONT, size); top = 330 - (len(lines) - 1) * size * .6
    for i, l in enumerate(lines): d.text((W / 2, top + i * size * 1.2), l, font=f, fill=ink, anchor='mm')
    if pro: d.rounded_rectangle((W / 2 - 78, 82, W / 2 + 78, 152), 35, fill='#FFD561'); d.text((W / 2, 115), 'Pro', font=ImageFont.truetype(FONT, 44), fill='#0B1030', anchor='mm')
    return im
if __name__ == '__main__':
    for lang in sys.argv[1:] or LOCALES:
        for loc in LOCALES[lang]:
            out = ROOT / 'fastlane/screenshots' / loc; out.mkdir(parents=True, exist_ok=True)
            for old in out.glob('*.png'): old.unlink()
        for i, spec in enumerate(SHOTS):
            im = shot(spec, lang, HEADS[lang][i])
            for loc in LOCALES[lang]: im.save(ROOT / 'fastlane/screenshots' / loc / f'{i + 1:02d}-{spec[0]}.png')
