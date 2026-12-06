"""Pack sixty 300×352 Blender frames into six atlases and one static cover."""
import argparse
from pathlib import Path
from PIL import Image

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("frames", type=Path)
parser.add_argument("output", type=Path)
args = parser.parse_args()
args.output.mkdir(parents=True, exist_ok=True)
for page in range(6):
    atlas = Image.new("RGBA", (1500, 704))
    for slot in range(10):
        frame = page * 10 + slot
        with Image.open(args.frames / f"watch-{frame:02}.png") as source:
            atlas.paste(source, (slot % 5 * 300, slot // 5 * 352))
            if frame == 4:
                source.save(args.output / "cover.webp", quality=94, method=6)
    atlas.save(args.output / f"{page}.webp", quality=92, method=6)
