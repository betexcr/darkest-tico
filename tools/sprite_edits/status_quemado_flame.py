# Hand-painted status icon (P6-13a): one flame on black for Quemado, drawn like the Sangrado drop.
# usage: python tools/sprite_edits/status_quemado_flame.py  -> assets/status/quemado.png (+ metadata)
import json, math
from datetime import datetime, timezone
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
K, N = 8, 64                      # draw at 8x, output 64 px
S = N * K


def flame(scale: float, lean: float) -> Image.Image:
    """Mask of a flame: a round base that narrows to a curling tip."""
    m = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(m)
    cx, base_y = S * 0.5, S * 0.9
    h, w = S * 0.82 * scale, S * 0.34 * scale
    pts = []
    for i in range(0, 181):
        t = i / 180.0                      # 0 = bottom, 1 = tip
        y = base_y - h * t
        width = w * math.sin(math.pi * (0.15 + 0.85 * t)) * (1.0 - t) ** 0.55
        x = cx + lean * S * 0.12 * t * t + S * 0.03 * math.sin(t * 7.0) * t
        pts.append((x - width, y))
    for i in range(180, -1, -1):
        t = i / 180.0
        y = base_y - h * t
        width = w * math.sin(math.pi * (0.15 + 0.85 * t)) * (1.0 - t) ** 0.55
        x = cx + lean * S * 0.12 * t * t + S * 0.03 * math.sin(t * 7.0) * t
        pts.append((x + width, y))
    d.polygon(pts, fill=255)
    return m.filter(ImageFilter.GaussianBlur(K * 0.6))


outer = flame(1.0, 0.6)
mid = flame(0.72, 0.3)
core = flame(0.45, 0.0)
img = Image.new("RGBA", (S, S), (8, 6, 6, 255))
glow = outer.filter(ImageFilter.GaussianBlur(K * 4)).point(lambda v: int(v * 0.45))
img.paste(Image.new("RGBA", (S, S), (110, 30, 0, 255)), (0, 0), glow)
for mask, col in [(outer, (190, 40, 10, 255)), (mid, (240, 120, 20, 255)), (core, (255, 225, 120, 255))]:
    img.paste(Image.new("RGBA", (S, S), col), (0, 0), mask)
out = img.resize((N, N), Image.LANCZOS)
p = ROOT / "assets/status/quemado.png"
out.save(p)
p.with_suffix(".metadata.json").write_text(json.dumps({
    "id": "status_quemado", "generator": "tools/sprite_edits/status_quemado_flame.py (hand-painted with PIL, no model)",
    "note": "P6-13a: a flame for the Quemado (burn) status, drawn like the Sangrado drop.",
    "resolution": f"{S}x{S} drawn, downsampled to {N}x{N}",
    "timestamp": datetime.now(timezone.utc).isoformat(timespec="seconds"),
}, indent=2) + "\n", encoding="utf-8")
print(p)
