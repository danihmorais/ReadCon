"""Build the private startup script and the public same-origin login separately."""
from base64 import b64encode
from hashlib import sha256
from pathlib import Path
import json
import re
import sys

web = Path('web')
html = (web / 'index.html').read_text()
pattern = r'  <script defer src="([\w-]+\.js)"></script>\n'
scripts = re.findall(pattern, html)
if not scripts or scripts[0] != 'feature_assets.js' or scripts[-1] != 'readcon_pwa.js':
    raise SystemExit('Unexpected ReadCon bridge order')

# Use the sources before prepare_app adds the production Google and push clients.
bundle = '\n;\n'.join((web / name).read_text() for name in scripts).encode()
if any(host in bundle for host in (b'googletagmanager.com', b'googlesyndication.com')):
    raise SystemExit('Unexpected Google integration in preview')
private = Path('build/private/app-teste')
private.mkdir(parents=True, exist_ok=True)
(private / 'bridge.js').write_bytes(bundle)
if '--worker-only' in sys.argv:
    sys.exit(0)

target = Path('build/site/app-teste')
target.mkdir(parents=True, exist_ok=True)
# Reuse the exact production Flutter assets, OAuth callbacks and loading screen.
# The URL of the document stays under /ReadCon/app-teste/.
html = re.sub(pattern, '', html)
html = html.replace('$FLUTTER_BASE_HREF', '/ReadCon/app/')
production = Path('build/web/index.html').read_text()
meta = r'<meta name="google-signin-client_id" content="[^"]*">'
html = re.sub(meta, re.search(meta, production).group(), html)
html = html.replace('href="manifest.json"', 'href="/ReadCon/app-teste/manifest.json"')
html = html.replace('<title>ReadCon</title>', '<title>ReadCon Teste</title>\n  <meta name="robots" content="noindex,nofollow">')
html = html.replace('content="ReadCon"', 'content="ReadCon Teste"')
html = html.replace('<div id="loading"', '<div hidden id="loading"')
bootstrap = '<script src="flutter_bootstrap.js" defer></script>'
if html.count(bootstrap) != 1:
    raise SystemExit('Unexpected Flutter bootstrap')
login = Path('cloudflare/app-teste/login.html').read_text()
digest = b64encode(sha256(bundle).digest()).decode()
(target / 'index.html').write_text(html.replace(bootstrap, login.replace('__DIGEST__', digest)))
manifest = json.loads((web / 'manifest.json').read_text())
manifest.update(name='ReadCon Teste', short_name='ReadCon Teste')
for icon in manifest['icons']:
    icon['src'] = '/ReadCon/app/' + icon['src']
manifest.pop('file_handlers', None)
(target / 'manifest.json').write_text(json.dumps(manifest))
