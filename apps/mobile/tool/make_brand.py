"""Draws Daftar's brand mark and writes every image the app icon and splash need (D-048).

The mark: a white ledger page ("daftar" means notebook) with two lines of writing and a gold
check badge, on the app's navy. One geometry, in a 108-unit box (Android's adaptive-icon grid),
is drawn both as SVG (used inside the app) and as PNG (icons, splash).

    python tool/make_brand.py        # needs Pillow (e.g. the API's .venv)

It writes assets/brand/ and installs the app icon and launch screen for Android, iOS and web.
(flutter_launcher_icons / flutter_native_splash do the same, but their compile step runs out
of memory on the dev PC, so this script writes the files itself.)
"""

from __future__ import annotations

import json
from pathlib import Path

from PIL import Image, ImageDraw

NAVY = "#14284B"
PAGE = "#FFFFFF"
LINE = "#C9D2E3"
GOLD = "#F2B544"

APP = Path(__file__).resolve().parent.parent
OUT = APP / "assets" / "brand"
RES = APP / "android" / "app" / "src" / "main" / "res"
DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}

# (x0, y0, x1, y1, radius) in 108 units; the mark sits inside Android's 66-unit safe zone.
PAGE_BOX = (30, 26, 64, 72, 5)
LINES = [(36, 35, 58, 38.5), (36, 43, 54, 46.5), (36, 51, 49, 54.5)]
BADGE = (62, 68, 12.5)  # cx, cy, r; the page + badge group is centred on 54,54
BADGE_RING = 3  # navy gap between page and badge
CHECK = [(56.2, 68.2), (60.4, 72.2), (67.6, 64.4)]
CHECK_WIDTH = 3.4


def svg(tile: bool) -> str:
    x0, y0, x1, y1, r = PAGE_BOX
    cx, cy, br = BADGE
    parts = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108">']
    if tile:
        parts.append(f'<rect width="108" height="108" rx="24" fill="{NAVY}"/>')
    parts.append(f'<rect x="{x0}" y="{y0}" width="{x1 - x0}" height="{y1 - y0}" rx="{r}" fill="{PAGE}"/>')
    for lx0, ly0, lx1, ly1 in LINES:
        h = ly1 - ly0
        parts.append(
            f'<rect x="{lx0}" y="{ly0}" width="{lx1 - lx0}" height="{h}" rx="{h / 2}" fill="{LINE}"/>'
        )
    parts.append(f'<circle cx="{cx}" cy="{cy}" r="{br + BADGE_RING}" fill="{NAVY}"/>')
    parts.append(f'<circle cx="{cx}" cy="{cy}" r="{br}" fill="{GOLD}"/>')
    pts = " ".join(f"{x},{y}" for x, y in CHECK)
    parts.append(
        f'<polyline points="{pts}" fill="none" stroke="{NAVY}" stroke-width="{CHECK_WIDTH}" '
        'stroke-linecap="round" stroke-linejoin="round"/>'
    )
    parts.append("</svg>")
    return "\n".join(parts) + "\n"


def png(size: int, *, background: str | None, scale: float = 1.0, ring_color: str = NAVY) -> Image.Image:
    """`scale` shrinks or grows the mark around the centre (1.0 = the adaptive-icon layout)."""
    ss = 4  # supersample, then downscale for smooth edges
    big = size * ss
    u = big / 108

    def p(x: float, y: float) -> tuple[float, float]:
        return ((54 + (x - 54) * scale) * u, (54 + (y - 54) * scale) * u)

    def d(v: float) -> float:
        return v * scale * u

    img = Image.new("RGBA", (big, big), background or (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    x0, y0, x1, y1, r = PAGE_BOX
    draw.rounded_rectangle([*p(x0, y0), *p(x1, y1)], radius=d(r), fill=PAGE)
    for lx0, ly0, lx1, ly1 in LINES:
        draw.rounded_rectangle([*p(lx0, ly0), *p(lx1, ly1)], radius=d((ly1 - ly0) / 2), fill=LINE)
    cx, cy, br = BADGE
    ccx, ccy = p(cx, cy)
    rr = d(br + BADGE_RING)
    draw.ellipse([ccx - rr, ccy - rr, ccx + rr, ccy + rr], fill=ring_color)
    rr = d(br)
    draw.ellipse([ccx - rr, ccy - rr, ccx + rr, ccy + rr], fill=GOLD)
    pts = [p(x, y) for x, y in CHECK]
    w = round(d(CHECK_WIDTH))
    draw.line(pts, fill=NAVY, width=w, joint="curve")
    for x, y in (pts[0], pts[-1]):  # round caps
        draw.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=NAVY)
    return img.resize((size, size), Image.LANCZOS)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "mark.svg").write_text(svg(tile=True), encoding="utf-8")
    # Full square icon (iOS, web, legacy Android): navy to the edges, mark a little larger.
    png(1024, background=NAVY, scale=1.35).convert("RGB").save(OUT / "icon.png")
    # Adaptive-icon foreground: transparent, mark inside the safe zone; background is NAVY.
    png(1024, background=None).save(OUT / "icon_foreground.png")
    # Monochrome layer for Android 13 themed icons: the same shapes, one colour.
    # Navy parts (the check) become holes so the check still shows.
    mono = png(1024, background=None, ring_color=(0, 0, 0, 0))
    px = mono.load()
    for y in range(mono.height):
        for x in range(mono.width):
            r, g, b, a = px[x, y]
            light = min(1.0, (r + g + b) / (3 * 200))  # navy -> ~0, white/gold -> 1
            px[x, y] = (255, 255, 255, round(a * light))
    mono.save(OUT / "icon_monochrome.png")
    # Splash: mark on transparent, shown centred on NAVY. Android 12 wants 1152 px with the
    # content inside the middle 768 px circle.
    png(1152, background=None, scale=1.05).save(OUT / "splash.png")
    install()
    print(f"wrote {OUT} and installed icons and launch screens")


def _save(img: Image.Image, path: Path, size: int | None = None) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    if size:
        img = img.resize((size, size), Image.LANCZOS)
    img.save(path)


def _write(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8", newline="\n")


def install() -> None:
    icon = Image.open(OUT / "icon.png")
    fg = Image.open(OUT / "icon_foreground.png")
    mono = Image.open(OUT / "icon_monochrome.png")
    splash = Image.open(OUT / "splash.png")

    # --- Android -----------------------------------------------------------------------------
    for name, k in DENSITIES.items():
        _save(icon, RES / f"mipmap-{name}" / "ic_launcher.png", round(48 * k))
        _save(fg, RES / f"mipmap-{name}" / "ic_launcher_foreground.png", round(108 * k))
        _save(mono, RES / f"mipmap-{name}" / "ic_launcher_monochrome.png", round(108 * k))
        # 288 dp, content in the middle 192 dp: Android 12's splash icon size.
        _save(splash, RES / f"drawable-{name}" / "splash.png", round(288 * k))
    _write(
        RES / "mipmap-anydpi-v26" / "ic_launcher.xml",
        """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/daftar_primary"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>
</adaptive-icon>
""",
    )
    _write(
        RES / "values" / "colors.xml",
        f"""<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="daftar_primary">{NAVY}</color>
</resources>
""",
    )
    launch = """<?xml version="1.0" encoding="utf-8"?>
<!-- Launch screen (written by tool/make_brand.py): navy with the Daftar mark. -->
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:drawable="@color/daftar_primary" />
    <item>
        <bitmap android:gravity="center" android:src="@drawable/splash" />
    </item>
</layer-list>
"""
    _write(RES / "drawable" / "launch_background.xml", launch)
    _write(RES / "drawable-v21" / "launch_background.xml", launch)
    # Android 12+ draws its own splash from these.
    for folder, parent in (("values-v31", "Theme.Light"), ("values-night-v31", "Theme.Black")):
        _write(
            RES / folder / "styles.xml",
            f"""<?xml version="1.0" encoding="utf-8"?>
<!-- Android 12+ launch screen (written by tool/make_brand.py). -->
<resources>
    <style name="LaunchTheme" parent="@android:style/{parent}.NoTitleBar">
        <item name="android:windowSplashScreenBackground">@color/daftar_primary</item>
        <item name="android:windowSplashScreenAnimatedIcon">@drawable/splash</item>
        <item name="android:windowBackground">@drawable/launch_background</item>
    </style>
    <style name="NormalTheme" parent="@android:style/{parent}.NoTitleBar">
        <item name="android:windowBackground">?android:colorBackground</item>
    </style>
</resources>
""",
        )

    # --- iOS ---------------------------------------------------------------------------------
    ios = APP / "ios" / "Runner" / "Assets.xcassets"
    rgb = icon.convert("RGB")  # the App Store refuses icons with transparency
    contents = json.loads((ios / "AppIcon.appiconset" / "Contents.json").read_text("utf-8"))
    for item in contents["images"]:
        pts = float(item["size"].split("x")[0])
        _save(rgb, ios / "AppIcon.appiconset" / item["filename"], round(pts * int(item["scale"][0])))
    for suffix, k in (("", 1), ("@2x", 2), ("@3x", 3)):
        _save(splash, ios / "LaunchImage.imageset" / f"LaunchImage{suffix}.png", 192 * k)
    board = APP / "ios" / "Runner" / "Base.lproj" / "LaunchScreen.storyboard"
    text = board.read_text("utf-8")
    text = text.replace(
        '<color key="backgroundColor" red="1" green="1" blue="1" alpha="1"',
        '<color key="backgroundColor" red="0.043" green="0.380" blue="0.341" alpha="1"',
    ).replace('<image name="LaunchImage" width="168" height="185"/>', '<image name="LaunchImage" width="192" height="192"/>')
    board.write_text(text, encoding="utf-8", newline="")

    # --- Web ---------------------------------------------------------------------------------
    web = APP / "web"
    _save(icon, web / "favicon.png", 32)
    for size in (192, 512):
        _save(icon, web / "icons" / f"Icon-{size}.png", size)
        _save(png(size, background=NAVY), web / "icons" / f"Icon-maskable-{size}.png")


if __name__ == "__main__":
    main()
