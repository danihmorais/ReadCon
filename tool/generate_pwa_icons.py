from pathlib import Path

from PIL import Image

source_path = Path("assets/readcon_logo.webp")
output_dir = Path("web/icons")

if not source_path.is_file():
    raise SystemExit(f"Logo oficial não encontrada: {source_path}")

output_dir.mkdir(parents=True, exist_ok=True)
source = Image.open(source_path).convert("RGBA")
background = Image.new("RGBA", source.size, (255, 255, 255, 255))
background.alpha_composite(source)

for size in (84, 180, 192, 512, 1024):
    image = background.resize((size, size), Image.Resampling.LANCZOS)
    palette_image = image.convert("RGB").quantize(
        colors=256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE
    )
    output_path = output_dir / f"readcon-{size}.png"
    palette_image.save(output_path, format="PNG", optimize=True, compress_level=9)
    print(f"Gerado {output_path} ({size}x{size})")
