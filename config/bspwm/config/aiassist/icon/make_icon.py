#!/usr/bin/env python3
"""
Builds the AI Assistant icon (an original space-pilot helmet) from one set of shapes:
  helmet.svg / helmet-<size>.png   full colour (eww chat header, notifications)
  helmet-mono.svg                  one-colour silhouette (preview of the font glyph)
  AIAssistIcon.ttf                 font "AIAssist Icon", glyph U+E900 (polybar / eww bars,
                                   which take their colour from the theme)
Run:  python3 make_icon.py      (needs python fonttools and rsvg-convert)
"""
import os
import subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
CODEPOINT = 0xE900

INK = "#17181f"      # outline
SHELL = "#3a3f4d"    # helmet
METAL = "#8a91a3"    # face plate
POD = "#5d6375"      # ear pods
ACCENT = "#ff9f43"   # crest, stripe, lights
VISOR = "#10262b"
EYE = "#3ddbd9"


def rrect(x, y, w, h, r):
    """Rounded rectangle as an SVG path (clockwise on screen)."""
    return (f"M{x + r} {y} H{x + w - r} A{r} {r} 0 0 1 {x + w} {y + r} V{y + h - r} "
            f"A{r} {r} 0 0 1 {x + w - r} {y + h} H{x + r} A{r} {r} 0 0 1 {x} {y + h - r} "
            f"V{y + r} A{r} {r} 0 0 1 {x + r} {y} Z")


def circle(cx, cy, r):
    return f"M{cx - r} {cy} A{r} {r} 0 1 1 {cx + r} {cy} A{r} {r} 0 1 1 {cx - r} {cy} Z"


# ---- shapes (128 x 128, y down) ----
ANTENNA = "M27 46 L16 19 L22 17 L33 44 Z"
ANT_BALL = circle(18, 15, 6)
POD_L, POD_R = circle(20, 72, 13), circle(108, 72, 13)
POD_L_IN, POD_R_IN = circle(20, 72, 5.5), circle(108, 72, 5.5)
CREST = "M53 24 Q57 6 64 3 Q71 6 75 24 Z"
SHELL_P = ("M24 74 C24 38 42 18 64 18 C86 18 104 38 104 74 L104 90 "
           "C104 104 92 114 78 116 L50 116 C36 114 24 104 24 90 Z")
STRIPE = "M58 19 L70 19 L68 42 L60 42 Z"
VISOR_P = rrect(32, 48, 64, 28, 14)
EYE_L, EYE_R = rrect(42, 55, 17, 13, 6.5), rrect(69, 55, 17, 13, 6.5)
PLATE = "M40 84 L88 84 L85 106 C81 111 74 114 64 114 C54 114 47 111 43 106 Z"
VENTS = [rrect(51, 89, 26, 4, 2), rrect(51, 96, 26, 4, 2), rrect(54, 103, 20, 4, 2)]
BOLTS = [circle(32, 92, 3.2), circle(96, 92, 3.2)]


def color_svg():
    o = f'stroke="{INK}" stroke-width="5" stroke-linejoin="round" stroke-linecap="round"'
    p = lambda d, fill, stroke=True: f'  <path d="{d}" fill="{fill}" {o if stroke else ""}/>\n'
    s = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="-4 -4 136 136" width="136" height="136">\n'
    s += p(ANTENNA, METAL) + p(ANT_BALL, ACCENT)
    s += p(POD_L, POD) + p(POD_R, POD)
    s += p(CREST, ACCENT) + p(SHELL_P, SHELL) + p(STRIPE, ACCENT)
    s += p(POD_L_IN, ACCENT) + p(POD_R_IN, ACCENT)
    s += p(VISOR_P, VISOR) + p(EYE_L, EYE, False) + p(EYE_R, EYE, False)
    s += p(circle(47, 59, 2.2), "#ffffff", False) + p(circle(74, 59, 2.2), "#ffffff", False)
    s += p(PLATE, METAL)
    for v in VENTS:
        s += p(v, INK, False)
    for b in BOLTS:
        s += p(b, ACCENT)
    return s + "</svg>\n"


# One-colour glyph: filled shapes, holes cut out, islands filled again (nonzero winding)
MONO = [(ANTENNA, "fill"), (ANT_BALL, "fill"), (POD_L, "fill"), (POD_R, "fill"),
        (CREST, "fill"), (SHELL_P, "fill"),
        (VISOR_P, "hole"), (EYE_L, "island"), (EYE_R, "island")] + [(v, "hole") for v in VENTS]


def mono_svg():
    s = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="128" height="128">\n'
    s += '  <path fill-rule="evenodd" fill="#000" d="' + " ".join(
        d for d, k in MONO if k == "fill") + '"/>\n'
    for d, k in MONO:
        if k != "fill":
            s += f'  <path d="{d}" fill="{"#fff" if k == "hole" else "#000"}"/>\n'
    return s + "</svg>\n"


def build_font(path):
    from fontTools.fontBuilder import FontBuilder
    from fontTools.pens.cu2quPen import Cu2QuPen
    from fontTools.pens.recordingPen import RecordingPen
    from fontTools.pens.reverseContourPen import ReverseContourPen
    from fontTools.pens.transformPen import TransformPen
    from fontTools.pens.ttGlyphPen import TTGlyphPen
    from fontTools.pens.areaPen import AreaPen
    from fontTools.svgLib.path import parse_path

    upm, scale = 1024, 8
    # SVG (y down, 0..128) -> font units (y up, baseline at SVG y=116)
    tf = (scale, 0, 0, -scale, 0, 116 * scale)
    glyph_pen = TTGlyphPen(None)
    for d, kind in MONO:
        rec = RecordingPen()
        parse_path(d, TransformPen(rec, tf))
        area = AreaPen()
        rec.replay(area)
        # TrueType: filled contours clockwise (negative area here), holes counter-clockwise
        want_cw = kind in ("fill", "island")
        is_cw = area.value < 0
        target = Cu2QuPen(glyph_pen, max_err=1.0, reverse_direction=False)
        rec.replay(target if is_cw == want_cw else ReverseContourPen(target))
    glyph = glyph_pen.glyph()

    fb = FontBuilder(upm, isTTF=True)
    fb.setupGlyphOrder([".notdef", "aiassist"])
    fb.setupCharacterMap({CODEPOINT: "aiassist"})
    fb.setupGlyf({".notdef": TTGlyphPen(None).glyph(), "aiassist": glyph})
    fb.setupHorizontalMetrics({".notdef": (512, 0), "aiassist": (upm, 0)})
    fb.setupHorizontalHeader(ascent=944, descent=-80)
    fb.setupNameTable({"familyName": "AIAssist Icon", "styleName": "Regular"})
    fb.setupOS2(sTypoAscender=944, sTypoDescender=-80, usWinAscent=944, usWinDescent=80)
    fb.setupPost()
    fb.save(path)


def main():
    with open(os.path.join(HERE, "helmet.svg"), "w") as f:
        f.write(color_svg())
    with open(os.path.join(HERE, "helmet-mono.svg"), "w") as f:
        f.write(mono_svg())
    for size in (32, 64, 256):
        subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size),
                        os.path.join(HERE, "helmet.svg"), "-o",
                        os.path.join(HERE, f"helmet-{size}.png")], check=True)
    build_font(os.path.join(HERE, "AIAssistIcon.ttf"))
    print("built helmet.svg, helmet-mono.svg, PNGs and AIAssistIcon.ttf (U+%04X)" % CODEPOINT)


if __name__ == "__main__":
    main()
