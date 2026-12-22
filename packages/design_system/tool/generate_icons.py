#!/usr/bin/env python3
"""Compiles categorized 24x24 icon SVGs into AppIcons.ttf and modular icon files.

Each SVG under packages/design_system/icons/<category>/<name>.svg uses:
- A strict 24x24 optical grid (viewBox="0 0 24 24")
- 2px outlines with round curves, softly rounded joins, and line ends cut flush
  to the pixel grid, all expanded into filled paths that use only the M, L, H, V,
  Q, C and Z commands or their relative forms (no A, S or T commands)
- Single currentColor fill with optional fill-opacity="0.3" duotone secondary layers

Icons with the EasyRide signature (one solid core, one 45 degree slice) are drawn by
draw_icons.py, which writes the expanded SVGs that this compiler reads.

Primary solid layers are compiled into Unicode PUA code points starting at 0xE000.
Secondary 30% opacity duotone layers are compiled into paired code points starting at 0xE400.
"""

from __future__ import annotations

import argparse
import math
import re
import struct
import sys
import xml.etree.ElementTree as ET
from dataclasses import dataclass
from pathlib import Path

UNITS_PER_EM = 960
GRID_SIZE = 24.0
SCALE = UNITS_PER_EM / GRID_SIZE  # 40 font units per SVG unit
PRIMARY_BASE = 0xE000
SECONDARY_BASE = 0xE400

CATEGORY_ORDER = [
    ("navigation", "AppNavigationIcons"),
    ("actions", "AppActionIcons"),
    ("transport", "AppTransportIcons"),
    ("communication", "AppCommunicationIcons"),
    ("status", "AppStatusIcons"),
    ("places", "AppPlaceIcons"),
    ("account", "AppAccountIcons"),
    ("finance", "AppFinanceIcons"),
    ("media", "AppMediaIcons"),
]

CATEGORY_CLASS_MAP = dict(CATEGORY_ORDER)

TOKEN_RE = re.compile(
    r"[MmLlHhVvZzQqCcTtSsAa]|[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?"
)


@dataclass(frozen=True)
class IconSpec:
    category: str
    name: str
    camel_name: str
    path: Path
    primary_contours: list[list[tuple[int, int]]]
    secondary_contours: list[list[tuple[int, int]]]
    primary_codepoint: int
    secondary_codepoint: int | None


def snake_to_camel(name: str) -> str:
    parts = name.split("_")
    return parts[0] + "".join(part.capitalize() for part in parts[1:])


def shoelace_2x(pts: list[tuple[float, float]]) -> float:
    n = len(pts)
    total = 0.0
    for i in range(n):
        x1, y1 = pts[i]
        x2, y2 = pts[(i + 1) % n]
        total += x1 * y2 - x2 * y1
    return total


def point_in_polygon(
    px: float, py: float, poly: list[tuple[float, float]]
) -> bool:
    inside = False
    n = len(poly)
    for i in range(n):
        x1, y1 = poly[i]
        x2, y2 = poly[(i + 1) % n]
        if (y1 > py) != (y2 > py):
            x_intersect = (x2 - x1) * (py - y1) / (y2 - y1) + x1
            if px < x_intersect:
                inside = not inside
    return inside


def clean_polygon(pts: list[tuple[float, float]]) -> list[tuple[float, float]]:
    if not pts:
        return []
    cleaned: list[tuple[float, float]] = []
    for p in pts:
        if not cleaned or (
            abs(p[0] - cleaned[-1][0]) > 1e-6 or abs(p[1] - cleaned[-1][1]) > 1e-6
        ):
            cleaned.append(p)
    if (
        len(cleaned) > 1
        and abs(cleaned[0][0] - cleaned[-1][0]) <= 1e-6
        and abs(cleaned[0][1] - cleaned[-1][1]) <= 1e-6
    ):
        cleaned.pop()
    return cleaned


def parse_path_d(d: str) -> list[list[tuple[float, float]]]:
    tokens = TOKEN_RE.findall(d)
    idx = 0
    n = len(tokens)
    subpaths: list[list[tuple[float, float]]] = []
    cur: list[tuple[float, float]] = []
    cx, cy = 0.0, 0.0
    sx, sy = 0.0, 0.0
    cmd = ""

    def next_num() -> float:
        nonlocal idx
        val = float(tokens[idx])
        idx += 1
        return val

    def is_cmd(tok: str) -> bool:
        return len(tok) == 1 and tok.isalpha()

    while idx < n:
        if is_cmd(tokens[idx]):
            cmd = tokens[idx]
            idx += 1
        elif cmd == "":
            raise ValueError(f"Path data must start with a command: {d!r}")

        if cmd in ("M", "m"):
            if cur:
                subpaths.append(cur)
                cur = []
            x = next_num()
            y = next_num()
            if cmd == "m":
                x += cx
                y += cy
            cx, cy = x, y
            sx, sy = x, y
            cur.append((cx, cy))
            cmd = "L" if cmd == "M" else "l"
        elif cmd in ("L", "l"):
            x = next_num()
            y = next_num()
            if cmd == "l":
                x += cx
                y += cy
            cx, cy = x, y
            cur.append((cx, cy))
        elif cmd in ("H", "h"):
            x = next_num()
            if cmd == "h":
                x += cx
            cx = x
            cur.append((cx, cy))
        elif cmd in ("V", "v"):
            y = next_num()
            if cmd == "v":
                y += cy
            cy = y
            cur.append((cx, cy))
        elif cmd in ("Q", "q"):
            x1, y1, x, y = next_num(), next_num(), next_num(), next_num()
            if cmd == "q":
                x1 += cx
                y1 += cy
                x += cx
                y += cy
            steps = 8
            x0, y0 = cx, cy
            for s in range(1, steps + 1):
                t = s / steps
                mt = 1.0 - t
                px = mt * mt * x0 + 2 * mt * t * x1 + t * t * x
                py = mt * mt * y0 + 2 * mt * t * y1 + t * t * y
                cur.append((px, py))
            cx, cy = x, y
        elif cmd in ("C", "c"):
            x1, y1 = next_num(), next_num()
            x2, y2 = next_num(), next_num()
            x, y = next_num(), next_num()
            if cmd == "c":
                x1 += cx
                y1 += cy
                x2 += cx
                y2 += cy
                x += cx
                y += cy
            steps = 12
            x0, y0 = cx, cy
            for s in range(1, steps + 1):
                t = s / steps
                mt = 1.0 - t
                px = (
                    mt**3 * x0
                    + 3 * mt**2 * t * x1
                    + 3 * mt * t**2 * x2
                    + t**3 * x
                )
                py = (
                    mt**3 * y0
                    + 3 * mt**2 * t * y1
                    + 3 * mt * t**2 * y2
                    + t**3 * y
                )
                cur.append((px, py))
            cx, cy = x, y
        elif cmd in ("Z", "z"):
            cx, cy = sx, sy
            if cur:
                subpaths.append(cur)
                cur = []
            cmd = ""
        else:
            raise ValueError(f"Unsupported SVG path command {cmd!r} in {d!r}")

    if cur:
        subpaths.append(cur)

    return [p for p in (clean_polygon(sp) for sp in subpaths) if len(p) >= 3]


def parse_polygon_points(points: str) -> list[list[tuple[float, float]]]:
    nums = [float(v) for v in re.findall(r"[-+]?(?:\d*\.\d+|\d+\.?)", points)]
    if len(nums) % 2 != 0 or len(nums) < 6:
        raise ValueError(f"Invalid polygon points: {points!r}")
    pts = [(nums[i], nums[i + 1]) for i in range(0, len(nums), 2)]
    cleaned = clean_polygon(pts)
    return [cleaned] if len(cleaned) >= 3 else []


def parse_rect(elem: ET.Element) -> list[list[tuple[float, float]]]:
    if elem.attrib.get("rx") or elem.attrib.get("ry"):
        raise ValueError("Rounded <rect rx/ry> is unsupported; draw the corners as path geometry")
    x = float(elem.attrib.get("x", "0"))
    y = float(elem.attrib.get("y", "0"))
    w = float(elem.attrib["width"])
    h = float(elem.attrib["height"])
    return [[(x, y), (x + w, y), (x + w, y + h), (x, y + h)]]


def interior_point(poly: list[tuple[float, float]]) -> tuple[float, float]:
    """Returns a point guaranteed to lie strictly inside any simple polygon."""
    ys = sorted(set(p[1] for p in poly))
    best_pt = poly[0]
    best_span = -1.0
    for i in range(len(ys) - 1):
        mid_y = 0.5 * (ys[i] + ys[i + 1])
        xs: list[float] = []
        n = len(poly)
        for k in range(n):
            x1, y1 = poly[k]
            x2, y2 = poly[(k + 1) % n]
            if (y1 > mid_y) != (y2 > mid_y):
                xs.append((x2 - x1) * (mid_y - y1) / (y2 - y1) + x1)
        xs.sort()
        for k in range(0, len(xs) - 1, 2):
            span = xs[k + 1] - xs[k]
            if span > best_span:
                best_span = span
                best_pt = (0.5 * (xs[k] + xs[k + 1]), mid_y)
    return best_pt


def to_font_contours(
    svg_subpaths: list[list[tuple[float, float]]],
    force_difference: bool = False,
) -> list[list[tuple[int, int]]]:
    """Converts SVG Y-down subpaths into oriented TrueType Y-up integer contours."""
    font_polys_f: list[list[tuple[float, float]]] = []
    for sp in svg_subpaths:
        poly = [(x * SCALE, (GRID_SIZE - y) * SCALE) for x, y in sp]
        if abs(shoelace_2x(poly)) > 1e-3:
            font_polys_f.append(poly)

    # Determine nesting depth among subpaths of the same SVG element (evenodd cutouts).
    oriented: list[list[tuple[int, int]]] = []
    for i, poly in enumerate(font_polys_f):
        depth = 0
        test_x, test_y = interior_point(poly)
        for j, other in enumerate(font_polys_f):
            if i == j:
                continue
            if abs(shoelace_2x(other)) > abs(shoelace_2x(poly)):
                if point_in_polygon(test_x, test_y, other):
                    depth += 1

        want_hole = force_difference or (depth % 2 == 1)
        area2 = shoelace_2x(poly)
        # TrueType Y-up: outer solid contour MUST be CW (area2 < 0); hole MUST be CCW (area2 > 0).
        if want_hole and area2 < 0:
            poly = list(reversed(poly))
        elif not want_hole and area2 > 0:
            poly = list(reversed(poly))

        int_pts: list[tuple[int, int]] = []
        for x, y in poly:
            ix = int(round(x))
            iy = int(round(y))
            if not int_pts or (ix, iy) != int_pts[-1]:
                int_pts.append((ix, iy))
        if len(int_pts) > 1 and int_pts[0] == int_pts[-1]:
            int_pts.pop()
        if len(int_pts) >= 3:
            oriented.append(int_pts)

    return oriented


def parse_svg_file(
    svg_path: Path,
) -> tuple[list[list[tuple[int, int]]], list[list[tuple[int, int]]]]:
    raw = svg_path.read_text(encoding="utf-8")
    if "stroke-linecap=\"round\"" in raw or "stroke-linejoin=\"round\"" in raw:
        raise ValueError(f"{svg_path}: rounded stroke caps/joins are forbidden")
    if "<circle" in raw or "<ellipse" in raw:
        raise ValueError(f"{svg_path}: circle primitives are unsupported; draw circles as filled paths with L, Q or C segments, not A, S or T commands")

    root = ET.fromstring(raw)
    view_box = root.attrib.get("viewBox")
    if view_box != "0 0 24 24":
        raise ValueError(f"{svg_path}: expected viewBox='0 0 24 24', got {view_box!r}")

    primary: list[list[tuple[int, int]]] = []
    secondary: list[list[tuple[int, int]]] = []

    def walk(node: ET.Element, inherited_opacity: float) -> None:
        tag = node.tag.split("}")[-1]
        elem_opacity = inherited_opacity
        if "opacity" in node.attrib:
            elem_opacity *= float(node.attrib["opacity"])
        if "fill-opacity" in node.attrib:
            elem_opacity *= float(node.attrib["fill-opacity"])

        if tag in ("svg", "g"):
            for child in node:
                walk(child, elem_opacity)
            return

        fill = node.attrib.get("fill", root.attrib.get("fill", "currentColor"))
        if fill == "none":
            raise ValueError(f"{svg_path}: unfilled stroked elements are disallowed; expand strokes into filled paths")
        if fill != "currentColor":
            raise ValueError(f"{svg_path}: fill must be currentColor, got {fill!r}")
        if "stroke" in node.attrib and node.attrib["stroke"] != "none":
            raise ValueError(f"{svg_path}: stroked paths are disallowed; expand strokes into filled paths")

        if tag == "path":
            subpaths = parse_path_d(node.attrib["d"])
        elif tag == "polygon":
            subpaths = parse_polygon_points(node.attrib["points"])
        elif tag == "rect":
            subpaths = parse_rect(node)
        else:
            raise ValueError(f"{svg_path}: unsupported SVG tag <{tag}>")

        for sp in subpaths:
            for x, y in sp:
                if x < -0.5 or x > 24.5 or y < -0.5 or y > 24.5:
                    raise ValueError(
                        f"{svg_path}: point ({x}, {y}) exceeds 24x24 optical grid"
                    )

        force_diff = node.attrib.get("data-op") == "difference"
        contours = to_font_contours(subpaths, force_difference=force_diff)
        if elem_opacity < 0.9:
            secondary.extend(contours)
        else:
            primary.extend(contours)

    walk(root, 1.0)
    if not primary:
        raise ValueError(f"{svg_path}: icon has no primary solid geometry")
    return primary, secondary


def pad4(data: bytes) -> bytes:
    rem = len(data) % 4
    return data if rem == 0 else data + b"\x00" * (4 - rem)


def table_checksum(data: bytes) -> int:
    padded = pad4(data)
    total = 0
    for i in range(0, len(padded), 4):
        total = (total + struct.unpack(">I", padded[i : i + 4])[0]) & 0xFFFFFFFF
    return total


def encode_simple_glyph(contours: list[list[tuple[int, int]]]) -> tuple[bytes, tuple[int, int, int, int]]:
    if not contours:
        return b"", (0, 0, 0, 0)

    all_pts = [pt for c in contours for pt in c]
    xs = [p[0] for p in all_pts]
    ys = [p[1] for p in all_pts]
    xmin, ymin, xmax, ymax = min(xs), min(ys), max(xs), max(ys)

    end_pts: list[int] = []
    idx = -1
    for c in contours:
        idx += len(c)
        end_pts.append(idx)

    flags = bytearray()
    x_bytes = bytearray()
    y_bytes = bytearray()

    prev_x, prev_y = 0, 0
    for x, y in all_pts:
        dx = x - prev_x
        dy = y - prev_y
        prev_x, prev_y = x, y

        flag = 0x01  # ON_CURVE_POINT
        if dx == 0:
            flag |= 0x10  # X_IS_SAME_OR_POSITIVE_X_SHORT_VECTOR
        elif -255 <= dx <= 255:
            flag |= 0x02  # X_SHORT_VECTOR
            if dx > 0:
                flag |= 0x10
            x_bytes.append(abs(dx))
        else:
            x_bytes.extend(struct.pack(">h", dx))

        if dy == 0:
            flag |= 0x20  # Y_IS_SAME_OR_POSITIVE_Y_SHORT_VECTOR
        elif -255 <= dy <= 255:
            flag |= 0x04  # Y_SHORT_VECTOR
            if dy > 0:
                flag |= 0x20
            y_bytes.append(abs(dy))
        else:
            y_bytes.extend(struct.pack(">h", dy))

        flags.append(flag)

    header = struct.pack(">hhhhh", len(contours), xmin, ymin, xmax, ymax)
    end_pts_bytes = struct.pack(f">{len(end_pts)}H", *end_pts)
    instructions = struct.pack(">H", 0)
    raw = header + end_pts_bytes + instructions + bytes(flags) + bytes(x_bytes) + bytes(y_bytes)
    return pad4(raw), (xmin, ymin, xmax, ymax)


def build_cmap_table(codepoint_to_glyph: dict[int, int]) -> bytes:
    # Group contiguous codepoints whose glyph IDs increment by 1 into minimal format 4 segments.
    items = sorted(codepoint_to_glyph.items())
    segments: list[tuple[int, int, int]] = []  # (start, end, delta)
    for cp, gid in items:
        delta = (gid - cp) & 0xFFFF
        if segments and cp == segments[-1][1] + 1 and delta == segments[-1][2]:
            s_start, _, s_delta = segments[-1]
            segments[-1] = (s_start, cp, s_delta)
        else:
            segments.append((cp, cp, delta))
    segments.append((0xFFFF, 0xFFFF, 1))

    seg_count = len(segments)
    seg_count_x2 = seg_count * 2
    max_pow2 = 1 << int(math.floor(math.log2(seg_count)))
    search_range = 2 * max_pow2
    entry_selector = int(math.floor(math.log2(max_pow2)))
    range_shift = seg_count_x2 - search_range

    end_codes = struct.pack(f">{seg_count}H", *(s[1] for s in segments))
    start_codes = struct.pack(f">{seg_count}H", *(s[0] for s in segments))
    id_deltas = struct.pack(f">{seg_count}H", *(s[2] for s in segments))
    id_range_offsets = struct.pack(f">{seg_count}H", *([0] * seg_count))

    subtable_body = (
        struct.pack(
            ">HHHH",
            seg_count_x2,
            search_range,
            entry_selector,
            range_shift,
        )
        + end_codes
        + struct.pack(">H", 0)  # reservedPad
        + start_codes
        + id_deltas
        + id_range_offsets
    )
    subtable_len = 6 + len(subtable_body)
    subtable = struct.pack(">HHH", 4, subtable_len, 0) + subtable_body

    # Header with 2 encoding records (Unicode BMP + Windows Unicode BMP) sharing one subtable.
    subtable_offset = 4 + 2 * 8
    cmap_header = struct.pack(">HH", 0, 2)
    records = struct.pack(">HHI", 0, 3, subtable_offset) + struct.pack(
        ">HHI", 3, 1, subtable_offset
    )
    return cmap_header + records + subtable


def build_name_table(family: str = "AppIcons", style: str = "Regular") -> bytes:
    full_name = f"{family} {style}"
    ps_name = f"{family}-{style}"
    entries = [
        (1, family),
        (2, style),
        (3, f"{ps_name}:2.0"),
        (4, full_name),
        (5, "Version 2.0"),
        (6, ps_name),
    ]

    records: list[tuple[int, int, int, int, bytes]] = []
    # Platform 1 (Macintosh Roman, lang 0)
    for nid, text in entries:
        records.append((1, 0, 0, nid, text.encode("ascii")))
    # Platform 3 (Windows Unicode BMP, lang 0x0409)
    for nid, text in entries:
        records.append((3, 1, 0x0409, nid, text.encode("utf-16-be")))

    records.sort(key=lambda r: (r[0], r[1], r[2], r[3]))
    string_pool = bytearray()
    record_bytes = bytearray()
    for pid, eid, lid, nid, encoded in records:
        offset = len(string_pool)
        string_pool.extend(encoded)
        record_bytes.extend(
            struct.pack(">HHHHHH", pid, eid, lid, nid, len(encoded), offset)
        )

    string_offset = 6 + len(record_bytes)
    header = struct.pack(">HHH", 0, len(records), string_offset)
    return header + bytes(record_bytes) + bytes(string_pool)


def build_post_table(glyph_names: list[str]) -> bytes:
    # Format 2.0 post table with custom glyph names.
    header = struct.pack(
        ">IihhIIIII",
        0x00020000,  # version 2.0
        0,  # italicAngle
        0,  # underlinePosition
        0,  # underlineThickness
        1,  # isFixedPitch
        0,
        0,
        0,
        0,
    )
    num_glyphs = len(glyph_names)
    indices: list[int] = []
    pascal_strings = bytearray()
    extra_idx = 258
    for name in glyph_names:
        if name == ".notdef":
            indices.append(0)
        else:
            indices.append(extra_idx)
            extra_idx += 1
            encoded = name.encode("ascii")
            pascal_strings.append(len(encoded))
            pascal_strings.extend(encoded)

    return (
        header
        + struct.pack(">H", num_glyphs)
        + struct.pack(f">{num_glyphs}H", *indices)
        + bytes(pascal_strings)
    )


def build_ttf(icons: list[IconSpec]) -> bytes:
    glyph_names: list[str] = [".notdef"]
    glyph_bytes_list: list[bytes] = [b""]  # .notdef empty glyph
    glyph_bboxes: list[tuple[int, int, int, int]] = [(0, 0, 0, 0)]
    glyph_max_pts = 0
    glyph_max_contours = 0
    codepoint_to_glyph: dict[int, int] = {}

    def add_glyph(name: str, codepoint: int, contours: list[list[tuple[int, int]]]) -> None:
        nonlocal glyph_max_pts, glyph_max_contours
        gid = len(glyph_names)
        gbytes, bbox = encode_simple_glyph(contours)
        glyph_names.append(name)
        glyph_bytes_list.append(gbytes)
        glyph_bboxes.append(bbox)
        codepoint_to_glyph[codepoint] = gid
        pts_count = sum(len(c) for c in contours)
        glyph_max_pts = max(glyph_max_pts, pts_count)
        glyph_max_contours = max(glyph_max_contours, len(contours))

    for icon in icons:
        add_glyph(icon.name, icon.primary_codepoint, icon.primary_contours)
    for icon in icons:
        if icon.secondary_codepoint is not None and icon.secondary_contours:
            add_glyph(
                f"{icon.name}_duotone",
                icon.secondary_codepoint,
                icon.secondary_contours,
            )

    num_glyphs = len(glyph_names)

    # glyf & loca (long 32-bit offsets)
    glyf = bytearray()
    loca_offsets: list[int] = []
    for gb in glyph_bytes_list:
        loca_offsets.append(len(glyf))
        glyf.extend(gb)
    loca_offsets.append(len(glyf))
    loca = struct.pack(f">{len(loca_offsets)}I", *loca_offsets)

    non_empty_bboxes = [b for b, gb in zip(glyph_bboxes, glyph_bytes_list) if gb]
    g_xmin = min(b[0] for b in non_empty_bboxes)
    g_ymin = min(b[1] for b in non_empty_bboxes)
    g_xmax = max(b[2] for b in non_empty_bboxes)
    g_ymax = max(b[3] for b in non_empty_bboxes)

    # hmtx: uniform 960 advance width with per-glyph lsb matching xMin
    hmtx = bytearray()
    min_lsb = UNITS_PER_EM
    min_rsb = UNITS_PER_EM
    x_max_extent = 0
    for bbox, gb in zip(glyph_bboxes, glyph_bytes_list):
        if gb:
            lsb = bbox[0]
            rsb = UNITS_PER_EM - bbox[2]
            min_lsb = min(min_lsb, lsb)
            min_rsb = min(min_rsb, rsb)
            x_max_extent = max(x_max_extent, bbox[2])
            hmtx.extend(struct.pack(">Hh", UNITS_PER_EM, lsb))
        else:
            hmtx.extend(struct.pack(">Hh", UNITS_PER_EM, 0))

    # head (54 bytes, checkSumAdjustment patched after assembly)
    head = bytearray(
        struct.pack(
            ">IIIIHHQQhhhhHHhhh",
            0x00010000,  # majorVersion.minorVersion
            0x00020000,  # fontRevision 2.0
            0,  # checkSumAdjustment placeholder
            0x5F0F3CF5,  # magicNumber
            0x000B,  # flags
            UNITS_PER_EM,
            0,  # created
            0,  # modified
            g_xmin,
            g_ymin,
            g_xmax,
            g_ymax,
            0,  # macStyle
            8,  # lowestRecPPEM
            2,  # fontDirectionHint
            1,  # indexToLocFormat = long (32-bit)
            0,  # glyphDataFormat
        )
    )

    # hhea (36 bytes)
    hhea = struct.pack(
        ">IhhhHhhhhhhhhhhhH",
        0x00010000,  # version
        UNITS_PER_EM,  # ascent
        0,  # descent
        0,  # lineGap
        UNITS_PER_EM,  # advanceWidthMax
        min_lsb,
        min_rsb,
        x_max_extent,
        1,  # caretSlopeRise
        0,  # caretSlopeRun
        0,  # caretOffset
        0,
        0,
        0,
        0,  # reserved
        0,  # metricDataFormat
        num_glyphs,  # numberOfHMetrics
    )

    # maxp (32 bytes, version 1.0)
    maxp = struct.pack(
        ">IHHHHHHHHHHHHHH",
        0x00010000,
        num_glyphs,
        glyph_max_pts,
        glyph_max_contours,
        0,  # maxCompositePoints
        0,  # maxCompositeContours
        1,  # maxZones
        0,  # maxTwilightPoints
        0,  # maxStorage
        0,  # maxFunctionDefs
        0,  # maxInstructionDefs
        0,  # maxStackElements
        0,  # maxSizeOfInstructions
        0,  # maxComponentElements
        0,  # maxComponentDepth
    )

    # OS/2 (version 3, 96 bytes)
    first_cp = min(codepoint_to_glyph.keys())
    last_cp = max(codepoint_to_glyph.keys())
    os2 = struct.pack(
        ">HhHHHhhhhhhhhhhh10sIIII4sHHHhhhHHIIhhHHH",
        3,  # version
        UNITS_PER_EM,  # xAvgCharWidth
        400,  # usWeightClass
        5,  # usWidthClass
        0,  # fsType
        UNITS_PER_EM // 2,  # ySubscriptXSize
        UNITS_PER_EM // 2,  # ySubscriptYSize
        0,  # ySubscriptXOffset
        0,  # ySubscriptYOffset
        UNITS_PER_EM // 2,  # ySuperscriptXSize
        UNITS_PER_EM // 2,  # ySuperscriptYSize
        0,  # ySuperscriptXOffset
        UNITS_PER_EM // 2,  # ySuperscriptYOffset
        40,  # yStrikeoutSize
        UNITS_PER_EM // 2,  # yStrikeoutPosition
        0,  # sFamilyClass
        b"\x02\x00\x05\x09\x00\x00\x00\x00\x00\x00",  # panose
        0,  # ulUnicodeRange1
        0x10000000,  # ulUnicodeRange2 (Private Use Area bit 60 -> bit 28)
        0,  # ulUnicodeRange3
        0,  # ulUnicodeRange4
        b"EZRD",  # achVendID
        0x00C0,  # fsSelection (REGULAR | USE_TYPO_METRICS)
        first_cp,  # usFirstCharIndex
        last_cp,  # usLastCharIndex
        UNITS_PER_EM,  # sTypoAscender
        0,  # sTypoDescender
        0,  # sTypoLineGap
        UNITS_PER_EM,  # usWinAscent
        0,  # usWinDescent
        1,  # ulCodePageRange1
        0,  # ulCodePageRange2
        UNITS_PER_EM,  # sxHeight
        UNITS_PER_EM,  # sCapHeight
        0,  # usDefaultChar
        32,  # usBreakChar
        1,  # usMaxContext
    )

    tables = {
        "OS/2": os2,
        "cmap": build_cmap_table(codepoint_to_glyph),
        "glyf": bytes(glyf),
        "head": bytes(head),
        "hhea": hhea,
        "hmtx": bytes(hmtx),
        "loca": loca,
        "maxp": maxp,
        "name": build_name_table(),
        "post": build_post_table(glyph_names),
    }

    sorted_tags = sorted(tables.keys())
    num_tables = len(sorted_tags)
    max_pow2 = 1 << int(math.floor(math.log2(num_tables)))
    search_range = max_pow2 * 16
    entry_selector = int(math.floor(math.log2(max_pow2)))
    range_shift = num_tables * 16 - search_range

    offset = 12 + num_tables * 16
    directory = bytearray()
    body = bytearray()
    head_offset = 0

    for tag in sorted_tags:
        raw = tables[tag]
        csum = table_checksum(raw)
        if tag == "head":
            head_offset = offset
        directory.extend(
            struct.pack(">4sIII", tag.encode("ascii"), csum, offset, len(raw))
        )
        padded = pad4(raw)
        body.extend(padded)
        offset += len(padded)

    sfnt_header = struct.pack(
        ">IHHHH",
        0x00010000,
        num_tables,
        search_range,
        entry_selector,
        range_shift,
    )
    font = bytearray(sfnt_header + directory + body)
    whole_csum = table_checksum(bytes(font))
    adjustment = (0xB1B0AFBA - whole_csum) & 0xFFFFFFFF
    struct.pack_into(">I", font, head_offset + 8, adjustment)
    return bytes(font)


def generate_category_dart(category: str, class_name: str, icons: list[IconSpec]) -> str:
    lines = [
        "// GENERATED CODE - DO NOT MODIFY BY HAND.",
        "// Run `python3 packages/design_system/tool/generate_icons.py` to regenerate.",
        "",
        "import 'package:flutter/widgets.dart';",
        "",
        f"abstract final class {class_name} {{",
        "  static const String _fontFamily = 'AppIcons';",
        "  static const String _fontPackage = 'design_system';",
        "",
    ]

    for icon in icons:
        lines.extend(
            [
                f"  static const IconData {icon.camel_name} = IconData(",
                f"    0x{icon.primary_codepoint:04x},",
                "    fontFamily: _fontFamily,",
                "    fontPackage: _fontPackage,",
                "  );",
            ]
        )

    lines.append("")
    lines.append("  static const Map<String, IconData> all = {")
    for icon in icons:
        lines.append(f"    '{icon.name}': {icon.camel_name},")
    lines.append("  };")
    lines.append("}")
    lines.append("")
    return "\n".join(lines)


def generate_app_icons_dart(icons: list[IconSpec]) -> str:
    by_category: dict[str, list[IconSpec]] = {cat: [] for cat, _ in CATEGORY_ORDER}
    for icon in icons:
        by_category[icon.category].append(icon)

    sorted_categories = sorted(cat for cat, _ in CATEGORY_ORDER)

    lines = [
        "// GENERATED CODE - DO NOT MODIFY BY HAND.",
        "// Run `python3 packages/design_system/tool/generate_icons.py` to regenerate.",
        "// ignore_for_file: avoid_classes_with_only_static_members",
        "",
    ]

    for category in sorted_categories:
        lines.append(
            f"import 'package:design_system/src/tokens/icons/{category}_icons.dart';"
        )
    lines.append("import 'package:flutter/widgets.dart';")

    lines.append("")
    for category in sorted_categories:
        lines.append(
            f"export 'package:design_system/src/tokens/icons/{category}_icons.dart';"
        )

    lines.extend(
        [
            "",
            "abstract final class AppIcons {",
            "  static const String fontFamily = 'AppIcons';",
            "  static const String fontPackage = 'design_system';",
            "",
        ]
    )

    for category, class_name in CATEGORY_ORDER:
        cat_icons = by_category[category]
        if not cat_icons:
            continue
        for icon in sorted(cat_icons, key=lambda i: i.name):
            decl = f"  static const IconData {icon.camel_name} = {class_name}.{icon.camel_name};"
            if len(decl) <= 80:
                lines.append(decl)
            else:
                lines.append(f"  static const IconData {icon.camel_name} =")
                lines.append(f"      {class_name}.{icon.camel_name};")
        lines.append("")

    lines.append("  static const Map<String, IconData> all = {")
    for icon in sorted(icons, key=lambda i: i.name):
        lines.append(f"    '{icon.name}': {icon.camel_name},")
    lines.append("  };")
    lines.append("")

    lines.append("  static const Map<String, Map<String, IconData>> categories = {")
    for category, class_name in CATEGORY_ORDER:
        lines.append(f"    '{category}': {class_name}.all,")
    lines.append("  };")
    lines.append("")

    lines.append("  static const Map<int, IconData> secondaryByCodePoint = {")
    for icon in sorted(icons, key=lambda i: i.primary_codepoint):
        if icon.secondary_codepoint is None:
            continue
        lines.append(
            f"    0x{icon.primary_codepoint:04x}: IconData("
            f"0x{icon.secondary_codepoint:04x}, "
            "fontFamily: fontFamily, fontPackage: fontPackage),"
        )
    lines.append("  };")
    lines.append("")

    lines.extend(
        [
            "  static IconData? secondaryOf(IconData icon) {",
            "    if (icon.fontFamily != fontFamily || icon.fontPackage != fontPackage) {",
            "      return null;",
            "    }",
            "    return secondaryByCodePoint[icon.codePoint];",
            "  }",
            "}",
            "",
        ]
    )

    return "\n".join(lines)


def load_icons(icons_dir: Path) -> list[IconSpec]:
    svg_files: list[tuple[str, str, Path]] = []
    seen_names: dict[str, Path] = {}

    for entry in sorted(icons_dir.iterdir()):
        if not entry.is_dir():
            if entry.suffix == ".svg":
                raise ValueError(
                    f"Uncategorized icon found at {entry}; move it into a category folder"
                )
            continue
        category = entry.name
        if category not in CATEGORY_CLASS_MAP:
            raise ValueError(
                f"Unknown icon category {category!r}; expected one of {list(CATEGORY_CLASS_MAP)}"
            )
        for svg_path in sorted(entry.glob("*.svg")):
            name = svg_path.stem
            if name in seen_names:
                raise ValueError(
                    f"Duplicate icon name {name!r} in {svg_path} and {seen_names[name]}"
                )
            seen_names[name] = svg_path
            svg_files.append((category, name, svg_path))

    if not svg_files:
        raise ValueError(f"No categorized SVGs found under {icons_dir}")

    # Deterministic alphabetical codepoint allocation by icon name.
    svg_files.sort(key=lambda item: item[1])

    specs: list[IconSpec] = []
    for idx, (category, name, svg_path) in enumerate(svg_files):
        primary, secondary = parse_svg_file(svg_path)
        primary_cp = PRIMARY_BASE + idx
        secondary_cp = (SECONDARY_BASE + idx) if secondary else None
        specs.append(
            IconSpec(
                category=category,
                name=name,
                camel_name=snake_to_camel(name),
                path=svg_path,
                primary_contours=primary,
                secondary_contours=secondary,
                primary_codepoint=primary_cp,
                secondary_codepoint=secondary_cp,
            )
        )

    return specs


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--check",
        action="store_true",
        help="Verify SVGs and generated artifacts without writing files.",
    )
    args = parser.parse_args()

    pkg_root = Path(__file__).resolve().parent.parent
    icons_dir = pkg_root / "icons"
    font_out = pkg_root / "assets" / "fonts" / "AppIcons.ttf"
    tokens_dir = pkg_root / "lib" / "src" / "tokens"
    cat_dart_dir = tokens_dir / "icons"
    facade_out = tokens_dir / "app_icons.dart"

    icons = load_icons(icons_dir)
    ttf_bytes = build_ttf(icons)

    by_category: dict[str, list[IconSpec]] = {cat: [] for cat, _ in CATEGORY_ORDER}
    for icon in icons:
        by_category[icon.category].append(icon)

    generated_files: dict[Path, bytes] = {font_out: ttf_bytes}
    for category, class_name in CATEGORY_ORDER:
        cat_icons = sorted(by_category[category], key=lambda i: i.name)
        dart_src = generate_category_dart(category, class_name, cat_icons)
        generated_files[cat_dart_dir / f"{category}_icons.dart"] = dart_src.encode(
            "utf-8"
        )
    generated_files[facade_out] = generate_app_icons_dart(icons).encode("utf-8")

    if args.check:
        mismatches = []
        for path, expected in generated_files.items():
            if not path.exists() or path.read_bytes() != expected:
                mismatches.append(str(path))
        if mismatches:
            print("Out-of-date generated icon files:", file=sys.stderr)
            for m in mismatches:
                print(f"  - {m}", file=sys.stderr)
            return 1
        print(f"Verified {len(icons)} icons ({sum(1 for i in icons if i.secondary_codepoint)} duotone).")
        return 0

    cat_dart_dir.mkdir(parents=True, exist_ok=True)
    font_out.parent.mkdir(parents=True, exist_ok=True)
    for path, content in generated_files.items():
        path.write_bytes(content)

    duotone_count = sum(1 for i in icons if i.secondary_codepoint is not None)
    print(
        f"Compiled {len(icons)} icons "
        f"({duotone_count} duotone) -> {font_out.name} ({len(ttf_bytes)} bytes)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
