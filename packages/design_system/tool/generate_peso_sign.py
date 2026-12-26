#!/usr/bin/env python3
"""Compiles tool/peso_sign/peso_sign.svg into the PesoSign font.

Product Sans has no peso sign, so the apps and the websites fall back to this
font for U+20B1. The drawing is scaled to the cap height of Product Sans and
shares its line metrics, so a price keeps the same line height with or without
the sign. The bold weight is the same drawing with heavier strokes.

Needs fonttools and skia-pathops:

    python3 -m venv .venv && .venv/bin/pip install fonttools skia-pathops
    .venv/bin/python packages/design_system/tool/generate_peso_sign.py
"""

from __future__ import annotations

import xml.etree.ElementTree as ET
from pathlib import Path

import pathops
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.svgLib.path import parse_path

ROOT = Path(__file__).resolve().parents[3]
SOURCE = Path(__file__).resolve().parent / "peso_sign" / "peso_sign.svg"
OUTPUTS = (
    ROOT / "packages/design_system/assets/fonts",
    ROOT / "web/packages/ui/src/assets/fonts",
)
SVG = "{http://www.w3.org/2000/svg}"

UNITS_PER_EM = 1000
ASCENT = 960
DESCENT = -253
CAP_HEIGHT = 716
SIDE_BEARING = 30
PESO_SIGN = 0x20B1

WEIGHTS = (
    ("Regular", 400, 1.0, 1.0),
    ("Bold", 700, 1.52, 1.2),
)


def expand(stem_scale: float, bar_scale: float) -> pathops.Path:
    strokes = []
    for element in ET.parse(SOURCE).getroot():
        path = pathops.Path()
        if element.tag == f"{SVG}path":
            parse_path(element.attrib["d"], path.getPen())
            scale = stem_scale
        elif element.tag == f"{SVG}line":
            pen = path.getPen()
            pen.moveTo((float(element.attrib["x1"]), float(element.attrib["y1"])))
            pen.lineTo((float(element.attrib["x2"]), float(element.attrib["y2"])))
            pen.endPath()
            scale = bar_scale
        else:
            raise ValueError(f"Unsupported element in {SOURCE.name}: {element.tag}")
        path.stroke(
            float(element.attrib["stroke-width"]) * scale,
            pathops.LineCap.ROUND_CAP,
            pathops.LineJoin.ROUND_JOIN,
            4,
        )
        path.convertConicsToQuads()
        strokes.append(path)
    outline = pathops.Path()
    pathops.union(strokes, outline.getPen())
    return outline


def build(style: str, weight: int, stem_scale: float, bar_scale: float) -> None:
    outline = expand(stem_scale, bar_scale)
    left, top, right, bottom = outline.bounds
    scale = CAP_HEIGHT / (bottom - top)
    glyph_pen = TTGlyphPen(None)
    outline.draw(
        TransformPen(
            Cu2QuPen(glyph_pen, max_err=0.5, reverse_direction=False),
            (scale, 0, 0, -scale, SIDE_BEARING - left * scale, bottom * scale),
        )
    )
    advance = round((right - left) * scale) + 2 * SIDE_BEARING

    font = FontBuilder(UNITS_PER_EM, isTTF=True)
    font.setupGlyphOrder([".notdef", "peso"])
    font.setupCharacterMap({PESO_SIGN: "peso"})
    font.setupGlyf({".notdef": TTGlyphPen(None).glyph(), "peso": glyph_pen.glyph()})
    glyphs = font.font["glyf"]
    font.setupHorizontalMetrics(
        {".notdef": (advance, 0), "peso": (advance, glyphs["peso"].xMin)}
    )
    font.setupHorizontalHeader(ascent=ASCENT, descent=DESCENT)
    font.setupNameTable(
        {
            "familyName": "PesoSign",
            "styleName": style,
            "uniqueFontIdentifier": f"PesoSign-{style}",
            "fullName": f"PesoSign {style}",
            "psName": f"PesoSign-{style}",
            "version": "Version 1.0",
        }
    )
    font.setupOS2(
        sTypoAscender=ASCENT,
        sTypoDescender=DESCENT,
        sTypoLineGap=0,
        usWinAscent=ASCENT,
        usWinDescent=-DESCENT,
        sCapHeight=CAP_HEIGHT,
        usWeightClass=weight,
        fsSelection=0x20 if weight == 700 else 0x40,
    )
    font.setupPost()
    font.font["head"].macStyle = 1 if weight == 700 else 0
    font.font["head"].created = font.font["head"].modified = 0
    font.font.recalcTimestamp = False
    for folder in OUTPUTS:
        font.save(folder / f"Peso_Sign_{style}.ttf")
    print(f"PesoSign {style}: advance {advance}, {CAP_HEIGHT} high")


if __name__ == "__main__":
    for spec in WEIGHTS:
        build(*spec)
