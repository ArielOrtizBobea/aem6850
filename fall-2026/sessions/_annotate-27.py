#!/usr/bin/env python3
"""Annotated screenshots for session 27 (Google Earth Engine).

Builds every s*.png, c_*.png and p_*a.png in figures/27-satellite-gee/ from the
raw captures: the Code Editor captures ee_*.png (his account, 2109 x 1101 px),
the public catalog captures in raw/, and the two paper figures.

Run from fall-2026/sessions:
    python3 _annotate-27.py            # build all
    python3 _annotate-27.py s1_search  # build some
Plain Python 3 with PIL only.
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

FIG = Path(__file__).resolve().parent / "figures" / "27-satellite-gee"
RAW = FIG / "raw"

RED = (179, 27, 27)          # Cornell red
INK = (34, 34, 34)
GREY = (150, 150, 150)
WHITE = (255, 255, 255)

HELV = "/System/Library/Fonts/Helvetica.ttc"
ARIAL = "/System/Library/Fonts/Supplemental/Arial.ttf"
ARIAL_B = "/System/Library/Fonts/Supplemental/Arial Bold.ttf"


def font(size, bold=False):
    try:
        return ImageFont.truetype(HELV, size, index=1 if bold else 0)
    except OSError:
        return ImageFont.truetype(ARIAL_B if bold else ARIAL, size)


# ---------------------------------------------------------------- loading

def load(name):
    """A capture as RGB. ee_* and p_* sit in FIG, catalog captures in RAW."""
    p = FIG / name if (FIG / name).exists() else RAW / name
    im = Image.open(p)
    if im.mode in ("RGBA", "LA", "P"):
        im = im.convert("RGBA")
        bg = Image.new("RGBA", im.size, WHITE + (255,))
        bg.alpha_composite(im)
        im = bg
    return im.convert("RGB")


def load_ee(name):
    """A Code Editor capture with the round profile photo painted over."""
    im = load(name)
    d = ImageDraw.Draw(im)
    bg = im.getpixel((2104, 8))                 # bar background
    chip = im.getpixel((1950, 28))              # the project-name chip
    # find the chip's top and bottom on a column left of the photo
    col = [im.getpixel((1950, y)) for y in range(0, 90)]
    ys = [y for y, c in enumerate(col) if c == chip]
    top, bot = (min(ys), max(ys)) if ys else (22, 68)
    h = bot - top
    d.rectangle([2036, 10, 2108, 80], fill=bg)
    d.rectangle([2036, top, 2046, bot], fill=chip)
    d.pieslice([2046 - h // 2, top, 2046 + h // 2, bot], -90, 90, fill=chip)
    return im


def save(im, name):
    im = im.convert("RGB")
    im.save(FIG / name, optimize=True)
    print(f"{name}: {im.width} x {im.height}")


# ---------------------------------------------------------------- pieces

class Piece:
    """A crop of a source image, scaled and placed on a canvas.
    p(x, y) maps source pixels to canvas pixels; r(box) maps a box."""

    def __init__(self, im, box, scale=1.0, at=(0, 0)):
        self.box, self.s, self.at = box, scale, at
        c = im.crop(box)
        if scale != 1.0:
            c = c.resize((round(c.width * scale), round(c.height * scale)),
                         Image.LANCZOS)
        self.im = c

    @property
    def w(self):
        return self.im.width

    @property
    def h(self):
        return self.im.height

    def p(self, x, y):
        return (self.at[0] + (x - self.box[0]) * self.s,
                self.at[1] + (y - self.box[1]) * self.s)

    def r(self, b):
        x0, y0 = self.p(b[0], b[1])
        x1, y1 = self.p(b[2], b[3])
        return (x0, y0, x1, y1)

    def paste(self, canvas, frame=True):
        canvas.paste(self.im, (round(self.at[0]), round(self.at[1])))
        if frame:
            d = ImageDraw.Draw(canvas)
            x, y = self.at
            d.rectangle([x - 1, y - 1, x + self.w, y + self.h],
                        outline=(200, 200, 200), width=2)


def white(w, h):
    return Image.new("RGB", (round(w), round(h)), WHITE)


# ---------------------------------------------------------------- marks

def ring_box(d, b, pad=8, width=5, radius=12):
    x0, y0, x1, y1 = b
    d.rounded_rectangle([x0 - pad, y0 - pad, x1 + pad, y1 + pad],
                        radius=radius, outline=RED, width=width)


def ring(d, c, r, width=5):
    d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], outline=RED, width=width)


def disc(d, c, n, r=28):
    d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=RED)
    f = font(round(r * 1.3), bold=True)
    d.text(c, str(n), fill=WHITE, font=f, anchor="mm")


def label(d, xy, text, size=40, anchor="la", bold=False):
    """Text in a white box with a thin grey border. xy is the box corner
    named by anchor (la = left-top, ra = right-top, ma = centre-top,
    ld = left-bottom, md = centre-bottom). Lines split on newline."""
    f = font(size, bold)
    lines = text.split("\n")
    widths = [d.textlength(t, font=f) for t in lines]
    lh = round(size * 1.22)
    padx, pady = round(size * 0.4), round(size * 0.25)
    w = max(widths) + 2 * padx
    h = lh * len(lines) + 2 * pady
    x, y = xy
    if anchor[0] == "r":
        x -= w
    elif anchor[0] == "m":
        x -= w / 2
    if anchor[1] == "d":
        y -= h
    elif anchor[1] == "m":
        y -= h / 2
    d.rectangle([x, y, x + w, y + h], fill=WHITE, outline=GREY, width=2)
    for i, t in enumerate(lines):
        d.text((x + padx, y + pady + i * lh + lh / 2), t, fill=INK, font=f,
               anchor="lm")
    return (x, y, x + w, y + h)


def legend(d, xy, items, size=40, r=28, gap=None):
    """Numbered discs with a line of text each, on white space."""
    x, y = xy
    f = font(size)
    gap = gap or round(size * 1.9)
    for i, (n, t) in enumerate(items):
        cy = y + i * gap + r
        disc(d, (x + r, cy), n, r)
        d.text((x + 2 * r + size * 0.45, cy), t, fill=INK, font=f, anchor="lm")


def seg(d, a, b, width=4):
    d.line([a, b], fill=RED, width=width)


# ================================================================ images

def s0_code_editor():
    im = load_ee("ee_before_run.png")
    d = ImageDraw.Draw(im)
    # four areas
    for b in [(4, 97, 343, 676), (357, 97, 1473, 676),
              (1487, 97, 2104, 676), (4, 688, 2104, 1096)]:
        d.rounded_rectangle(b, radius=10, outline=RED, width=6)
    label(d, (174, 575), "Your files and\nthe documentation", 36, "ma")
    label(d, (1460, 660), "Your script", 40, "rd")
    label(d, (1795, 600), "Console, Inspector and Tasks", 38, "ma")
    label(d, (1600, 1070), "The map", 40, "md")
    # search box and Run button
    ring_box(d, (410, 26, 772, 74), pad=4, width=5)
    label(d, (800, 50), "Search datasets", 34, "lm")
    ring_box(d, (1116, 99, 1204, 126), pad=4, width=5)
    seg(d, (1160, 72), (1160, 95))
    label(d, (1160, 72), "Run", 34, "md")
    save(im, "s0_code_editor.png")


def s1_search():
    a = load_ee("ee_search.png")
    b = load_ee("ee_dataset_bands.png")
    m = 30
    pa = Piece(a, (410, 22, 1060, 462), 1.0, (m, m))
    pb = Piece(b, (350, 40, 1700, 985), 1.0, (m + pa.w + 40, m))
    W, H = pb.at[0] + pb.w + m, m + pb.h + m
    im = white(W, H)
    pa.paste(im)
    pb.paste(im)
    d = ImageDraw.Draw(im)
    # 1 the search text, 2 the first result
    b1 = pa.r((470, 30, 650, 70))
    ring_box(d, b1, pad=6)
    disc(d, (b1[2] + 50, (b1[1] + b1[3]) / 2), 1)
    b2 = pa.r((442, 158, 930, 192))
    ring_box(d, b2, pad=6)
    disc(d, (b2[2] + 50, (b2[1] + b2[3]) / 2), 2)
    # 3 pixel size and unit, 4 the collection snippet
    b3a = pb.r((824, 443, 924, 473))
    ring_box(d, b3a, pad=6)
    disc(d, (b3a[2] + 46, (b3a[1] + b3a[3]) / 2), 3)
    b3b = pb.r((1610, 688, 1656, 718))
    ring_box(d, b3b, pad=8)
    disc(d, ((b3b[0] + b3b[2]) / 2, b3b[1] - 50), 3)
    b4 = pb.r((404, 885, 800, 985))
    ring_box(d, (b4[0], b4[1], b4[2], b4[3] - 4), pad=4)
    disc(d, (b4[2] - 30, b4[1] - 40), 4)
    legend(d, (m + 10, pa.at[1] + pa.h + 60), [
        (1, "Type the dataset's name"),
        (2, "Open the first result"),
        (3, "Pixel size and unit"),
        (4, "The ID to copy"),
    ], size=40)
    save(im, "s1_search.png")


def s2_outlines():
    a = load_ee("ee_asset_features.png")
    b = load_ee("ee_new_menu.png")
    m = 30
    pa = Piece(a, (360, 65, 1740, 842), 1.0, (m, m))
    pb = Piece(b, (6, 186, 494, 674), 1.0, (m + pa.w + 40, m))
    W, H = pb.at[0] + pb.w + m, m + pa.h + m
    im = white(W, H)
    pa.paste(im)
    pb.paste(im)
    d = ImageDraw.Draw(im)
    b1 = pa.r((378, 722, 832, 826))
    ring_box(d, b1, pad=6)
    disc(d, (b1[2] + 6, b1[1] - 6), 1)
    b2 = pb.r((26, 436, 480, 540))
    ring_box(d, b2, pad=4)
    disc(d, (b2[2] - 30, b2[1] - 2), 2)
    legend(d, (pb.at[0] + 4, pb.at[1] + pb.h + 50), [
        (1, "The table's ID"),
        (2, "Upload your own shapes"),
    ], size=36, r=26)
    save(im, "s2_outlines.png")


def s4_run():
    im = load_ee("ee_overview.png")
    d = ImageDraw.Draw(im)
    ring_box(d, (1116, 99, 1204, 126), pad=5)
    disc(d, (1160, 50), 1, r=30)
    label(d, (1200, 50), "Press Run", 36, "lm")
    ring_box(d, (1508, 208, 1600, 272), pad=8)
    disc(d, (1660, 240), 2, r=30)
    label(d, (1700, 240), "Console output", 36, "lm")
    ring(d, (1043, 670), 40)
    disc(d, (1120, 652), 3, r=30)
    label(d, (1160, 652), "The map draws each layer", 36, "lm")
    save(im, "s4_run.png")


def s5_console_half():
    a = load_ee("ee_console.png")
    p = Piece(a, (1488, 95, 2106, 792), 1.6, (0, 0))
    im = p.im.copy()
    d = ImageDraw.Draw(im)
    ring_box(d, p.r((1610, 567, 1944, 721)), pad=0, width=4)
    save(im, "s5_console_half.png")


def s6_inspector():
    im = load_ee("ee_inspector.png")
    d = ImageDraw.Draw(im)
    c = (1255, 634)
    ring(d, c, 40, width=6)
    b = (1528, 203, 2040, 256)
    ring_box(d, b, pad=6)
    # thin elbow line from the ring to the box, through empty map and margin
    d.line([(c[0], c[1] - 40), (c[0], 470), (1495, 470), (1495, 230),
            (b[0] - 6, 230)], fill=RED, width=4, joint="curve")
    label(d, (c[0] - 52, c[1] + 16), "You clicked here", 36, "rm")
    label(d, (2098, 396), "Water in mm where you clicked", 32, "rm")
    save(im, "s6_inspector.png")


def s6_inspector_panel_half():
    a = load_ee("ee_inspector.png")
    p = Piece(a, (1492, 136, 2050, 264), 1.6, (0, 0))
    im = p.im.copy()
    d = ImageDraw.Draw(im)
    ring_box(d, p.r((1562, 231, 1825, 256)), pad=4, width=5)
    save(im, "s6_inspector_panel_half.png")


def s7_export():
    a = load_ee("ee_tasks.png")
    b = load_ee("ee_export_dialog.png")
    m = 30
    pa = Piece(a, (1490, 95, 2106, 352), 1.4, (m, m))
    pb = Piece(b, (614, 166, 1498, 936), 1.0, (m + pa.w + 40, m))
    W, H = pb.at[0] + pb.w + m, m + pb.h + m
    im = white(W, H)
    pa.paste(im)
    pb.paste(im)
    d = ImageDraw.Draw(im)
    b1 = pa.r((2027, 306, 2092, 341))
    ring_box(d, b1, pad=6)
    disc(d, (b1[0] - 50, (b1[1] + b1[3]) / 2), 1)
    b2 = pb.r((1371, 864, 1479, 922))
    ring_box(d, b2, pad=6)
    disc(d, ((b2[0] + b2[2]) / 2, b2[1] - 50), 2)
    legend(d, (m + 10, pa.at[1] + pa.h + 60), [
        (1, "Start the export"),
        (2, "Send the table to Drive"),
    ], size=40)
    save(im, "s7_export.png")


def s8_docs_half():
    a = load_ee("ee_docs.png")
    p = Piece(a, (32, 213, 912, 786), 1.0, (0, 0))
    save(p.im, "s8_docs_half.png")


# ---------------------------------------------------------------- catalog

def c_catalog_home():
    a = load("catalog_home.png")
    s = 0.72
    hdr = Piece(a, (0, 0, 2800, 190), s, (0, 0))
    hero = Piece(a, (0, 345, 2800, 1160), s, (0, hdr.h))
    grp = Piece(a, (0, 1330, 2800, 1760), s, (0, hdr.h + hero.h))
    im = white(hdr.w, hdr.h + hero.h + grp.h)
    for p in (hdr, hero, grp):
        p.paste(im, frame=False)
    d = ImageDraw.Draw(im)
    b = hdr.r((1910, 12, 2300, 84))
    ring_box(d, b, pad=4)
    label(d, (b[0] - 30, (b[1] + b[3]) / 2), "Search the catalog", 34, "rm")
    save(im, "c_catalog_home.png")


def c_openet_page():
    top = load("openet_top.png")
    bands = load("openet_bands.png")
    terms = load("openet_terms.png")
    s = 0.55
    m = 30
    title = Piece(top, (0, 40, 2905, 200), s, (m, 20))
    y2 = 20 + title.h + 30
    thumb = Piece(top, (11, 274, 1050, 1316), 0.36, (m, y2))
    xb = m + thumb.w + 40
    avail = Piece(top, (1120, 1250, 2490, 1440), s, (xb, y2))
    prod = Piece(top, (1120, 1540, 1660, 1745), s, (xb, y2 + avail.h + 18))
    snip = Piece(top, (1120, 2090, 2770, 2405), s,
                 (xb, prod.at[1] + prod.h + 18))
    xc = xb + snip.w + 50
    cad = Piece(top, (3080, 960, 3350, 1150), s, (xc, y2))
    tags = Piece(top, (3080, 1250, 4890, 1690), 0.31,
                 (xc, y2 + cad.h + 18))
    y3 = max(snip.at[1] + snip.h, thumb.at[1] + thumb.h) + 40
    tabs = Piece(bands, (0, 0, 2560, 232), s, (m, y3))
    y4 = y3 + tabs.h + 10
    px = Piece(bands, (0, 300, 1300, 560), s, (m + 60, y4))
    tbl = Piece(bands, (0, 600, 1300, 1100), s, (m + 60, y4 + px.h))
    trm = Piece(terms, (0, 260, 900, 580), s, (m + 60 + px.w + 160, y4))
    W = xc + tags.w + m
    H = tbl.at[1] + tbl.h + m
    im = white(W, H)
    for p in (title, thumb, avail, prod, snip, cad, tags, tabs, px, tbl, trm):
        p.paste(im, frame=False)
    d = ImageDraw.Draw(im)
    # thin rule above the tab row, as on the page
    d.line([(m, y3 - 12), (W - m, y3 - 12)], fill=(210, 210, 210), width=2)
    # 1 the ID
    b1 = snip.r((1132, 2210, 2770, 2405))
    ring_box(d, b1, pad=4)
    disc(d, (b1[2] + 40, b1[1] + 20), 1)
    # 2 the dates
    b2 = avail.r((1130, 1362, 2478, 1438))
    ring_box(d, b2, pad=6)
    disc(d, (b2[2] + 40, (b2[1] + b2[3]) / 2), 2)
    # 3 pixel size
    b3 = px.r((393, 458, 698, 545))
    ring_box(d, b3, pad=3, width=4)
    disc(d, ((b3[0] + b3[2]) / 2, b3[1] - 42), 3)
    # 4 the band and its unit
    b4 = tbl.r((20, 830, 950, 930))
    ring_box(d, b4, pad=6)
    disc(d, (m + 26, (b4[1] + b4[3]) / 2), 4)
    # 5 the terms
    b5 = trm.r((88, 455, 385, 545))
    ring_box(d, b5, pad=6)
    disc(d, (b5[2] + 40, (b5[1] + b5[3]) / 2), 5)
    save(im, "c_openet_page.png")


def c_deprecated():
    a = load("deprecated.png")
    m = 20
    t = Piece(a, (130, 250, 2028, 372), 1.0, (m, m))
    c = Piece(a, (130, 492, 2028, 622), 1.0, (m, m + t.h + 10))
    im = white(t.w + 2 * m, c.at[1] + c.h + m)
    t.paste(im, frame=False)
    c.paste(im, frame=False)
    d = ImageDraw.Draw(im)
    ring_box(d, t.r((1636, 268, 2014, 356)), pad=6)
    ring_box(d, c.r((816, 538, 1614, 580)), pad=4)
    save(im, "c_deprecated.png")


def c_timeout():
    a = load("timeout_guide.png")
    m = 20
    h = Piece(a, (140, 40, 1100, 190), 1.0, (m, m))
    c = Piece(a, (160, 1160, 2630, 1960), 1.0, (m, m + h.h + 10))
    im = white(c.w + 2 * m, c.at[1] + c.h + m)
    h.paste(im, frame=False)
    c.paste(im, frame=False)
    d = ImageDraw.Draw(im)
    ring_box(d, c.r((240, 1755, 1340, 1825)), pad=8)
    save(im, "c_timeout.png")


def _strip(names, titles, thumb, gap, size, out):
    m = 40
    f = font(size)
    d0 = ImageDraw.Draw(white(10, 10))
    wrapped = []
    for t in titles:            # wrap each title to the thumbnail width
        lines, cur = [], ""
        for w in t.split():
            trial = (cur + " " + w).strip()
            if d0.textlength(trial, font=f) <= thumb:
                cur = trial
            else:
                lines.append(cur)
                cur = w
        lines.append(cur)
        wrapped.append(lines)
    lh = round(size * 1.25)
    nl = max(len(w) for w in wrapped)
    W = 2 * m + len(names) * thumb + (len(names) - 1) * gap
    H = m + thumb + 24 + nl * lh + m // 2
    im = white(W, H)
    d = ImageDraw.Draw(im)
    for i, (n, lines) in enumerate(zip(names, wrapped)):
        t = load(n).resize((thumb, thumb), Image.LANCZOS)
        x = m + i * (thumb + gap)
        im.paste(t, (x, m))
        for j, ln in enumerate(lines):
            d.text((x, m + thumb + 24 + j * lh), ln, fill=INK, font=f)
    save(im, out)


def c_previews_built():
    _strip(["thumb_hansen.png", "thumb_jrc.png", "thumb_dynamicworld.png",
            "thumb_openet.png"],
           ["Hansen Global Forest Change v1.13 (2000-2025)",
            "JRC Global Surface Water Mapping Layers, v1.4",
            "Dynamic World V1",
            "OpenET Ensemble Monthly Evapotranspiration v2.1"],
           thumb=440, gap=60, size=40, out="c_previews_built.png")


def c_previews_econ():
    _strip(["thumb_chirps.png", "thumb_hansen.png", "thumb_cdl.png"],
           ["CHIRPS Precipitation Daily: Climate Hazards Center InfraRed "
            "Precipitation With Station Data (Version 2.0 Final)",
            "Hansen Global Forest Change v1.13 (2000-2025)",
            "USDA NASS Cropland Data Layers"],
           thumb=512, gap=90, size=42, out="c_previews_econ.png")


def c_community_half():
    a = load("community_stats.png")
    m = 20
    logo = Piece(a, (240, 660, 660, 826), 1.0, (m, m))
    st = Piece(a, (128, 1540, 1518, 1938), 0.7, (m, m + logo.h + 20))
    im = white(st.w + 2 * m, st.at[1] + st.h + m)
    logo.paste(im, frame=False)
    st.paste(im, frame=False)
    d = ImageDraw.Draw(im)
    b1 = st.r((160, 1660, 330, 1770))
    b2 = st.r((396, 1660, 530, 1770))
    ring_box(d, b1, pad=8)
    ring_box(d, b2, pad=8)
    label(d, (st.at[0] + st.w - 10, logo.at[1] + 10),
          "4,401 assets and 587 TB", 32, "ra")
    save(im, "c_community_half.png")


def c_viirs():
    a = load("viirs_monthly.png")
    b = load("viirs_bands.png")
    m = 30
    title = Piece(a, (150, 262, 2330, 362), 0.85, (m, 20))
    y2 = 20 + title.h + 30
    left = Piece(a, (712, 500, 1565, 1005), 1.0, (m, y2))
    right = Piece(b, (0, 0, 2500, 1010), 0.45, (m + left.w + 50, y2))
    W = right.at[0] + right.w + m
    H = y2 + max(left.h, right.h) + m
    im = white(W, H)
    for p in (title, left, right):
        p.paste(im, frame=False)
    d = ImageDraw.Draw(im)
    b1 = left.r((728, 570, 1052, 612))
    ring_box(d, b1, pad=6)
    disc(d, (b1[2] + 14, b1[1] - 44), 1)
    b2 = right.r((390, 455, 810, 545))
    ring_box(d, b2, pad=6)
    disc(d, ((b2[0] + b2[2]) / 2, b2[1] - 42), 2)
    b3 = right.r((295, 835, 810, 920))
    ring_box(d, b3, pad=6)
    disc(d, (b3[0] + 20, b3[3] + 46), 3)
    save(im, "c_viirs.png")


# ---------------------------------------------------------------- papers

def p_taylor_fig1a():
    a = load("p_taylor_fig1.png")
    save(a.crop((25, 62, 1595, 790)), "p_taylor_fig1a.png")


def p_michler_fig3a():
    a = load("p_michler_fig3.png")
    d = ImageDraw.Draw(a)
    d.rectangle([14, 40, 76, 122], fill=WHITE)      # the panel letter A
    save(a.crop((30, 6, 1485, 1092)), "p_michler_fig3a.png")


def s0_tour():
    """Five frames of the Code Editor after a run, each lighting one area: s0_tour_1.png ... s0_tour_5.png."""
    base = load_ee("ee_overview.png")
    areas = [
        ((410, 18, 1380, 84), "1  Search datasets and places", (1400, 52), "lm"),
        ((2, 92, 346, 596), "2  Your scripts, the documentation\nand your uploaded data", (14, 640), "la"),
        ((352, 92, 1474, 596), "3  Your script, in JavaScript.\nRun sends it to Google.", (912, 640), "ma"),
        ((1478, 92, 2106, 596), "4  Console: what print() returns.\nInspector: values where you click.\nTasks: exports.", (1464, 640), "ra"),
        ((2, 600, 2106, 1098), "5  The map: the layers your script draws", (1054, 560), "md"),
    ]
    for k, (b, text, at, anchor) in enumerate(areas, start=1):
        im = base.copy()
        veil = Image.new("RGB", im.size, WHITE)
        mask = Image.new("L", im.size, 150)              # dim everything ...
        ImageDraw.Draw(mask).rectangle(b, fill=0)          # ... except this area
        im = Image.composite(veil, im, mask)
        d = ImageDraw.Draw(im)
        d.rounded_rectangle(b, radius=10, outline=RED, width=7)
        label(d, at, text, 44, anchor, bold=False)
        save(im, f"s0_tour_{k}.png")


BUILDS = [s0_code_editor, s1_search, s2_outlines, s4_run, s5_console_half,
          s6_inspector, s6_inspector_panel_half, s7_export, s8_docs_half,
          c_catalog_home, c_openet_page, c_deprecated, c_timeout,
          c_previews_built, c_previews_econ, c_community_half, c_viirs,
          p_taylor_fig1a, p_michler_fig3a, s0_tour]

if __name__ == "__main__":
    want = sys.argv[1:]
    for f in BUILDS:
        if not want or f.__name__ in want:
            f()
