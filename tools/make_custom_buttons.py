"""Synthesises matching Christmas Fortune UI buttons from the square button tile
in game_buttons.webp (removing the centre glyph and painting a gold 3D icon)."""

from PIL import Image, ImageDraw, ImageFilter


def blank_tile(info_button):
    """Paints out the 'i' glyph in the middle of the square purple/gold button."""
    tile = info_button.convert("RGBA").copy()
    w, h = tile.size
    pix = tile.load()

    left_x, right_x = int(w * 0.30), int(w * 0.70)
    top_y, bottom_y = int(h * 0.28), int(h * 0.76)
    for y in range(top_y, bottom_y):
        a, b = pix[left_x, y], pix[right_x, y]
        for x in range(left_x + 1, right_x):
            t = (x - left_x) / max(1, right_x - left_x)
            pix[x, y] = tuple(int(a[i] * (1 - t) + b[i] * t) for i in range(3)) + (255,)

    smooth = tile.filter(ImageFilter.GaussianBlur(3))
    mask = Image.new("L", tile.size, 0)
    ImageDraw.Draw(mask).rectangle([left_x - 2, top_y - 2, right_x + 2, bottom_y + 2], fill=255)
    tile.paste(smooth, (0, 0), mask.filter(ImageFilter.GaussianBlur(2)))
    return tile


def stamp_glyph(base_tile, draw_fn):
    tile = base_tile.copy()
    w, h = tile.size
    s = 4
    canvas = Image.new("RGBA", (w * s, h * s), (0, 0, 0, 0))
    shadow = Image.new("RGBA", (w * s, h * s), (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(shadow), w * s, h * s, s, shadow=True)
    shadow = shadow.filter(ImageFilter.GaussianBlur(2 * s))
    draw_fn(ImageDraw.Draw(canvas), w * s, h * s, s, shadow=False)
    combined = Image.alpha_composite(shadow, canvas).resize(tile.size, Image.LANCZOS)
    return Image.alpha_composite(tile, combined)


GOLD_FILL = (255, 212, 78, 255)
GOLD_OUTLINE = (128, 58, 0, 255)
SHADOW_FILL = (28, 2, 36, 180)


def make_turbo(info_button):
    base = blank_tile(info_button)

    def glyph(draw, W, H, s, shadow=False):
        dx, dy = (2 * s, 4 * s) if shadow else (0, 0)
        bolt = [
            (0.56, 0.26),
            (0.32, 0.55),
            (0.48, 0.55),
            (0.41, 0.78),
            (0.70, 0.46),
            (0.53, 0.46),
            (0.62, 0.26),
        ]
        pts = [(x * W + dx, y * H + dy) for x, y in bolt]
        if shadow:
            draw.polygon(pts, fill=SHADOW_FILL)
        else:
            draw.polygon(pts, fill=GOLD_FILL, outline=GOLD_OUTLINE, width=3 * s)

    return stamp_glyph(base, glyph)


def make_home(info_button):
    base = blank_tile(info_button)

    def glyph(draw, W, H, s, shadow=False):
        dx, dy = (2 * s, 4 * s) if shadow else (0, 0)
        fill = SHADOW_FILL if shadow else GOLD_FILL
        outline = None if shadow else GOLD_OUTLINE
        roof = [(0.50 * W + dx, 0.27 * H + dy), (0.26 * W + dx, 0.50 * H + dy), (0.74 * W + dx, 0.50 * H + dy)]
        body = [
            (0.34 * W + dx, 0.48 * H + dy),
            (0.66 * W + dx, 0.48 * H + dy),
            (0.66 * W + dx, 0.74 * H + dy),
            (0.34 * W + dx, 0.74 * H + dy),
        ]
        draw.polygon(body, fill=fill, outline=outline, width=2 * s if outline else 0)
        draw.polygon(roof, fill=fill, outline=outline, width=2 * s if outline else 0)
        if not shadow:
            door = [
                (0.45 * W, 0.58 * H),
                (0.55 * W, 0.58 * H),
                (0.55 * W, 0.74 * H),
                (0.45 * W, 0.74 * H),
            ]
            draw.polygon(door, fill=GOLD_OUTLINE)

    return stamp_glyph(base, glyph)


def make_sound(info_button, muted=False):
    base = blank_tile(info_button)

    def glyph(draw, W, H, s, shadow=False):
        dx, dy = (2 * s, 4 * s) if shadow else (0, 0)
        fill = SHADOW_FILL if shadow else GOLD_FILL
        outline = None if shadow else GOLD_OUTLINE
        cone = [
            (0.30 * W + dx, 0.45 * H + dy),
            (0.41 * W + dx, 0.45 * H + dy),
            (0.54 * W + dx, 0.33 * H + dy),
            (0.54 * W + dx, 0.71 * H + dy),
            (0.41 * W + dx, 0.59 * H + dy),
            (0.30 * W + dx, 0.59 * H + dy),
        ]
        draw.polygon(cone, fill=fill, outline=outline, width=2 * s if outline else 0)
        if muted:
            p1 = (0.60 * W + dx, 0.42 * H + dy)
            p2 = (0.74 * W + dx, 0.62 * H + dy)
            p3 = (0.74 * W + dx, 0.42 * H + dy)
            p4 = (0.60 * W + dx, 0.62 * H + dy)
            col = SHADOW_FILL if shadow else (255, 95, 95, 255)
            draw.line([p1, p2], fill=col, width=4 * s)
            draw.line([p3, p4], fill=col, width=4 * s)
        else:
            box1 = [0.48 * W + dx, 0.40 * H + dy, 0.66 * W + dx, 0.64 * H + dy]
            box2 = [0.42 * W + dx, 0.33 * H + dy, 0.74 * W + dx, 0.71 * H + dy]
            draw.arc(box1, start=-45, end=45, fill=fill, width=3 * s)
            draw.arc(box2, start=-45, end=45, fill=fill, width=3 * s)

    return stamp_glyph(base, glyph)


def make_auto(info_button):
    base = blank_tile(info_button)

    def glyph(draw, W, H, s, shadow=False):
        dx, dy = (2 * s, 4 * s) if shadow else (0, 0)
        fill = SHADOW_FILL if shadow else GOLD_FILL
        box = [0.28 * W + dx, 0.30 * H + dy, 0.72 * W + dx, 0.74 * H + dy]
        draw.arc(box, start=20, end=160, fill=fill, width=4 * s)
        draw.arc(box, start=200, end=340, fill=fill, width=4 * s)
        # Arrowheads
        a1 = [(0.72 * W + dx, 0.46 * H + dy), (0.64 * W + dx, 0.38 * H + dy), (0.76 * W + dx, 0.36 * H + dy)]
        a2 = [(0.28 * W + dx, 0.58 * H + dy), (0.36 * W + dx, 0.66 * H + dy), (0.24 * W + dx, 0.68 * H + dy)]
        draw.polygon(a1, fill=fill)
        draw.polygon(a2, fill=fill)
        # Central 'A'
        top = (0.50 * W + dx, 0.41 * H + dy)
        bl = (0.42 * W + dx, 0.62 * H + dy)
        br = (0.58 * W + dx, 0.62 * H + dy)
        draw.line([top, bl], fill=fill, width=3 * s)
        draw.line([top, br], fill=fill, width=3 * s)
        draw.line([(0.44 * W + dx, 0.56 * H + dy), (0.56 * W + dx, 0.56 * H + dy)], fill=fill, width=3 * s)

    return stamp_glyph(base, glyph)
