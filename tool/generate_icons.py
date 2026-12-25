#!/usr/bin/env python3
"""Generate Nightingale Infinite Mail's cross-platform app icons.

Reads the master minimalist line-art icon from `assets/icon/app_icon.png` and
produces all required Android (legacy + adaptive foreground), iOS, macOS,
Windows (.ico), and docs icons.

Usage:  python3 tool/generate_icons.py
Requires Pillow:  pip install Pillow
"""
import pathlib
import sys

try:
    from PIL import Image, ImageDraw
except ImportError:
    print("Pillow is required:  pip install Pillow", file=sys.stderr)
    raise SystemExit(1)

ROOT = pathlib.Path(__file__).resolve().parent.parent
MASTER = ROOT / "assets" / "icon" / "app_icon.png"
ANDROID_RES = ROOT / "android" / "app" / "src" / "main" / "res"
IOS_APPICON = (
    ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
)
MACOS_APPICON = (
    ROOT / "macos" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
)
WINDOWS_ICO = ROOT / "windows" / "runner" / "resources" / "app_icon.ico"
DOCS = ROOT / "docs"

# Matching deep indigo-blue backdrop for Android adaptive icon background layer.
BACKGROUND_HEX = "#2B56C6"


def load_master() -> Image.Image:
    if not MASTER.exists():
        print(f"Master icon not found: {MASTER}", file=sys.stderr)
        raise SystemExit(1)
    return Image.open(MASTER).convert("RGBA")


def rounded_square(src: Image.Image, size: int, radius_ratio: float = 0.22) -> Image.Image:
    resized = src.resize((size, size), Image.LANCZOS)
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, size - 1, size - 1],
        radius=round(size * radius_ratio),
        fill=255,
    )
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(resized, (0, 0), mask)
    return out


def extract_white_line_foreground(src: Image.Image, size: int) -> Image.Image:
    """Extract the crisp white monoline artwork onto a transparent adaptive canvas."""
    # Shrink artwork inside the 66/108 Android adaptive safe zone (~68% of canvas).
    inner = round(size * 0.72)
    resized = src.resize((inner, inner), Image.LANCZOS)
    px = resized.load()
    fg_inner = Image.new("RGBA", (inner, inner), (255, 255, 255, 0))
    out_px = fg_inner.load()

    for y in range(inner):
        for x in range(inner):
            r, g, b, _ = px[x, y]
            # The background is saturated blue (b >> r, g); the line art is white
            # (high r, g, b and low saturation). Map whiteness to smooth alpha.
            whiteness = min(r, g)
            if whiteness <= 115:
                alpha = 0
            elif whiteness >= 215:
                alpha = 255
            else:
                alpha = round((whiteness - 115) * 255 / 100)
            if alpha > 0:
                out_px[x, y] = (255, 255, 255, alpha)

    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    offset = (size - inner) // 2
    canvas.paste(fg_inner, (offset, offset), fg_inner)
    return canvas


def generate_android(src: Image.Image) -> None:
    densities = {
        "mdpi": 48,
        "hdpi": 72,
        "xhdpi": 96,
        "xxhdpi": 144,
        "xxxhdpi": 192,
    }
    for bucket, size in densities.items():
        directory = ANDROID_RES / f"mipmap-{bucket}"
        directory.mkdir(parents=True, exist_ok=True)
        rounded_square(src, size).save(directory / "ic_launcher.png")
        fg_size = round(size * 108 / 48)
        extract_white_line_foreground(src, fg_size).save(
            directory / "ic_launcher_foreground.png"
        )
        print(f"  android mipmap-{bucket}: {size}px / fg {fg_size}px")

    anydpi = ANDROID_RES / "mipmap-anydpi-v26"
    anydpi.mkdir(parents=True, exist_ok=True)
    (anydpi / "ic_launcher.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background" />\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
        '    <monochrome android:drawable="@mipmap/ic_launcher_foreground" />\n'
        "</adaptive-icon>\n",
        encoding="utf-8",
        newline="\n",
    )
    values = ANDROID_RES / "values"
    values.mkdir(parents=True, exist_ok=True)
    (values / "ic_launcher_background.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<resources>\n"
        f'    <color name="ic_launcher_background">{BACKGROUND_HEX}</color>\n'
        "</resources>\n",
        encoding="utf-8",
        newline="\n",
    )


def generate_ios(src: Image.Image) -> None:
    if not IOS_APPICON.exists():
        return
    # iOS icons must be opaque RGB (no alpha channel).
    rgb = src.convert("RGB")
    ios_files = {
        "Icon-App-20x20@1x.png": 20,
        "Icon-App-20x20@2x.png": 40,
        "Icon-App-20x20@3x.png": 60,
        "Icon-App-29x29@1x.png": 29,
        "Icon-App-29x29@2x.png": 58,
        "Icon-App-29x29@3x.png": 87,
        "Icon-App-40x40@1x.png": 40,
        "Icon-App-40x40@2x.png": 80,
        "Icon-App-40x40@3x.png": 120,
        "Icon-App-60x60@2x.png": 120,
        "Icon-App-60x60@3x.png": 180,
        "Icon-App-76x76@1x.png": 76,
        "Icon-App-76x76@2x.png": 152,
        "Icon-App-83.5x83.5@2x.png": 167,
        "Icon-App-1024x1024@1x.png": 1024,
    }
    for name, size in ios_files.items():
        rgb.resize((size, size), Image.LANCZOS).save(IOS_APPICON / name)
    print(f"  ios AppIcon: {len(ios_files)} files updated")


def generate_macos(src: Image.Image) -> None:
    if not MACOS_APPICON.exists():
        return
    for size in (16, 32, 64, 128, 256, 512, 1024):
        rounded_square(src, size, radius_ratio=0.22).save(
            MACOS_APPICON / f"app_icon_{size}.png"
        )
    print("  macos AppIcon: 7 files updated")


def generate_windows(src: Image.Image) -> None:
    if not WINDOWS_ICO.parent.exists():
        return
    icon_img = rounded_square(src, 256, radius_ratio=0.20)
    icon_img.save(
        WINDOWS_ICO,
        format="ICO",
        sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    )
    print("  windows app_icon.ico updated")


def generate_docs(src: Image.Image) -> None:
    DOCS.mkdir(parents=True, exist_ok=True)
    rounded_square(src, 160, radius_ratio=0.22).save(DOCS / "icon-160.png")
    rounded_square(src, 512, radius_ratio=0.22).save(DOCS / "icon-512.png")
    print("  docs icon-160.png & icon-512.png updated")


def main() -> int:
    src = load_master()
    generate_android(src)
    generate_ios(src)
    generate_macos(src)
    generate_windows(src)
    generate_docs(src)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
