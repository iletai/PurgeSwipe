"""Sample library for the App Store captures: drawn screenshots and drawn photos, almost no words, so one set serves
every language. python3 scripts/demo/pictures.py  ->  scripts/demo/library/*.jpg + manifest.json (needs cairosvg, Pillow)."""
import io, json, math, pathlib, random
import cairosvg
from PIL import Image, ImageEnhance, ImageFilter
OUT = pathlib.Path(__file__).resolve().parent / 'library'
SW, SH = 660, 1434   # a phone's own shape
PW, PH = 900, 1200   # a camera's own shape
F = 'font-family="Inter, M PLUS Rounded 1c"'

def T(x, y, s, size, fill='#111', w=600, a='start', o=1): return f'<text x="{x}" y="{y}" {F} font-size="{size}" font-weight="{w}" fill="{fill}" text-anchor="{a}" opacity="{o}">{s}</text>'
def R(x, y, w, h, fill, r=0, o=1, extra=''): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}" opacity="{o}" {extra}/>'
def C(x, y, r, fill, o=1): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{fill}" opacity="{o}"/>'
def E(x, y, rx, ry, fill, rot=0, o=1): return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{fill}" opacity="{o}" transform="rotate({rot} {x} {y})"/>'
def G(i, a, b, x2=0, y2=1): return f'<linearGradient id="{i}" x1="0" y1="0" x2="{x2}" y2="{y2}"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>'
def P(d, fill='none', s='none', w=0, o=1): return f'<path d="{d}" fill="{fill}" stroke="{s}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" opacity="{o}"/>'
def bar(ink, clock): return T(92, 62, clock, 27, ink, 700, 'middle') + R(560, 42, 44, 21, ink, 6, .9) + ''.join(R(500 + i * 11, 58 - i * 5, 7, 5 + i * 5, ink, 2) for i in range(4))
def lines(x, y, widths, fill, h=14, gap=30): return ''.join(R(x, y + i * gap, w, h, fill, h / 2) for i, w in enumerate(widths))
def qr(x, y, n, s, ink, seed):
    rnd = random.Random(seed); o = ''
    for r in range(n):
        for c in range(n):
            corner = (r < 7 and c < 7) or (r < 7 and c >= n - 7) or (r >= n - 7 and c < 7)
            if not corner and rnd.random() < .48: o += R(x + c * s, y + r * s, s + .4, s + .4, ink)
    for r, c in ((0, 0), (0, n - 7), (n - 7, 0)):
        o += R(x + c * s, y + r * s, 7 * s, 7 * s, ink, s) + R(x + (c + 1) * s, y + (r + 1) * s, 5 * s, 5 * s, '#fff', s * .6) + R(x + (c + 2) * s, y + (r + 2) * s, 3 * s, 3 * s, ink, s * .5)
    return o

# ---- screenshots ----
def boarding():
    return G('g', '#1c4fd8', '#0c2a86'), R(0, 0, SW, SH, 'url(#g)') + bar('#fff', '6:12') + R(44, 170, 572, 980, '#fff', 40) + T(90, 262, 'SGN', 78, '#0c2a86', 800) + T(570, 262, 'NRT', 78, '#0c2a86', 800, 'end') \
        + P('M282 236H378', s='#9db4ef', w=5) + P('M318 214l26 22l-26 22z', '#1c4fd8') + T(90, 306, '06:45', 32, '#667') + T(570, 306, '14:30', 32, '#667', 600, 'end') + P('M44 356H616', s='#d6def5', w=3) \
        + ''.join(T(x, 420, k, 22, '#8a93b3', 600) + T(x, 474, v, 46, '#111', 800) for x, k, v in ((90, 'GATE', 'B12'), (276, 'SEAT', '14A'), (452, 'ZONE', '2'))) + C(44, 560, 24, 'url(#g)') + C(616, 560, 24, 'url(#g)') \
        + P('M84 560H576', s='#c5d0f0', w=4).replace('/>', ' stroke-dasharray="4 14"/>') + qr(172, 640, 25, 12.7, '#101840', 4) + T(330, 1060, 'XA 214', 34, '#101840', 700, 'middle')
def receipt():
    rows = [('1 x', 210, '4.50'), ('2 x', 160, '7.80'), ('1 x', 250, '12.00'), ('3 x', 120, '5.70'), ('1 x', 190, '9.90')]
    z = 'M80 190' + ''.join(f'l25 {(-18, 18)[i % 2]}' for i in range(20)) + 'V1190' + ''.join(f'l-25 {(18, -18)[i % 2]}' for i in range(20)) + 'Z'
    return '', R(0, 0, SW, SH, '#e9dfd0') + bar('#3b3024', '19:48') + P(z, '#fff') + C(330, 290, 42, '#e2683c') + P('M312 290h36M330 272v36', s='#fff', w=8) + R(210, 356, 240, 16, '#c9c2b6', 8) + R(250, 386, 160, 12, '#ddd7cc', 6) \
        + ''.join(T(122, 486 + i * 74, a, 30, '#8d8577', 600) + R(186, 464 + i * 74, w, 18, '#d8d2c6', 9) + T(538, 486 + i * 74, c, 32, '#2a2620', 700, 'end') for i, (a, w, c) in enumerate(rows)) \
        + P('M122 850H538', s='#cfc8ba', w=4).replace('/>', ' stroke-dasharray="10 12"/>') + T(122, 940, 'TOTAL', 38, '#2a2620', 800) + T(538, 940, '39.90', 54, '#2a2620', 800, 'end') + ''.join(R(140 + i * 9.6, 1010, (2, 4, 6, 3)[(i * 7) % 4], 110, '#2a2620') for i in range(40))
def chat():
    b = [(0, 250, 330, 84), (0, 350, 240, 64), (1, 440, 300, 84), (0, 560, 380, 250), (1, 840, 200, 64), (1, 920, 360, 110), (0, 1060, 280, 84)]
    o = R(0, 0, SW, SH, '#f3f1ff') + R(0, 0, SW, 190, '#fff') + bar('#1d1740', '21:05') + C(96, 138, 34, '#ffb84d') + P('M80 142q16 18 32 0', s='#7a4a00', w=5) + C(86, 130, 4, '#7a4a00') + C(106, 130, 4, '#7a4a00') + R(150, 120, 170, 18, '#1d1740', 9) + R(150, 148, 100, 12, '#b8b2d8', 6)
    for me, y, w, h in b:
        x = SW - 36 - w if me else 36; f = '#6a4df0' if me else '#fff'; o += R(x, y, w, h, f, 30)
        if h == 250: o += R(x + 10, y + 10, w - 20, 170, '#ffd9a8', 22) + C(x + 100, y + 86, 34, '#ff8a4c') + P(f'M{x+10} {y+158}l90 -60l70 44l80 -70l110 84v14q0 10 -10 10h-330q-10 0 -10 -10z', '#e4673a') + R(x + 26, y + 200, 220, 14, '#c9c3e6', 7)
        else: o += lines(x + 28, y + 26, [w - 56, w - 130][: 1 if h < 70 else 2 if h < 100 else 2], '#fff' if me else '#c9c3e6')
    return '', o + R(30, 1250, 600, 80, '#fff', 40) + C(586, 1290, 28, '#6a4df0')
def map_():
    o = R(0, 0, SW, SH, '#e7f0df') + P('M-20 900C160 820 260 980 420 900S640 760 700 780V1100H-20Z', '#a9d8ef') + ''.join(R(x, y, w, h, '#d5e4c6', 14) for x, y, w, h in ((40, 240, 180, 150), (420, 200, 220, 120), (300, 560, 160, 190), (520, 420, 160, 170), (30, 520, 170, 220)))
    for d in ('M0 460H660', 'M260 180V1434', 'M0 800L660 700', 'M490 180V900', 'M0 1180H660'): o += P(d, s='#fff', w=26)
    o += P('M260 1180V780L490 742V380', s='#2f6bff', w=20) + C(260, 1180, 26, '#fff') + C(260, 1180, 16, '#2f6bff') + P('M490 384C440 320 436 300 436 276a54 54 0 0 1 108 0c0 24 -4 44 -54 108Z', '#ff4d6a') + C(490, 276, 20, '#fff')
    return '', o + R(28, 92, 604, 84, '#fff', 42) + C(78, 134, 16, '#2f6bff') + R(112, 124, 260, 18, '#c4cbd8', 9) + bar('#26324a', '17:20') + R(28, 1230, 604, 160, '#fff', 34) + T(70, 1326, '14 min', 56, '#0f9d58', 800) + T(590, 1326, '3.2 km', 36, '#667', 600, 'end')
def weather():
    o = R(0, 0, SW, SH, 'url(#g)') + bar('#fff', '7:30') + C(330, 330, 110, '#ffd561') + P('M190 470q-70 0 -70 -62q0 -60 66 -62q22 -76 104 -76q78 0 100 70q80 -8 86 66q2 64 -74 64z', '#fff', o=.94) + T(345, 700, '24°', 190, '#fff', 300, 'middle')
    for i, (h, t) in enumerate((('9', 25), ('12', 28), ('15', 31), ('18', 27), ('21', 23))):
        x = 92 + i * 119; o += T(x, 840, h, 28, '#fff', 600, 'middle', .8) + C(x, 890, 20, '#ffd561') + T(x, 962, f'{t}°', 34, '#fff', 700, 'middle')
    o += R(36, 1020, 588, 330, '#fff', 34, .18)
    for i, (a, b) in enumerate(((20, 31), (21, 30), (19, 27), (18, 26))): o += R(80, 1062 + i * 74, 70, 16, '#fff', 8, .8) + T(250, 1082 + i * 74, f'{a}°', 30, '#fff', 600, 'middle', .8) + R(300, 1066 + i * 74, 210, 10, '#fff', 5, .3) + R(320 + i * 14, 1066 + i * 74, 150 - i * 12, 10, '#ffd561', 5) + T(570, 1082 + i * 74, f'{b}°', 30, '#fff', 700, 'middle')
    return G('g', '#3a8ee6', '#8cc9f5'), o
def music():
    return G('g', '#5a1f6e', '#1a0b2a') + G('h', '#ff8a5c', '#e0327a', 1), R(0, 0, SW, SH, 'url(#g)') + bar('#fff', '23:14') + R(80, 210, 500, 500, 'url(#h)', 36) + C(330, 460, 150, '#fff', .16) + C(330, 460, 96, '#fff', .2) + C(330, 460, 40, '#fff') + P('M120 640Q220 560 330 640T540 640', s='#fff', w=10, o=.6) \
        + R(80, 780, 300, 28, '#fff', 14) + R(80, 830, 190, 18, '#fff', 9, .5) + R(80, 930, 500, 8, '#fff', 4, .25) + R(80, 930, 210, 8, '#fff', 4) + C(290, 934, 14, '#fff') + T(80, 988, '1:26', 26, '#fff', 500, o=.7) + T(580, 988, '3:41', 26, '#fff', 500, 'end', .7) \
        + C(330, 1130, 66, '#fff') + R(306, 1100, 16, 60, '#3a1450', 6) + R(338, 1100, 16, 60, '#3a1450', 6) + P('M200 1104v52l-46 -26z', '#fff') + P('M460 1104v52l46 -26z', '#fff')
def recipe():
    o = R(0, 0, SW, SH, '#fffaf0') + R(0, 0, SW, 560, '#ffcf6b') + C(330, 330, 200, '#fff') + C(330, 330, 164, '#f7e3c0')
    for i in range(7): a = i * .9; o += P(f'M{330 + 100 * math.cos(a):.0f} {330 + 100 * math.sin(a):.0f}q{40 * math.sin(a):.0f} {-60 * math.cos(a):.0f} {-120 * math.cos(a + .6):.0f} {-90 * math.sin(a + .6):.0f}', s='#f0a93b', w=15)
    o += C(280, 290, 34, '#e4573d') + C(390, 350, 30, '#e4573d') + C(330, 400, 24, '#e4573d') + E(360, 260, 40, 18, '#4f9a4b', -20) + E(270, 380, 36, 16, '#4f9a4b', 30) + bar('#4a3510', '18:02') + R(40, 610, 380, 34, '#3a2a12', 17) + R(40, 664, 220, 18, '#d8c9a8', 9)
    for i, (t, w) in enumerate((('200 g', 260), ('3', 190), ('50 ml', 230), ('2', 300), ('10 g', 160))): o += C(66, 772 + i * 84, 18, '#ffcf6b') + P(f'M57 {772 + i * 84}l7 7l12 -14', s='#3a2a12', w=5) + T(110, 783 + i * 84, t, 30, '#3a2a12', 700) + R(230, 762 + i * 84, w, 18, '#e6d9bd', 9)
    return '', o + R(40, 1230, 580, 96, '#e4573d', 48) + T(330, 1292, '25:00', 40, '#fff', 800, 'middle')
def parcel():
    o = R(0, 0, SW, SH, '#eafaf3') + bar('#0c3b2c', '12:33') + P('M330 190l190 90v210l-190 90l-190 -90v-210z', '#d99a5b') + P('M140 280l190 90l190 -90l-190 -90z', '#edb878') + P('M330 370v210', s='#b87a3e', w=6) + P('M235 235l190 90v70', s='#b87a3e', w=16) + R(40, 650, 580, 660, '#fff', 36)
    for i, (t, w) in enumerate((('12:30', 280), ('08:15', 230), ('22:40', 310), ('16:05', 200))): y = 740 + i * 140; o += (P(f'M104 {y}V{y + 140}', s='#a8e3cb' if i < 3 else 'none', w=8) if i < 3 else '') + C(104, y, 24, '#12a873' if i == 0 else '#a8e3cb') + T(160, y + 4, t, 34, '#0c3b2c', 700) + R(160, y + 26, w, 16, '#d6e8e0', 8)
    return '', o + P('M94 740l8 9l14 -17', s='#fff', w=6)
def wifi():
    o = R(0, 0, SW, SH, '#12162b') + bar('#fff', '10:21') + ''.join(P(f'M{330 - r} {420 - r * .1:.0f}A{r * 1.35:.0f} {r * 1.35:.0f} 0 0 1 {330 + r} {420 - r * .1:.0f}', s='#2fd3df', w=30, o=1) for r in (70, 135, 200)) + C(330, 470, 26, '#2fd3df')
    return '', o + R(40, 600, 580, 620, '#fff', 36) + qr(162, 660, 25, 13.4, '#12162b', 9) + T(330, 1090, 'Wi-Fi', 44, '#12162b', 800, 'middle') + T(330, 1156, 'h9K2-pq7R', 38, '#5a6280', 600, 'middle')
def chart():
    pts = [0, 40, 26, 90, 70, 140, 120, 210, 180, 260, 330]; line = 'M' + ' L'.join(f'{40 + i * 58} {760 - p}' for i, p in enumerate(pts))
    o = R(0, 0, SW, SH, '#0c1512') + bar('#fff', '15:47') + T(40, 230, '+12.8%', 90, '#4be08a', 800) + R(40, 268, 230, 18, '#fff', 9, .25) + P(line + ' L620 860 L40 860Z', '#4be08a', o=.16) + P(line, s='#4be08a', w=9) + C(620, 430, 16, '#4be08a')
    for i, (w, v, up) in enumerate(((170, '+3.1%', 1), (220, '-0.8%', 0), (140, '+5.6%', 1), (190, '+1.2%', 1))): y = 940 + i * 108; o += C(74, y, 32, ('#4be08a', '#ff9f43', '#5aa7ff', '#c58bff')[i], .9) + R(130, y - 18, w, 18, '#fff', 9, .8) + R(130, y + 10, w * .6, 12, '#fff', 6, .3) + T(620, y + 10, v, 32, '#4be08a' if up else '#ff6b85', 700, 'end')
    return '', o
def calendar():
    o = R(0, 0, SW, SH, '#fff') + bar('#111', '9:09') + T(40, 220, '12', 110, '#ff4d6a', 800) + R(190, 160, 160, 22, '#d4d6e0', 11)
    for i in range(35):
        x, y = 78 + (i % 7) * 84, 340 + (i // 7) * 100; n = i - 1
        if 0 < n < 32:
            if n in (12,): o += C(x, y - 10, 36, '#ff4d6a')
            o += T(x, y, str(n), 32, '#fff' if n == 12 else '#222', 600, 'middle') + (C(x, y + 34, 6, ('#2f6bff', '#ffb02e', '#14b8c6')[n % 3]) if n % 4 == 1 else '')
    for i, (c, t, w) in enumerate((('#2f6bff', '09:30', 260), ('#ffb02e', '13:00', 200), ('#14b8c6', '18:45', 300))): o += R(40, 880 + i * 150, 580, 126, c, 26, .13) + R(40, 880 + i * 150, 12, 126, c, 6) + T(84, 934 + i * 150, t, 36, '#222', 800) + R(84, 956 + i * 150, w, 16, c, 8, .55)
    return '', o
def shop():
    o = R(0, 0, SW, SH, '#fbf3f0') + bar('#2b1712', '20:36')
    def shoe(x, y, c, k): return f'<g transform="translate({x} {y}) scale({k})">' + P('M0 60Q10 0 50 8Q80 60 130 66Q200 74 206 110H0Z', c) + R(-4, 106, 216, 24, '#fff', 12) + P('M62 34l26 -14M80 50l26 -14M98 62l26 -12', s='#fff', w=7) + '</g>'
    o += R(40, 130, 580, 520, '#ffd8c7', 36) + shoe(130, 270, '#ff5a36', 1.95) + T(40, 740, '59.00', 64, '#2b1712', 800) + R(40, 770, 300, 20, '#e3cfc7', 10) + ''.join(C(66 + i * 74, 860, 28, c) for i, c in enumerate(('#ff5a36', '#2f6bff', '#1f1f28', '#ffd561')))
    for i, c in enumerate(('#2f6bff', '#14b8c6')): o += R(40 + i * 300, 940, 280, 240, '#fff', 28) + shoe(76 + i * 300, 1000, c, 1)
    return '', o + R(40, 1240, 580, 100, '#2b1712', 50) + P('M290 1276h16l12 40h44l14 -30h-64', s='#fff', w=7)
def timer():
    return '', R(0, 0, SW, SH, '#fff4d6') + bar('#4a3000', '16:16') + C(330, 560, 240, '#ffe39c') + P('M330 320A240 240 0 1 1 122 680', s='#ff8a1e', w=34) + T(330, 590, '18:42', 110, '#4a3000', 800, 'middle') + R(210, 900, 240, 90, '#ff8a1e', 45) + R(306, 924, 14, 42, '#fff', 5) + R(340, 924, 14, 42, '#fff', 5) + ''.join(R(60, 1060 + i * 80, 540, 60, '#ffe39c', 30) + R(90, 1082 + i * 80, 200 + i * 40, 16, '#c99a3a', 8) for i in range(3))
SHOTS = [boarding, receipt, map_, music, recipe, chat, parcel, weather, wifi, shop, calendar, chart, timer]

# ---- photos ----
def beach(dx=0):
    return G('s', '#ffb36b', '#ffe2b0') + G('w', '#ff9d6e', '#3f7fb5'), R(-200, -200, 1300, 800, 'url(#s)') + C(450 + dx, 520, 120, '#fff3cf') + R(-200, 560, 1300, 380, 'url(#w)') + ''.join(R(450 + dx - w / 2, 580 + i * 34, w, 9, '#fff3cf', 5, .8 - i * .07) for i, w in enumerate((230, 170, 210, 120, 160, 80, 110))) + P('M-200 900Q200 850 500 910T1100 880V1500H-200Z', '#e8bf86') + P('M-200 900Q200 850 500 910T1100 880', s='#fff', w=16, o=.8) \
        + P('M700 1010Q690 640 760 420', s='#5a3a2a', w=26) + ''.join(P(f'M760 424Q{760 + 150 * math.cos(a):.0f} {400 + 130 * math.sin(a):.0f} {760 + 270 * math.cos(a):.0f} {440 + 210 * math.sin(a):.0f}Q{760 + 120 * math.cos(a):.0f} {440 + 100 * math.sin(a):.0f} 760 424Z', '#2d5a4a') for a in (-2.8, -2.2, -1.5, -.8, -.2, .3, 2.9))
def dog(dx=0, wink=0, tongue=1, ear=0):
    x = 450 + dx; fur, dark = '#e2a35c', '#b8763a'
    o = R(-200, -200, 1300, 1000, 'url(#s)') + E(140, 620, 330, 190, '#7fbf6a') + E(820, 640, 360, 210, '#6bb05c') + R(-200, 700, 1300, 800, '#8ccf6e') + ''.join(P(f'M{i * 61 % 940 - 20} {800 + i * 47 % 380}q6 -30 14 -40', s='#5ea64c', w=6) for i in range(40)) + ''.join(C(i * 137 % 900, 860 + i * 71 % 320, 11, '#fff') + C(i * 137 % 900, 860 + i * 71 % 320, 5, '#ffcf4a') for i in range(9))
    o += E(x, 1080, 250, 260, fur) + E(x, 1130, 140, 200, '#fbe6c8') + E(x - 100, 1210, 62, 100, fur) + E(x + 100, 1210, 62, 100, fur) + E(x, 640, 235, 220, fur) + E(x - 205, 620 - ear, 76, 170, dark, 18 + ear) + E(x + 205, 620, 76, 170, dark, -18) + P(f'M{x} 430Q{x - 60} 600 {x - 34} 690H{x + 34}Q{x + 60} 600 {x} 430Z', '#fbe6c8') + E(x, 750, 130, 100, '#fbe6c8')
    o += C(x - 92, 610, 27, '#2a1a12') + C(x - 84, 601, 9, '#fff') + (P(f'M{x + 64} 614q28 -24 56 0', s='#2a1a12', w=11) if wink else C(x + 92, 610, 27, '#2a1a12') + C(x + 100, 601, 9, '#fff'))
    o += (P(f'M{x - 34} 796q34 24 68 0v66q-34 48 -68 0z', '#ff7d8c') if tongue else '') + P(f'M{x} 726v40M{x - 74} 768q38 48 74 0q38 48 74 0', s='#2a1a12', w=11) + E(x, 708, 40, 28, '#2a1a12') + R(x - 150, 850, 300, 44, '#2f6bff', 22) + C(x, 906, 27, '#ffd561')
    return G('s', '#8fd0f5', '#e3f5ff'), o
def coffee(dx=0, steam=0):
    x = 420 + dx
    o = R(-200, -200, 1300, 1700, '#b77b52') + ''.join(R(-200, y, 1300, 6, '#9c6440', 0, .7) for y in range(-100, 1400, 210)) + E(x, 640, 330, 330, '#8a5636', o=.5) + C(x, 620, 320, '#fff') + C(x, 620, 262, '#ece6df') + C(x, 620, 206, '#fff') + C(x, 620, 180, '#8a4f2c') + P(f'M{x} 720C{x - 150} 620 {x - 110} 500 {x} 560C{x + 110} 500 {x + 150} 620 {x} 720Z', '#f7e0c0') + P(f'M{x} 690C{x - 90} 620 {x - 70} 550 {x} 594C{x + 70} 550 {x + 90} 620 {x} 690Z', '#a8683e') + P(f'M{x + 196} 560q120 -30 120 60t-120 60', s='#fff', w=38)
    return '', o + ''.join(E(680 + i * 34 + dx, 1010 + abs(i) * 26, 60, 92, ('#e39a44', '#f0b562')[i % 2], i * 16) for i in range(-3, 4)) + P(f'M120 960l210 210', s='#dcdfe6', w=20) + E(106, 946, 50, 34, '#dcdfe6', 45)
def city(dx=0):
    o = R(-200, -200, 1300, 1700, 'url(#s)') + C(700, 230, 70, '#fff6dc') + ''.join(C(i * 173 % 900, i * 97 % 420, 3 + i % 3, '#fff', .8) for i in range(34))
    for k, (f, base, h, w) in enumerate((('#3c3a78', 1000, 420, 120), ('#26244f', 1160, 520, 160))):
        for i in range(-2, 10):
            hh = h * (.55 + (i * 37 % 10) / 16); x = i * w + dx * (k + 1) * .5; o += R(x, base - hh, w - 10, hh + 500, f, 8) + ''.join(R(x + 18 + c * 34, base - hh + 26 + r * 52, 18, 26, '#ffd561', 4, .9 if (i * 5 + r * 3 + c) % 3 else .15) for r in range(int(hh // 60)) for c in range((w - 30) // 34))
    return G('s', '#141a4a', '#d8628a'), o + R(-200, 1130, 1300, 400, '#1a1838')
def cake(dx=0, lit=3):
    x = 450 + dx; o = R(-200, -200, 1300, 1700, '#ffd9e2') + ''.join(C(i * 211 % 900, i * 131 % 760, 16 + i % 3 * 9, ('#ff9db4', '#ffd561', '#8fd9d2', '#b79cff')[i % 4], .8) for i in range(26)) + R(-200, 960, 1300, 500, '#c97f8f') + E(x, 1000, 380, 60, '#fff') + R(x - 290, 720, 580, 270, '#fff4ea', 34) + R(x - 220, 540, 440, 200, '#ff8aa6', 30)
    for i in range(7): o += E(x - 252 + i * 84, 742, 46, 40, '#ff8aa6')
    for i in range(6): o += E(x - 180 + i * 72, 560, 40, 34, '#fff')
    for i in range(3): cx = x - 120 + i * 120; o += R(cx - 11, 420, 22, 120, ('#2f6bff', '#ffd561', '#14b8c6')[i], 9) + (P(f'M{cx} 410q-28 -28 0 -72q28 44 0 72z', '#ff9f2e') if i < lit else '')
    return '', o
def png(defs, body, w, h, dx=0, dy=0, zoom=1, rot=0):
    t = f'translate({w / 2 + dx} {h / 2 + dy}) rotate({rot}) scale({zoom}) translate({-w / 2} {-h / 2})'
    return Image.open(io.BytesIO(cairosvg.svg2png(bytestring=f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}"><defs>{defs}</defs><g transform="{t}">{body}</g></svg>'.encode()))).convert('RGB')
def look(im, light=1.0, blur=0, motion=0):
    if light != 1: im = ImageEnhance.Brightness(im).enhance(light)
    if motion:
        k = Image.new('RGB', im.size); acc = im
        for i in range(1, motion): acc = Image.blend(acc, im.transform(im.size, Image.AFFINE, (1, 0, i * 5, 0, 1, i * 2)), 1 / (i + 1))
        im = acc.crop((0, 0, im.width - motion * 5, im.height - motion * 5))
    return im.filter(ImageFilter.GaussianBlur(blur)) if blur else im
SETS = [('dog', dog, [dict(), dict(dx=-40, wink=1), dict(dx=30, tongue=0), dict(dx=70, ear=22), dict(dx=-80, tongue=0, wink=1), dict(dx=20, ear=10)]),
        ('beach', beach, [dict(), dict(dx=30), dict(dx=-40), dict(dx=70), dict(dx=-90)]), ('coffee', coffee, [dict(), dict(dx=40), dict(dx=-30), dict(dx=70)]),
        ('cake', cake, [dict(), dict(dx=30, lit=2), dict(dx=-40, lit=0), dict(dx=60)]), ('city', city, [dict(), dict(dx=60), dict(dx=-80)])]
VIEW = [(0, 0, 1.02, 0, 1), (20, -30, 1.1, 2, .94), (-30, 10, 1.14, -3, 1.06), (30, 30, 1.2, 4, .86), (-20, -10, 1.08, -2, 1.12), (10, 40, 1.24, 3, .97)]
def main():
    OUT.mkdir(exist_ok=True)
    for old in OUT.iterdir(): old.unlink()
    items = []
    def save(im, name, **more): im.save(OUT / f'{name}.jpg', quality=84, optimize=True); items.append(dict(file=f'{name}.jpg', **more))
    for i, f in enumerate(SHOTS): save(png(*f(), SW, SH), f'shot-{i + 1:02d}-{f.__name__.strip("_")}', deck='screenshots', kb=1900 + i * 731 % 2300, days=(3, 5, 2, 6, 4)[i % 5] if i < 9 else 36 + i * 9)
    for g, (name, f, takes) in enumerate(SETS):
        for i, kw in enumerate(takes):
            dx, dy, z, rot, light = VIEW[i]; save(look(png(*f(**kw), PW, PH, dx, dy, z, rot), light), f'photo-{name}-{i + 1}', deck='similar', group=g, best=i == 0, kb=2900 + i * 517 % 1700, days=9 + g * 11)
    for i, (f, m, b) in enumerate(((dog, 14, 3), (city, 18, 2), (cake, 0, 13), (coffee, 12, 5), (beach, 0, 16), (dog, 0, 18))): save(look(png(*f(), PW, PH, 0, 40, 1.3, 5 - i * 3), .92, b, m), f'blur-{i + 1}', deck='blurry', group=i // 4, kb=2100 + i * 377 % 1500, days=14 + i * 6)
    for i, (f, s) in enumerate(((beach, 94), (cake, 48), (dog, 27), (city, 136))): save(png(*f(), PW, PH, 0, 0, 1.15), f'video-{i + 1}', deck='videos', seconds=s, kb=s * 7300, days=20 + i * 17)
    (OUT / 'manifest.json').write_text(json.dumps(items, indent=0))
if __name__ == '__main__': main()
