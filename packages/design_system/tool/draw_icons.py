#!/usr/bin/env python3
"""Draws the EasyRide signature icons and expands them into fill-only SVG sources.

The set follows two rules taken from the brand mark:
- one solid core: a single heavy filled part carries each icon
- one slice: the 2 unit outline opens once, always along the same 45 degree line

Needs shapely, and only when an icon is redrawn:
    pip install shapely
    python3 packages/design_system/tool/draw_icons.py [name ...]
    python3 packages/design_system/tool/generate_icons.py
Icons that are missing here (arrows, chevrons, checks and other quiet glyphs)
keep their hand-placed SVG sources.
"""

from __future__ import annotations

import math
import re
import sys
from pathlib import Path

from shapely import affinity
from shapely.geometry import LineString, MultiPolygon, Point, Polygon, box
from shapely.ops import unary_union

ICONS_DIR = Path(__file__).resolve().parent.parent / "icons"
STROKE = 2.0
SLICE_WIDTH = 1.7
STRIKE_CLEARANCE = 1.5
TOKEN = re.compile(r"[MLHVCQAZ]|-?\d*\.?\d+")


def _arc(x0, y0, r, large, sweep, x1, y1):
    dx, dy = (x0 - x1) / 2, (y0 - y1) / 2
    r = max(r, math.hypot(dx, dy))
    reach = math.sqrt(max(0.0, r * r / (dx * dx + dy * dy) - 1))
    sign = -1 if large == sweep else 1
    cx = sign * reach * dy + (x0 + x1) / 2
    cy = -sign * reach * dx + (y0 + y1) / 2
    start = math.atan2(y0 - cy, x0 - cx)
    delta = math.atan2(y1 - cy, x1 - cx) - start
    if sweep and delta < 0:
        delta += 2 * math.pi
    if not sweep and delta > 0:
        delta -= 2 * math.pi
    steps = max(6, int(abs(delta) * 10))
    return [
        (cx + r * math.cos(start + delta * i / steps), cy + r * math.sin(start + delta * i / steps))
        for i in range(1, steps + 1)
    ]


def _bezier(points, steps=14):
    out = []
    for i in range(1, steps + 1):
        level, t = points, i / steps
        while len(level) > 1:
            level = [
                (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
                for a, b in zip(level, level[1:])
            ]
        out.append(level[0])
    return out


def subpaths(d):
    """Flattens an absolute M L H V C Q A Z path; arcs are `A r large sweep x y`."""
    tokens, i, cmd = TOKEN.findall(d), 0, ""
    result, points = [], []

    def take(count):
        nonlocal i
        values = [float(v) for v in tokens[i : i + count]]
        i += count
        return values

    while i < len(tokens):
        if tokens[i].isalpha():
            cmd = tokens[i]
            i += 1
        if cmd == "M":
            if points:
                result.append((points, False))
            points, cmd = [tuple(take(2))], "L"
        elif cmd == "L":
            points.append(tuple(take(2)))
        elif cmd == "H":
            points.append((take(1)[0], points[-1][1]))
        elif cmd == "V":
            points.append((points[-1][0], take(1)[0]))
        elif cmd in "CQ":
            v = take(6 if cmd == "C" else 4)
            points += _bezier([points[-1], *zip(v[::2], v[1::2])])
        elif cmd == "A":
            r, large, sweep, x, y = take(5)
            points += _arc(*points[-1], r, large, sweep, x, y)
        elif cmd == "Z":
            result.append((points, True))
            points = []
    if points:
        result.append((points, False))
    return result


def line(d, width=STROKE):
    shapes = []
    for points, closed in subpaths(d):
        if closed:
            points = [*points, points[0]]
        shape = LineString(points).buffer(width / 2, cap_style="flat", join_style="round")
        if closed:
            shape = shape.union(Point(points[0]).buffer(width / 2))
        shapes.append(shape)
    return unary_union(shapes)


def fill(d, soften=0.0):
    shape = unary_union([Polygon(points).buffer(0) for points, _ in subpaths(d)])
    return shape.buffer(-soften).buffer(soften) if soften else shape


def disc(x, y, r):
    return Point(x, y).buffer(r, 16)


def ring(x, y, r, width=STROKE):
    return disc(x, y, r + width / 2) - disc(x, y, r - width / 2)


def block(x, y, w, h, r=0.0):
    return box(x + r, y + r, x + w - r, y + h - r).buffer(r) if r else box(x, y, x + w, y + h)


def frame(x, y, w, h, r, width=STROKE):
    half = width / 2
    return block(x - half, y - half, w + width, h + width, r + half) - block(
        x + half, y + half, w - width, h - width, max(r - half, 0.01)
    )


def slice_at(x, y, reach=2.4):
    band = box(x - reach, y - SLICE_WIDTH / 2, x + reach, y + SLICE_WIDTH / 2)
    return affinity.rotate(band, -45, origin=(x, y))


def struck(shape):
    """Crosses an icon out along the falling diagonal with clear space around it."""
    clearance = line("M1 1 L23 23", STROKE + 2 * STRIKE_CLEARANCE)
    return (shape - clearance) | line("M3 3 L21 21")


PIN = "M12 21.2 L6.4 14.6 A7.3 1 1 17.6 14.6 Z"
BUBBLE = "M12 3.5 A8.3 1 1 7.9 19 L3.6 20.4 L5 16.2 A8.3 0 1 12 3.5 Z"
SHEET = "M13.4 3 H7 A2 0 0 5 5 V19 A2 0 0 7 21 H17 A2 0 0 19 19 V8.6 Z"
FOLD = "M12.6 3 L19 9.4 H14.2 A1.6 0 1 12.6 7.8 Z"
STEM = "M10.9 7 H13.1 L12.8 13.4 H11.2 Z"
SHOULDERS = "M4 21 V19.6 A5.6 0 1 9.6 14 H14.4 A5.6 0 1 20 19.6 V21 Z"
SMALL_SHOULDERS = "M2 20.5 V19.4 A5 0 1 7 14.4 H11 A5 0 1 16 19.4 V20.5 Z"
CLOUD_PICTURE = "M3 18.6 L8.4 12.2 L12 16 L14.6 13.4 L21 19.4 V20.4 H3 Z"

message_circle = (line(BUBBLE) - slice_at(18, 6)) | disc(8.2, 11.8, 1.25) | disc(12, 11.8, 1.25) | disc(15.8, 11.8, 1.25)
picture = (frame(3, 4, 18, 16, 3) - slice_at(15.4, 4)) | (fill(CLOUD_PICTURE) & block(3, 4, 18, 16, 3)) | disc(8.4, 8.9, 1.6)
eye = line("M2.4 12 C5 7.4 8.2 5.2 12 5.2 C15.8 5.2 19 7.4 21.6 12 C19 16.6 15.8 18.8 12 18.8 C8.2 18.8 5 16.6 2.4 12 Z")
lens = ring(10.5, 10.5, 7) | line("M15.4 15.4 L21.4 21.4", 3)
wave = line("M2.6 9.4 A13.4 0 1 21.4 9.4") | line("M6 13 A8.6 0 1 18 13")
gear = unary_union([affinity.rotate(block(10.2, 1.6, 3.6, 5, 0.8), a, origin=(12, 12)) for a in range(0, 360, 45)])

ICONS = {
    # navigation
    "activity": (frame(4, 3, 16, 18, 3.5) - slice_at(14.8, 3)) | disc(8.6, 8.4, 1.7) | disc(8.6, 15.6, 1.7)
    | line("M8.6 8.4 V15.6", 1.4) | line("M12.2 8.4 H16.6") | line("M12.2 15.6 H16.6"),
    "compass": (ring(12, 12, 9) - slice_at(18.4, 5.6)) | (fill("M16.6 7.4 L13.8 13.8 L7.4 16.6 L10.2 10.2 Z") - disc(12, 12, 1.1)),
    "dashboard": block(3, 3, 8, 10, 2) | frame(15, 4, 5, 4, 1.2) | frame(15, 13, 5, 7, 1.2) | frame(4, 17, 6, 3, 1.2),
    "locate": ring(12, 12, 6.5) | disc(12, 12, 2.6) | line("M12 1.6 V6 M12 18 V22.4 M1.6 12 H6 M18 12 H22.4"),
    "navigation": line("M12 3.2 L19.8 20.2 L12 16.6 L4.2 20.2 Z") | fill("M12 3.2 L19.8 20.2 L12 16.6 Z"),
    "route": disc(6, 18.6, 3.2) | ring(18, 5.4, 2.3)
    | line("M8.4 18.6 H15.8 A3.3 0 0 15.8 12 H8.2 A3.3 0 1 8.2 5.4 H15"),
    # transport
    "car": ((line("M6 11 L7.6 6.8 A2 0 1 9.5 5.5 H13.6 A2.4 0 1 15.4 6.3 L19 11") | line("M12 5.5 V11")
        | fill("M2 13 A3 0 1 5 10 H18.4 A3.6 0 1 22 13.6 V16 A1.6 0 1 20.4 17.6 H3.6 A1.6 0 1 2 16 Z"))
        - disc(7, 17.4, 3.6) - disc(17, 17.4, 3.6)) | ring(7, 17.4, 1.6) | ring(17, 17.4, 1.6),
    "car_front": line("M5.4 11 L7 6.4 A2 0 1 8.9 5 H15.1 A2 0 1 17 6.4 L18.6 11")
    | (block(3, 10, 18, 8.4, 2.6) - disc(7.4, 14.2, 1.3) - disc(16.6, 14.2, 1.3))
    | block(4.4, 17, 3.4, 3.8, 1) | block(16.2, 17, 3.4, 3.8, 1),
    "plate_number": (frame(2.6, 5.4, 18.8, 13.2, 2.8) - slice_at(16.6, 5.4))
    | line("M6.4 16 L9.2 9.6 L12 16 M7.4 14 H11") | line("M14.2 11.4 L16.6 9.9 V16"),
    "tuktuk": fill("M4.4 7.4 L5.2 4.4 A3.2 0 1 8.3 2 H15.7 A3.2 0 1 18.8 4.4 L19.6 7.4 Z", 0.4)
    | line("M6.6 7 L5.4 16.4 A2 0 0 7.4 18.6 H16.6 A2 0 0 18.6 16.4 L17.4 7") | line("M6 12.2 H18")
    | disc(8.9, 15.4, 1.25) | disc(15.1, 15.4, 1.25) | block(10.6, 17, 2.8, 5.4, 1.3)
    | line("M2.6 8.8 V12.2 M21.4 8.8 V12.2"),
    "flag": line("M5 2.4 V21.8") | fill("M5 3.4 H19.6 L16.4 8.7 L19.6 14 H5 Z", 0.5),
    "pickup": (ring(12, 12, 9) - slice_at(18.4, 5.6)) | disc(12, 12, 4),
    "pin": (line(PIN) - slice_at(17.2, 4.8)) | disc(12, 9.9, 2.8),
    "pin_filled": fill(PIN).buffer(1) - disc(12, 9.9, 3),
    "pin_off": struck(line(PIN) | disc(12, 9.9, 2.8)),
    # communication
    "bell": (line("M5 17 V11 A7 0 1 19 11 V17") - slice_at(17, 6)) | line("M2.8 17 H21.2") | fill("M8.6 19 H15.4 A3.4 0 1 8.6 19 Z"),
    "inbox": (line("M3 14 L5 5.6 A2 0 1 7 4 H17 A2 0 1 19 5.6 L21 14") - slice_at(14.8, 4))
    | fill("M2 13 H7.6 A1.6 0 1 9 13.8 A3.4 0 0 15 13.8 A1.6 0 1 16.4 13 H22 V18 A3 0 1 19 21 H5 A3 0 1 2 18 Z"),
    "mail": frame(3, 5, 18, 14, 3) | fill("M3.2 5.2 H20.8 L13.2 12.4 A1.8 0 1 10.8 12.4 Z"),
    "message_circle": message_circle,
    "message_circle_off": struck(line(BUBBLE)),
    "message_square": (line("M6 4 H18 A3 0 1 21 7 V14 A3 0 1 18 17 H9 L4.4 20.6 V17 A3 0 1 3 14 V7 A3 0 1 6 4 Z") - slice_at(15.4, 4))
    | line("M7.4 8.6 H16.6 M7.4 12.4 H13"),
    "messages_square": fill("M4 2 H13 A3 0 1 16 5 V10 A3 0 1 13 13 H7.4 L3 16.4 A1 0 1 2 15.6 V4 A2 0 1 4 2 Z", 0.4)
    | line("M18.6 9 H19 A2 0 1 21 11 V20.4 L17.4 17.6 H11 A2 0 1 9.2 16.4"),
    "phone": fill("M4.6 2.6 H7.6 A1.6 0 1 9.2 3.8 L10 7.2 A1.6 0 1 9.5 8.8 L7.8 10.2 A13 0 0 13.8 16.2 L15.2 14.5 A1.6 0 1 16.8 14 L20.2 14.8 A1.6 0 1 21.4 16.4 V19.4 A2 0 1 19.4 21.4 A16.8 0 1 2.6 4.6 A2 0 1 4.6 2.6 Z")
    | line("M13.4 3.4 A7.4 0 1 20.6 10.6"),
    # status
    "alert_circle": (ring(12, 12, 9) - slice_at(18.4, 5.6)) | fill(STEM) | disc(12, 16.4, 1.35),
    "alert_triangle": (line("M10.4 4.6 A1.9 0 1 13.6 4.6 L21 17.4 A1.9 0 1 19.4 20.2 H4.6 A1.9 0 1 3 17.4 Z") - slice_at(17, 10.4))
    | fill("M10.9 8.4 H13.1 L12.8 13.6 H11.2 Z") | disc(12, 16.4, 1.3),
    "check_circle": (ring(12, 12, 9) - line("M12 14.6 L22 4.6", 5)) | line("M7.6 11 L11.6 15 L21.4 5.2", 2.4),
    "clock": (ring(12, 12, 9) - slice_at(18.4, 5.6)) | line("M12 6.6 V12 L16 14.6", 2.4),
    "close_circle": (ring(12, 12, 9) - slice_at(18.4, 5.6)) | line("M8.8 8.8 L15.2 15.2 M15.2 8.8 L8.8 15.2", 2.2),
    "eye": (eye - slice_at(17.4, 6.9)) | disc(12, 12, 3.2),
    "eye_off": struck(eye | disc(12, 12, 3.2)),
    "info": (ring(12, 12, 9) - slice_at(18.4, 5.6)) | block(10.9, 10.4, 2.2, 7) | disc(12, 7.5, 1.35),
    "timer": (ring(12, 13.4, 7.8) - slice_at(17.5, 7.9)) | block(8.6, 1.4, 6.8, 2.6, 0.8) | fill("M11 13.8 L16 9.4 L13 15.2 A1.4 0 1 11 13.8 Z", 0.2),
    "wifi_off": struck(wave) | disc(12, 18.8, 1.9),
    # places
    "briefcase": (frame(3, 7, 18, 13, 2.6) | line("M8.4 7 V5 A1.6 0 1 10 3.4 H14 A1.6 0 1 15.6 5 V7"))
    | (fill("M3 13 H21 V20 H3 Z") & block(3, 7, 18, 13, 2.6)) - block(10.4, 11, 3.2, 4.4, 1) | block(11.2, 11.6, 1.6, 3, 0.6),
    "building": (line("M5 21 V5 A2 0 1 7 3 H17 A2 0 1 19 5 V21") - slice_at(14.6, 3)) | line("M2.6 21 H21.4") | block(10, 15, 4, 6)
    | block(8.2, 6.6, 2.4, 2.4, 0.4) | block(13.4, 6.6, 2.4, 2.4, 0.4) | block(8.2, 10.8, 2.4, 2.4, 0.4) | block(13.4, 10.8, 2.4, 2.4, 0.4),
    "coffee": fill("M3 9 H17 V16 A5 0 1 12 21 H8 A5 0 1 3 16 Z") | line("M16.6 10.8 H18 A2.8 0 1 18 16.4 H16.4")
    | line("M8 2.4 V6.4 M12 2.4 V6.4"),
    "dumbbell": block(4.4, 5.6, 4, 12.8, 1.4) | block(15.6, 5.6, 4, 12.8, 1.4) | line("M8 12 H16") | line("M2.2 8.8 V15.2 M21.8 8.8 V15.2"),
    "graduation_cap": fill("M12 3.4 L23 9 L12 14.6 L1 9 Z", 0.4) | line("M6 13.4 V17 C8 19.6 16 19.6 18 17 V13.4") | line("M21.4 9.6 V16.6"),
    "heart": (line("M12 20.4 L4.4 12.8 A5 0 1 11.5 5.8 L12 6.3 L12.5 5.8 A5 0 1 19.6 12.8 Z") - slice_at(19.4, 5.9)) | line("M7.2 10.6 A2.4 0 1 9.3 7.6"),
    "home": (line("M4 20.6 V10.9 A2 0 1 4.7 9.4 L10.7 4.2 A2 0 1 13.3 4.2 L19.3 9.4 A2 0 1 20 10.9 V20.6 Z") - slice_at(16.7, 7.1))
    | fill("M9 20.6 V15.8 A3 0 1 15 15.8 V20.6 Z"),
    "hospital": (frame(3.4, 3.4, 17.2, 17.2, 3.4) - slice_at(15, 3.4)) | block(10.4, 7.4, 3.2, 9.2, 0.4) | block(7.4, 10.4, 9.2, 3.2, 0.4),
    "landmark": fill("M12 2 L21.4 7.2 V10 H2.6 V7.2 Z", 0.4) - disc(12, 6.7, 1.1) | line("M5.6 11.4 V18 M12 11.4 V18 M18.4 11.4 V18") | line("M2.6 20.4 H21.4", 2.4),
    "shopping_cart": line("M1.8 3.4 H4.6 L6.8 15.6 H18.6") | fill("M5.6 6 H21.8 L20 13.6 H7 Z", 0.4) | disc(8.4, 19.6, 1.8) | disc(17.4, 19.6, 1.8),
    "store": fill("M4 3 H20 L22 9 A2.9 0 1 17 10.4 A3.4 0 1 12 10.4 A3.4 0 1 7 10.4 A2.9 0 1 2 9 Z", 0.2)
    | line("M4.4 13.4 V20.6 H19.6 V13.4") | block(9.6, 15, 4.8, 5.6, 0.4),
    # account
    "account": ring(12, 7.4, 4) | fill(SHOULDERS),
    "account_check": ring(9, 7.8, 3.6) | fill(SMALL_SHOULDERS) | line("M15.4 9.4 L17.8 11.8 L22.6 7", 2.2),
    "account_off": ring(9, 7.8, 3.6) | fill(SMALL_SHOULDERS) | line("M16.6 7 L21.8 12.2 M21.8 7 L16.6 12.2", 2.2),
    "file_check": line(SHEET) | fill(FOLD) | line("M8.4 13.6 L11 16.2 L15.8 11.4", 2.2),
    "file_text": line(SHEET) | fill(FOLD) | line("M8.4 12.6 H15.6 M8.4 16.6 H12.8"),
    "life_buoy": ring(12, 12, 9) | ring(12, 12, 3.8)
    | (ring(12, 12, 6.4, 5.2) & unary_union([fill("M12 12 L15.2 0 H24 V8.8 Z"), fill("M12 12 L8.8 24 H0 V15.2 Z")])),
    "lock": (block(4, 10, 16, 11.6, 3) - disc(12, 14.6, 1.6) - block(11.2, 15, 1.6, 3.4, 0.4)) | line("M7.6 10.6 V7.4 A4.4 0 1 16.4 7.4 V10.6"),
    "shield": line("M12 2.8 L19.8 5.6 V11.4 C19.8 16 16.6 19.4 12 21.2 C7.4 19.4 4.2 16 4.2 11.4 V5.6 Z")
    | fill("M12 2.8 L19.8 5.6 V11.4 C19.8 16 16.6 19.4 12 21.2 Z"),
    "users": ring(9, 7.8, 3.6) | fill(SMALL_SHOULDERS) | line("M15.4 4.4 A3.6 0 1 15.4 11.2") | line("M18 14.8 A5 0 1 21.4 19.4 V20.5"),
    # finance
    "banknote": (frame(2.6, 5.4, 18.8, 13.2, 2.8) - slice_at(15.6, 5.4)) | disc(12, 12, 3.2) | disc(6.4, 12, 1.1) | disc(17.6, 12, 1.1),
    "chart_bars": frame(4, 14, 3, 6, 0.8) | frame(10.5, 9, 3, 11, 0.8) | block(16, 3, 5, 18, 1.4),
    "receipt": (line("M5 20.8 V5 A2 0 1 7 3 H17 A2 0 1 19 5 V20.8 L16.7 19 L14.3 20.8 L12 19 L9.7 20.8 L7.3 19 Z") - slice_at(14.6, 3))
    | line("M8.6 8 H12.6") | block(8.6, 11.6, 6.8, 3, 0.5),
    "wallet": (line("M20 9.6 V8 A2.6 0 0 17.4 5.4 H5.6 A2.6 0 0 3 8 V17 A2.6 0 0 5.6 19.6 H17.4 A2.6 0 0 20 17 V15.4") - slice_at(14.6, 5.4))
    | (block(13, 8.9, 9, 7.2, 2.4) - disc(16.8, 12.5, 1.3)),
    "wallet_cards": line("M20 11.6 V10.4 A2.4 0 0 17.6 8 H5.4 A2.4 0 0 3 10.4 V18 A2.4 0 0 5.4 20.4 H17.6 A2.4 0 0 20 18 V17")
    | (block(13, 10.8, 9, 6.8, 2.3) - disc(16.8, 14.2, 1.25)) | line("M6 4.4 H17"),
    # media
    "camera": (line("M8 6.2 L9.2 4.2 A1.6 0 1 10.6 3.4 H13.4 A1.6 0 1 14.8 4.2 L16 6.2 H18.4 A2.6 0 1 21 8.8 V17.4 A2.6 0 1 18.4 20 H5.6 A2.6 0 1 3 17.4 V8.8 A2.6 0 1 5.6 6.2 Z") - slice_at(18.2, 6.2))
    | disc(12, 12.9, 3.5),
    "image": picture,
    "image_off": struck(picture),
    # actions
    "copy": line("M5.4 15.4 H5 A2 0 1 3 13.4 V5 A2 0 1 5 3 H13.4 A2 0 1 15.4 5 V5.4") | block(8, 8, 14, 14, 3),
    "pencil": line("M15 4.4 L19.6 9 L8.8 19.8 H4.2 V15.2 Z") | fill("M12.4 7 L15 4.4 L19.6 9 L17 11.6 Z"),
    "search": (lens - slice_at(15.4, 5.6)),
    "search_off": lens | line("M8.2 8.2 L12.8 12.8 M12.8 8.2 L8.2 12.8"),
    "send": fill("M21.8 2.2 L15 21.6 L11 13.8 L2.4 9.4 Z", 0.4) - line("M11 13 L17 7", 1.7),
    "settings": (disc(12, 12, 8) | gear) - disc(12, 12, 5.8) | disc(12, 12, 2.8),
    "trash": block(3, 4.6, 18, 3.2, 1) | line("M8.8 5 V4 A1.4 0 1 10.2 2.6 H13.8 A1.4 0 1 15.2 4 V5")
    | (line("M5.4 9.6 L6.2 19 A2 0 0 8.2 20.8 H15.8 A2 0 0 17.8 19 L18.6 9.6") | line("M10 11.4 V17 M14 11.4 V17", 1.8)),
}


def to_svg(shape):
    shape = shape.buffer(0).simplify(0.012)
    parts = shape.geoms if isinstance(shape, MultiPolygon) else [shape]
    data = []
    for part in sorted((p for p in parts if p.area > 0.05), key=lambda p: -p.area):
        for loop in [part.exterior, *(hole for hole in part.interiors if Polygon(hole).area > 0.05)]:
            points = " ".join(f"{x:.2f} {y:.2f}" for x, y in list(loop.coords)[:-1])
            data.append(f"M{points}Z")
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none">\n'
        f'  <path d="{" ".join(data)}" fill="currentColor" fill-rule="evenodd"/>\n'
        "</svg>\n"
    )


def main():
    sources = {path.stem: path for path in ICONS_DIR.glob("*/*.svg")}
    for name in sys.argv[1:] or ICONS:
        sources[name].write_text(to_svg(ICONS[name]), encoding="utf-8")
    print(f"Drew {len(sys.argv[1:] or ICONS)} icons in {ICONS_DIR}")


if __name__ == "__main__":
    main()
