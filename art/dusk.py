from pathlib import Path
import random, math
R = random.Random(1917)
W, H = 2400, 1080
out = []
def f(v): return f"{v:.0f}"
def poly(pts, fill, op=1.0, smooth=False):
    if smooth:
        d = f"M{f(pts[0][0])} {f(pts[0][1])}"
        for i in range(1, len(pts)-1):
            mx = (pts[i][0]+pts[i+1][0])/2; my = (pts[i][1]+pts[i+1][1])/2
            d += f"Q{f(pts[i][0])} {f(pts[i][1])} {f(mx)} {f(my)}"
        d += f"L{f(pts[-1][0])} {f(pts[-1][1])}Z"
    else:
        d = "M" + "L".join(f"{f(x)} {f(y)}" for x, y in pts) + "Z"
    o = f' opacity="{op:.2f}"' if op < 1 else ''
    out.append(f'<path fill="{fill}"{o} d="{d}"/>')

def ridge(y0, amp, step, rough, fill, op=1.0, smooth=False, bottom=H, bias=None):
    pts = [(-20, bottom)]
    x, y = -20, y0
    while x < W + 40:
        target = y0 + (bias(x) if bias else 0)
        y += (target - y) * 0.25 + R.uniform(-amp, amp)
        pts.append((x, y))
        x += step * R.uniform(0.6, 1.4)
        if rough and R.random() < rough:
            pts.append((x - step*0.3, y - amp*R.uniform(1, 2.6)))
    pts.append((W + 40, bottom))
    poly(pts, fill, op, smooth)
    return pts

def cloud(cx, cy, length, thick, col, lit, op=0.9, litop=0.5):
    n = 26
    tilt = R.uniform(-0.07, 0.07)
    skew = R.uniform(0.25, 0.75)
    top, bot = [], []
    for i in range(n + 1):
        t = i / n
        x = cx - length/2 + length*t + R.uniform(-8, 8)
        tt = t/skew*0.5 if t < skew else 0.5 + (t-skew)/(1-skew)*0.5
        prof = math.sin(math.pi * tt) ** 1.6
        puff = 1 + 0.45*math.sin(t*R.uniform(9, 15)) * prof
        yc = cy + (x - cx)*tilt
        top.append((x, yc - thick*prof*puff*R.uniform(0.75, 1.05)))
        bot.append((x + R.uniform(-14, 14), yc + thick*0.3*prof + R.uniform(-2, 3)))
    poly(top + bot[::-1], col, op, smooth=True)
    # underlit rim
    rim = [(x, y - thick*0.12) for x, y in bot]
    under = [(x + 10, y + R.uniform(1, 5)) for x, y in bot]
    if lit:
        poly(rim[2:-2] + under[2:-2][::-1], lit, litop, smooth=True)

def fir(x, y, h, col, op=1.0):
    w = h * R.uniform(0.28, 0.36)
    tiers = max(4, int(h / 14))
    right, left = [], []
    for i in range(1, tiers + 1):
        t = i / tiers
        yy = y + h * 0.88 * t
        ww = w * (0.15 + 0.85 * t) * R.uniform(0.85, 1.12)
        right += [(x + ww, yy + R.uniform(0, 4)), (x + ww*0.45, yy - h*0.03)]
        left += [(x - ww*R.uniform(0.9, 1.05), yy + R.uniform(0, 4)), (x - ww*0.45, yy - h*0.03)]
    pts = [(x + R.uniform(-1, 1), y - 4)] + right[:-1] + [(x + w*0.08, y + h), (x - w*0.08, y + h)] + left[:-1][::-1]
    poly(pts, col, op)

def forest(x0, x1, ybase, hmin, hmax, col, density, op=1.0, slope=None):
    x = x0
    while x < x1:
        h = R.uniform(hmin, hmax)
        yb = ybase + (slope(x) if slope else 0)
        fir(x, yb - h, h, col, op)
        x += density * R.uniform(0.4, 1.3)

defs = '''<defs>
<linearGradient id="sky" x2="0" y2="1"><stop stop-color="#121737"/><stop offset=".2" stop-color="#2b2a55"/><stop offset=".34" stop-color="#5b3f69"/><stop offset=".44" stop-color="#b8676a"/><stop offset=".52" stop-color="#eea173"/><stop offset=".58" stop-color="#f3bd8a"/><stop offset=".66" stop-color="#b9a596"/><stop offset=".76" stop-color="#6e9298"/><stop offset="1" stop-color="#2a4258"/></linearGradient>
<radialGradient id="glow" cx="1060" cy="620" r="760" gradientUnits="userSpaceOnUse"><stop stop-color="#ffd59a" stop-opacity=".75"/><stop offset=".35" stop-color="#f59a6c" stop-opacity=".32"/><stop offset="1" stop-color="#e07a62" stop-opacity="0"/></radialGradient>
<radialGradient id="core" cx="1060" cy="630" r="190" gradientUnits="userSpaceOnUse"><stop stop-color="#ffe2ad" stop-opacity=".7"/><stop offset="1" stop-color="#ffc98c" stop-opacity="0"/></radialGradient>
<linearGradient id="mist" x2="0" y2="1"><stop stop-color="#7fa7aa" stop-opacity="0"/><stop offset=".5" stop-color="#78a0a6" stop-opacity=".55"/><stop offset="1" stop-color="#5d8794" stop-opacity="0"/></linearGradient>
<linearGradient id="mist2" x2="0" y2="1"><stop stop-color="#5f8a98" stop-opacity="0"/><stop offset=".55" stop-color="#4f7889" stop-opacity=".6"/><stop offset="1" stop-color="#355a6e" stop-opacity=".2"/></linearGradient>
</defs>'''
out.append('<path fill="url(#sky)" d="M0 0H2400V1080H0Z"/>')
out.append('<path fill="url(#glow)" d="M0 0H2400V1080H0Z"/>')
out.append('<path fill="url(#core)" d="M760 380H1360V880H760Z"/>')

# high indigo cloud banks (top, away from blades)
for _ in range(9):
    cloud(R.uniform(-100, 2500), R.uniform(70, 230), R.uniform(500, 1100), R.uniform(30, 70), "#232650", "#7b4c6e", 0.75, 0.45)
# mid dramatic clouds lit from below, keep clear of centre blade zone
for cx, cy, L, T in [(330, 330, 900, 70), (560, 410, 700, 40), (1900, 300, 1000, 80), (2150, 400, 700, 45), (1250, 250, 760, 45), (820, 260, 520, 34), (1650, 395, 480, 28)]:
    cloud(cx, cy, L, T, "#4a3463", "#f4a476", 0.85, 0.55)
# thin warm streaks near horizon, low opacity behind blades
for _ in range(10):
    cloud(R.uniform(200, 2200), R.uniform(470, 560), R.uniform(240, 620), R.uniform(6, 14), "#f7c493", None, 0.28)
for _ in range(5):
    cloud(R.uniform(100, 2300), R.uniform(430, 520), R.uniform(300, 700), R.uniform(10, 20), "#c87b78", None, 0.35)

# distant crags: pale, low contrast
def crag_bias(x):
    return -110*math.exp(-((x-420)/260)**2) - 140*math.exp(-((x-2050)/300)**2) - 40*math.sin(x/170)
p = ridge(650, 14, 46, 0.35, "#a3858f", 0.9, smooth=True, bias=crag_bias)
ridge(675, 10, 40, 0.3, "#c79a8e", 0.35, bias=lambda x: crag_bias(x)*0.8+10)  # sunlit facing haze
out.append('<path fill="url(#mist)" d="M0 600H2400V760H0Z"/>')
# second crag range, violet
def b2(x):
    return -170*math.exp(-((x-180)/230)**2) - 120*math.exp(-((x-760)/200)**2) - 190*math.exp(-((x-2280)/260)**2) - 25*math.sin(x/90)
st = R.getstate()
ridge(705, 16, 38, 0.4, "#d39a86", 0.55, bias=b2)
R.setstate(st)
pts2 = ridge(705, 16, 38, 0.4, "#7b6380", 1.0, bias=lambda x: b2(x-14)+6)
# shadowed gullies streaking down each crag
for i in range(1, len(pts2)-2):
    x, y = pts2[i]
    if pts2[i-1][1] > y and pts2[i+1][1] > y and y < 680 and R.random() < .8:
        poly([(x, y+6), (x+8, y+40+R.uniform(0,30)), (x+30, y+90), (x+14, y+92), (x-2, y+46)], "#5f4c6e", 0.55, smooth=True)
# rim light on left flanks of second range (thin strokes)


# citadel hill (right), Saxon fortress with wooden church spires
hill = [(1380, 760), (1440, 700), (1520, 650), (1600, 628), (1690, 622), (1770, 640), (1850, 690), (1930, 760)]
poly(hill + [(1930, 800), (1380, 800)], "#5f4f70", 1.0, smooth=True)
c = "#46395e"
# curtain wall with irregular crenels and buttresses
wall = [(1530, 648)]
x = 1530
while x < 1810:
    wall += [(x, 612 + R.uniform(-3, 3)), (x + 9, 612 + R.uniform(-3, 3)), (x + 9, 618), (x + 16, 618)]
    x += 16
wall += [(1810, 648)]
poly(wall, c)
# corner towers with steep hip roofs
for tx, tw, th in [(1530, 34, 70), (1806, 30, 62), (1660, 38, 82)]:
    poly([(tx - tw/2, 650), (tx - tw/2, 612 - th + 30), (tx - tw/2 - 6, 612 - th + 32), (tx, 612 - th - 30), (tx + tw/2 + 6, 612 - th + 32), (tx + tw/2, 612 - th + 30), (tx + tw/2, 650)], c)
# main wooden church: nave, steep roof, tall slender spire with four corner pinnacles (Maramures style)
def church(x, base, s):
    poly([(x - 70*s, base), (x - 70*s, base - 34*s), (x - 82*s, base - 30*s), (x - 40*s, base - 78*s), (x + 52*s, base - 78*s), (x + 92*s, base - 30*s), (x + 80*s, base - 34*s), (x + 80*s, base)], "#3c3155")
    tb = base - 78*s
    poly([(x - 16*s, tb + 4), (x - 16*s, tb - 40*s), (x - 26*s, tb - 44*s), (x - 20*s, tb - 52*s), (x + 20*s, tb - 52*s), (x + 26*s, tb - 44*s), (x + 16*s, tb - 40*s), (x + 16*s, tb + 4)], "#352b4f")
    poly([(x - 18*s, tb - 50*s), (x - 2*s, tb - 230*s), (x + 2*s, tb - 230*s), (x + 18*s, tb - 50*s)], "#2f2748")
    for dx in (-22, 22):
        poly([(x + dx*s - 4*s, tb - 46*s), (x + dx*s, tb - 92*s), (x + dx*s + 4*s, tb - 46*s)], "#2f2748")
    poly([(x - 1.2*s, tb - 230*s), (x - 1.2*s, tb - 252*s), (x + 1.2*s, tb - 252*s), (x + 1.2*s, tb - 230*s)], "#2f2748")
    poly([(x - 8*s, tb - 244*s), (x + 8*s, tb - 244*s), (x + 8*s, tb - 241*s), (x - 8*s, tb - 241*s)], "#2f2748")
    # sunlit left flank of spire
    poly([(x - 18*s, tb - 50*s), (x - 2*s, tb - 230*s), (x - 6*s, tb - 50*s)], "#c98f7f", 0.45)
church(1690, 640, 1.0)
church(1580, 650, 0.62)
# warm windows, few and small
for wx, wy in [(1650, 600), (1700, 596), (1722, 600), (1548, 614), (1808, 620), (1662, 570)]:
    poly([(wx, wy), (wx + 4, wy), (wx + 4, wy + 9), (wx, wy + 9)], "#ffbf73", 0.85)

# middle teal mist band
out.append('<path fill="url(#mist)" d="M0 650H2400V840H0Z"/>')
# fir ridge 1 (mid distance)
def b3(x): return -60*math.exp(-((x-350)/320)**2) - 50*math.exp(-((x-2100)/320)**2) + 30*math.sin(x/260)
pts = ridge(770, 6, 60, 0, "#3f4c6b", 1.0, smooth=True, bias=b3)
forest(-20, 820, 772, 26, 56, "#3f4c6b", 18, slope=b3)
forest(1980, 2440, 772, 26, 56, "#3f4c6b", 18, slope=b3)
forest(840, 1960, 775, 14, 30, "#3f4c6b", 26, slope=b3)
out.append('<path fill="url(#mist2)" d="M0 720H2400V900H0Z"/>')
# fir ridge 2 (darker, sides only tall)
def b4(x): return -90*math.exp(-((x-120)/300)**2) - 110*math.exp(-((x-2330)/280)**2) + 20*math.sin(x/190)
ridge(845, 5, 60, 0, "#27304d", 1.0, smooth=True, bias=b4)
forest(-30, 600, 848, 60, 130, "#27304d", 30, slope=b4)
forest(1880, 2440, 848, 60, 130, "#27304d", 30, slope=b4)
forest(600, 1880, 850, 18, 40, "#27304d", 30, slope=b4)
# a few lit fir edges on the left side (facing sun) — subtle
out.append('<path fill="url(#mist2)" d="M0 820H2400V960H0Z"/>')
# foreground darkest ridge
def b5(x): return -70*math.exp(-((x)/260)**2) - 80*math.exp(-((x-2400)/260)**2)
ridge(930, 4, 70, 0, "#172038", 1.0, smooth=True, bias=b5)
forest(-30, 420, 935, 110, 230, "#172038", 46, slope=b5)
forest(2030, 2440, 935, 110, 230, "#172038", 46, slope=b5)
# low mist veil to calm the fighters' zone
out.append('<path fill="#6f96a0" opacity=".12" d="M0 560H2400V900H0Z"/>')
# distant birds
out.append('<path fill="#2a2446" d="M1180 360q16-7 28 3 13-15 34-14-22 6-32 21ZM1246 322q15-4 20 3 17-15 30-13-22 7-29 20Z"/>')

svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">\n{defs}\n' + "\n".join(out) + "\n</svg>\n"
(Path(__file__).resolve().parents[1] / 'godot' / 'dusk.svg').write_text(svg, encoding='utf-8')
