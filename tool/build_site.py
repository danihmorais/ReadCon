from base64 import b64encode
from hashlib import sha256
from pathlib import Path
from shutil import copytree
from xml.etree import ElementTree

from PIL import Image

source = Path("docs")
output = Path("build/site")
logo = "./assets/readcon_logo.webp"
widths = (320, 480, 576, 768, 960, 1152)
sizes = "(max-width: 800px) min(73.8vw, 370px), min(40.89vw, 555px)"


def variant(width, extension="webp"):
    return f"./assets/readcon-{width}.{extension}"


def replace_once(html, target, replacement):
    if html.count(target) != 1:
        raise ValueError(f"Esperava uma ocorrência de {target}")
    return html.replace(target, replacement)


def digest(content):
    value = b64encode(sha256(content.encode("utf-8")).digest()).decode("ascii")
    return f"'sha256-{value}'"


def protect(html, css, script, endpoint):
    guard = "if (window.self !== window.top) document.documentElement.hidden = document.documentElement.inert = true"
    scripts = [digest(guard)]
    if script:
        scripts.append(digest(script))
    policy = (
        "default-src 'none'; base-uri 'none'; form-action 'none'; object-src 'none'; "
        f"img-src 'self'; style-src {digest(css)}; script-src {' '.join(scripts)}; "
        "require-trusted-types-for 'script'; trusted-types 'none'"
    )
    if endpoint:
        policy += f"; connect-src {endpoint}"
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
            if width != 96:
                resized.save(output / variant(width, "avif"), quality=60, speed=5)

    candidates = ", ".join(f"{variant(w)} {w}w" for w in widths)
    modern = ", ".join(f"{variant(w, 'avif')} {w}w" for w in widths)
    css = (source / "site.css").read_text(encoding="utf-8")
    pages = {
        "index.html": ("site.js", "https://readcon-drive.daniel-assis-morais.workers.dev/ratings"),
        "relatar.html": ("relatar.js", "https://readcon-feedback.daniel-assis-morais.workers.dev/feedback"),
        "politica-de-privacidade.html": (None, None),
        "termos-de-servico.html": (None, None),
    }
    base = "https://danihmorais.github.io/ReadCon/"
    urls = [base + ("" if page == "index.html" else page) for page in pages]
    namespace = "http://www.sitemaps.org/schemas/sitemap/0.9"
    ElementTree.register_namespace("", namespace)
    root = ElementTree.Element(f"{{{namespace}}}urlset")
    for url in urls:
        entry = ElementTree.SubElement(root, f"{{{namespace}}}url")
        ElementTree.SubElement(entry, f"{{{namespace}}}loc").text = url
    ElementTree.indent(root)
    sitemap = output / "sitemap.xml"
    ElementTree.ElementTree(root).write(sitemap, encoding="utf-8", xml_declaration=True)
    (output / "sitemap.txt").write_text("\n".join(urls) + "\n", encoding="utf-8")
    if ElementTree.parse(sitemap).findall(".//{*}loc") == []:
        raise ValueError("Sitemap vazio")
    for name, (script, endpoint) in pages.items():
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
                '<picture class="art">',
                f'<picture class="art"><source type="image/avif" srcset="{modern}" sizes="{sizes}">',
            )
            html = replace_once(
                html,
                '<meta name="theme-color" content="#081832">',
                f'<link rel="preload" as="image" type="image/avif" imagesrcset="{modern}" '
                f'imagesizes="{sizes}" fetchpriority="high">\n  <meta name="theme-color" content="#081832">',
            )
        js = None
        if script:
            js = (source / script).read_text(encoding="utf-8")
            html = replace_once(html, f'<script defer src="./{script}"></script>', "")
            html = replace_once(html, "</body>", f"<script>{js}</script>\n</body>")
        canonical = base + ("" if name == "index.html" else name)
        if f'<link rel="canonical" href="{canonical}">' not in html:
            raise ValueError(f"URL canônica incorreta em {name}")
        html = protect(html, css, js, endpoint)
        (output / name).write_text(html, encoding="utf-8")


if __name__ == "__main__":
    build()
