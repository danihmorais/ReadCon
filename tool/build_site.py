from base64 import b64encode
from hashlib import sha256
from pathlib import Path
from shutil import copytree

from PIL import Image

source = Path("docs")
output = Path("build/site")
logo = "./assets/readcon_logo.webp"
widths = (320, 480, 576, 768, 960, 1152)
sizes = "(max-width: 800px) min(73.8vw, 370px), min(40.89vw, 555px)"


def variant(width):
    return f"./assets/readcon-{width}.webp"


def replace_once(html, target, replacement):
    if html.count(target) != 1:
        raise ValueError(f"Esperava uma ocorrência de {target}")
    return html.replace(target, replacement)


def digest(content):
    value = b64encode(sha256(content.encode("utf-8")).digest()).decode("ascii")
    return f"'sha256-{value}'"


def protect(html, css, script):
    guard = "if (window.self !== window.top) document.documentElement.inert = true"
    scripts = [digest(guard)]
    if script:
        scripts.append(digest(script))
    policy = (
        "default-src 'none'; base-uri 'none'; form-action 'none'; object-src 'none'; "
        f"img-src 'self'; style-src {digest(css)}; script-src {' '.join(scripts)}; "
        "require-trusted-types-for 'script'; trusted-types 'none'"
    )
    if script:
        policy += "; connect-src https://readcon-drive.daniel-assis-morais.workers.dev/ratings"
    charset = '<meta charset="utf-8">'
    return replace_once(
        html,
        charset,
        f'{charset}\n  <meta http-equiv="Content-Security-Policy" content="{policy}">\n'
        f'  <meta name="referrer" content="no-referrer">\n  <script>{guard}</script>',
    )


def build():
    copytree(source, output, dirs_exist_ok=True)
    with Image.open(source / logo) as image:
        for width in (96, *widths):
            resized = image.resize((width, width), Image.Resampling.LANCZOS)
            resized.save(output / variant(width), quality=82, method=6)

    candidates = ", ".join(f"{variant(w)} {w}w" for w in widths)
    css = (source / "site.css").read_text(encoding="utf-8")
    js = (source / "site.js").read_text(encoding="utf-8")
    for name in ("index.html", "politica-de-privacidade.html", "termos-de-servico.html"):
        html = (source / name).read_text(encoding="utf-8")
        html = replace_once(html, f'href="{logo}"', f'href="{variant(96)}"')
        html = replace_once(html, f'src="{logo}" width="44"', f'src="{variant(96)}" width="44"')
        stylesheet = '<link rel="stylesheet" href="./site.css">'
        html = replace_once(html, stylesheet, f"<style>{css}</style>")
        if name == "index.html":
            html = replace_once(
                html,
                f'src="{logo}" width="2048" height="2048"',
                f'src="{variant(576)}" srcset="{candidates}" sizes="{sizes}" '
                'width="576" height="576"',
            )
            html = replace_once(
                html,
                "<style>",
                f'<link rel="preload" as="image" imagesrcset="{candidates}" '
                f'imagesizes="{sizes}" fetchpriority="high">\n  <style>',
            )
            html = replace_once(html, '<script defer src="./site.js"></script>', "")
            html = replace_once(html, "</body>", f"<script>{js}</script>\n</body>")
        html = protect(html, css, js if name == "index.html" else None)
        (output / name).write_text(html, encoding="utf-8")


if __name__ == "__main__":
    build()
