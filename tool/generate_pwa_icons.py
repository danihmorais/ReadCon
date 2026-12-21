from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

output_dir = Path("web/icons")
output_dir.mkdir(parents=True, exist_ok=True)
source = Image.open("assets/readcon_logo.webp").convert("RGBA")
bounds = source.getchannel("A").point(lambda alpha: 255 if alpha >= 128 else 0).getbbox()
if not bounds:
    raise SystemExit("Logo vazia")
logo = source.crop(bounds)
background = Image.new("RGB", (2, 2))
background.putdata([(15, 88, 150), (31, 47, 114), (29, 51, 120), (29, 24, 79)])


def render(size, maskable=False):
    canvas = background.resize((size, size), Image.Resampling.BILINEAR)
    width = round(size * (0.78 if maskable else 1))
    artwork = logo.resize((width, width), Image.Resampling.LANCZOS)
    offset = (size - width) // 2
    mask = Image.new("L", artwork.size)
    edge = round(width * 0.055)
    ImageDraw.Draw(mask).rounded_rectangle(
        (edge, edge, width - edge, width - edge), radius=width // 8, fill=255
    )
    mask = mask.filter(ImageFilter.GaussianBlur(width * 0.026))
    canvas.paste(artwork, (offset, offset), ImageChops.multiply(mask, artwork.getchannel("A")))
    return canvas


for size in (84, 180, 192, 512, 1024):
    image = render(size, size == 1024)
    image.save(output_dir / f"readcon-{size}.png", optimize=True)
    if size in (192, 512):
        render(size, True).save(output_dir / f"maskable-{size}.png", optimize=True)
