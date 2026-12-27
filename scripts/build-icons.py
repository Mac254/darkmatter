#!/usr/bin/env python3
import json
import math
import sys
from pathlib import Path

import pathops
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen

ROOT = Path(__file__).resolve().parent.parent
FAMILY = "Darkmatter Icons"
FIRST = 0x100000
ADVANCE = 600
KAPPA = 0.5523


def polygon(*points):
    path = pathops.Path()
    pen = path.getPen()
    pen.moveTo(points[0])
    for point in points[1:]:
        pen.lineTo(point)
    pen.closePath()
    return path


def box(left, bottom, right, top, radius=0):
    if not radius:
        return polygon((left, bottom), (left, top), (right, top), (right, bottom))
    path = pathops.Path()
    pen = path.getPen()
    k = radius * (1 - KAPPA)
    pen.moveTo((left + radius, bottom))
    pen.curveTo((left + k, bottom), (left, bottom + k), (left, bottom + radius))
    pen.lineTo((left, top - radius))
    pen.curveTo((left, top - k), (left + k, top), (left + radius, top))
    pen.lineTo((right - radius, top))
    pen.curveTo((right - k, top), (right, top - k), (right, top - radius))
    pen.lineTo((right, bottom + radius))
    pen.curveTo((right, bottom + k), (right - k, bottom), (right - radius, bottom))
    pen.closePath()
    return path


def ellipse(x, y, across, up=None):
    up = up or across
    path = pathops.Path()
    pen = path.getPen()
    pen.moveTo((x - across, y))
    pen.curveTo((x - across, y + up * KAPPA), (x - across * KAPPA, y + up), (x, y + up))
    pen.curveTo((x + across * KAPPA, y + up), (x + across, y + up * KAPPA), (x + across, y))
    pen.curveTo((x + across, y - up * KAPPA), (x + across * KAPPA, y - up), (x, y - up))
    pen.curveTo((x - across * KAPPA, y - up), (x - across, y - up * KAPPA), (x - across, y))
    pen.closePath()
    return path


def line(*points, width=34):
    path = pathops.Path()
    pen = path.getPen()
    pen.moveTo(points[0])
    for point in points[1:]:
        pen.lineTo(point)
    pen.endPath()
    path.stroke(width, pathops.LineCap.ROUND_CAP, pathops.LineJoin.ROUND_JOIN, 4)
    path.convertConicsToQuads()
    return path


def join(*paths):
    result = paths[0]
    for path in paths[1:]:
        result = pathops.op(result, path, pathops.PathOp.UNION)
    return result


def cut(path, *holes):
    return pathops.op(path, join(*holes), pathops.PathOp.DIFFERENCE)


def keep(path, area):
    return pathops.op(path, area, pathops.PathOp.INTERSECTION)


def moved(path, scale, x, y):
    result = pathops.Path()
    path.draw(TransformPen(result.getPen(), (scale, 0, 0, scale, x, y)))
    return result


def gear():
    teeth = []
    for index in range(8):
        angle = index * math.pi / 4
        teeth.append(line((0, 0), (78 * math.cos(angle), 78 * math.sin(angle)), width=36))
    return cut(join(ellipse(0, 0, 68), *teeth), ellipse(0, 0, 30))


def hexagon(radius):
    return polygon(
        *[(radius * math.sin(i * math.pi / 3), radius * math.cos(i * math.pi / 3)) for i in range(6)]
    )


def star():
    points = []
    for index in range(10):
        radius = 100 if index % 2 == 0 else 44
        angle = index * math.pi / 5
        points.append((radius * math.sin(angle), radius * math.cos(angle) - 6))
    return polygon(*points)


def database():
    body = join(box(-72, -66, 72, 66), ellipse(0, -66, 72, 28), ellipse(0, 66, 72, 28))
    ring = cut(ellipse(0, 40, 90, 40), box(-100, 40, 100, 100), ellipse(0, 62, 90, 40))
    return cut(body, ring, moved(ring, 1, 0, -58))


def heart():
    path = pathops.Path()
    pen = path.getPen()
    pen.moveTo((0, -88))
    pen.curveTo((-130, 10), (-100, 88), (-50, 88))
    pen.curveTo((-22, 88), (-6, 70), (0, 52))
    pen.curveTo((6, 70), (22, 88), (50, 88))
    pen.curveTo((100, 88), (130, 10), (0, -88))
    pen.closePath()
    return path


def drop():
    path = pathops.Path()
    pen = path.getPen()
    pen.moveTo((0, 100))
    pen.curveTo((20, 50), (72, 14), (72, -30))
    pen.curveTo((72, -70), (40, -96), (0, -96))
    pen.curveTo((-40, -96), (-72, -70), (-72, -30))
    pen.curveTo((-72, 14), (-20, 50), (0, 100))
    pen.closePath()
    return path


def symbols():
    return {
        "code": join(line((-48, 62), (-104, 0), (-48, -62)), line((48, 62), (104, 0), (48, -62))),
        "components": join(
            box(-88, 12, -12, 88, 10), box(12, 12, 88, 88, 10), box(-88, -88, -12, -12, 10), box(12, -88, 88, -12, 10)
        ),
        "apps": join(*[ellipse(x, y, 21) for x in (-68, 0, 68) for y in (-68, 0, 68)]),
        "packages": cut(join(box(-92, 30, 92, 84, 8), box(-78, -88, 78, 6, 8)), box(-28, -32, 28, -8)),
        "tests": line((-80, -4), (-24, -62), (84, 62), width=46),
        "docs": join(box(-88, 48, 88, 82, 14), box(-88, -17, 88, 17, 14), box(-88, -82, 24, -48, 14)),
        "images": join(polygon((-112, -80), (-34, 44), (8, -20), (36, 20), (112, -80)), ellipse(60, 62, 28)),
        "styles": drop(),
        "server": cut(
            join(box(-96, 12, 96, 84, 14), box(-96, -84, 96, -12, 14)), ellipse(-58, 48, 17), ellipse(-58, -48, 17)
        ),
        "api": join(
            line((-90, 40), (84, 40), (44, 78), width=30), line((90, -40), (-84, -40), (-44, -78), width=30)
        ),
        "config": gear(),
        "scripts": join(line((-86, 62), (-24, 4), (-86, -54)), line((14, -62), (88, -62))),
        "pages": cut(box(-100, -84, 100, 84, 16), box(-72, -58, 72, 26)),
        "public": cut(
            ellipse(0, 0, 94),
            cut(ellipse(0, 0, 50, 100), ellipse(0, 0, 26, 76)),
            box(-100, -11, 100, 11),
        ),
        "security": cut(
            join(box(-78, -90, 78, 20, 14), cut(ellipse(0, 26, 58, 72), ellipse(0, 26, 30, 44), box(-60, -60, 60, 10))),
            ellipse(0, -34, 20),
        ),
        "users": join(ellipse(0, 46, 44), keep(ellipse(0, -92, 92, 82), box(-100, -92, 100, 0))),
        "finance": cut(box(-104, -74, 104, 74, 16), box(-104, 12, 104, 42), box(-76, -48, -20, -22)),
        "database": database(),
        "git": join(
            line((-52, 60), (-52, -60), width=24),
            line((56, 40), (56, 14), (-48, -26), width=24),
            ellipse(-52, 66, 29),
            ellipse(-52, -66, 29),
            ellipse(56, 58, 29),
        ),
        "modules": cut(hexagon(100), hexagon(46)),
        "build": join(
            line((0, 82), (0, -16)), line((-48, 28), (0, -20), (48, 28)), line((-86, -46), (-86, -80), (86, -80), (86, -46), width=30)
        ),
        "hooks": polygon((26, 104), (-74, -16), (-8, -16), (-26, -104), (74, 18), (8, 18)),
        "tools": join(
            line((-70, -70), (28, 28), width=46),
            cut(ellipse(44, 44, 56), polygon((44, 44), (74, 124), (124, 74))),
        ),
        "types": join(box(-82, 48, 82, 86), box(-20, -88, 20, 60)),
        "languages": join(line((-72, -80), (0, 82), (72, -80)), line((-44, -26), (44, -26), width=28)),
        "state": join(
            polygon((0, 98), (108, 42), (0, -14), (-108, 42)),
            line((-94, -14), (0, -62), (94, -14), width=22),
            line((-94, -56), (0, -104), (94, -56), width=22),
        ),
        "ai": polygon((0, 108), (26, 26), (108, 0), (26, -26), (0, -108), (-26, -26), (-108, 0), (-26, 26)),
        "charts": join(box(-90, -84, -44, 0, 8), box(-23, -84, 23, 84, 8), box(44, -84, 90, 44, 8)),
        "messages": cut(
            join(box(-100, -44, 100, 84, 26), polygon((-58, -30), (-58, -96), (12, -36))),
            ellipse(-48, 20, 15),
            ellipse(0, 20, 15),
            ellipse(48, 20, 15),
        ),
        "layouts": join(box(-100, -84, -32, 84, 10), box(-6, 10, 100, 84, 10), box(-6, -84, 100, -14, 10)),
        "routes": join(line((-88, 0), (80, 0), width=38), line((24, 58), (84, 0), (24, -58), width=38)),
        "shared": join(
            line((-60, 0), (58, 60), width=22),
            line((-60, 0), (58, -60), width=22),
            ellipse(-62, 0, 34),
            ellipse(62, 62, 34),
            ellipse(62, -62, 34),
        ),
        "home": cut(join(polygon((0, 100), (-110, 0), (110, 0)), box(-74, -88, 74, 10)), box(-22, -90, 22, -20)),
        "star": star(),
        "heart": heart(),
        "flag": join(line((-66, 86), (-66, -90), width=28), polygon((-66, 92), (92, 92), (48, 44), (92, -4), (-66, -4))),
        "bell": join(
            keep(ellipse(0, 20, 66, 80), box(-80, 0, 80, 110)), box(-66, -50, 66, 10), box(-96, -62, 96, -34, 12), ellipse(0, -78, 24)
        ),
    }


def folder():
    tab = join(box(20, 420, 520, 850, 70), polygon((440, 700), (440, 850), (490, 850), (620, 700)))
    return join(tab, box(20, -120, 1160, 735, 80))


def back():
    return join(box(20, 420, 500, 850, 70), box(20, -120, 1040, 735, 70))


def flap():
    path = polygon((225, 535), (1190, 535), (1040, -120), (75, -120))
    edge = pathops.Path()
    path.draw(edge.getPen())
    edge.stroke(60, pathops.LineCap.ROUND_CAP, pathops.LineJoin.ROUND_JOIN, 4)
    edge.convertConicsToQuads()
    return keep(join(path, edge), box(0, -120, 1200, 565))


def grown(path, amount):
    edge = pathops.Path()
    path.draw(edge.getPen())
    edge.stroke(amount * 2, pathops.LineCap.ROUND_CAP, pathops.LineJoin.ROUND_JOIN, 4)
    edge.convertConicsToQuads()
    return join(path, edge)


def glyphs():
    closed = folder()
    open_folder = join(cut(back(), grown(flap(), 55)), flap())
    inside = join(box(110, -30, 1070, 560, 20))
    result = {"plain": closed, "plain_open": open_folder, "empty": cut(closed, inside)}
    result["empty_open"] = result["empty"]
    for name, symbol in symbols().items():
        result[name] = cut(closed, moved(symbol, 3.15, 590, 300))
        result[name + "_open"] = cut(open_folder, moved(symbol, 2.55, 632, 215))
    return result


def main():
    order = [".notdef", "space"]
    drawn = {".notdef": TTGlyphPen(None).glyph(), "space": TTGlyphPen(None).glyph()}
    characters = {32: "space"}
    codes = {}
    for index, (name, path) in enumerate(glyphs().items()):
        path.simplify(fix_winding=True, keep_starting_points=False)
        pen = TTGlyphPen(None)
        path.draw(Cu2QuPen(pen, 1.0, reverse_direction=False))
        order.append(name)
        drawn[name] = pen.glyph()
        characters[FIRST + index] = name
        codes[name] = FIRST + index
    builder = FontBuilder(1000, isTTF=True)
    builder.setupGlyphOrder(order)
    builder.setupCharacterMap(characters)
    builder.setupGlyf(drawn)
    table = builder.font["glyf"]
    builder.setupHorizontalMetrics({name: (ADVANCE, getattr(table[name], "xMin", 0)) for name in order})
    builder.setupHorizontalHeader(ascent=1020, descent=-300)
    builder.setupNameTable({"familyName": FAMILY, "styleName": "Regular", "version": "Version 1.0"})
    builder.setupOS2(sTypoAscender=1020, sTypoDescender=-300, usWinAscent=1020, usWinDescent=300)
    builder.setupPost(isFixedPitch=1)
    builder.updateHead(created=0, modified=0)
    builder.font.recalcTimestamp = False
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "assets" / "icons"
    target.mkdir(parents=True, exist_ok=True)
    builder.save(target / "DarkmatterIcons.ttf")
    (target / "icons.json").write_text(json.dumps(codes, indent=2) + "\n")


main()
