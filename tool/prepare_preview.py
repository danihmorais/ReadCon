"""Build the private startup script and the public same-origin login separately."""
from base64 import b64encode
from hashlib import sha256
from pathlib import Path
import json
import re
import sys
from shutil import copytree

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
# Publish an independent test build so production assets can remain pinned.
copytree(Path('build/web'), target, dirs_exist_ok=True)
test_version = Path('test_version.txt').read_text(encoding='utf-8').strip()
if not re.fullmatch(r'\d+\.\d+\.\d+', test_version):
    raise SystemExit('Invalid test PWA version')
version_path = target / 'version.json'
if not version_path.is_file():
    raise SystemExit('Missing test PWA version metadata')
version_data = json.loads(version_path.read_text(encoding='utf-8'))
version_data['version'] = test_version
version_path.write_text(json.dumps(version_data, separators=(',', ':')) + '\n', encoding='utf-8')
html = re.sub(pattern, '', html)
html = html.replace('$FLUTTER_BASE_HREF', '/ReadCon/app-teste/')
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
if html.count('</head>') != 1:
    raise SystemExit('Unexpected preview document head')
version_script = f'<script>window.readConBuildVersion={json.dumps(test_version)};</script>'
html = html.replace('</head>', version_script + '\n</head>')
(target / 'index.html').write_text(html.replace(bootstrap, login.replace('__DIGEST__', digest)))
manifest = json.loads((web / 'manifest.json').read_text())
manifest.update(name='ReadCon Teste', short_name='ReadCon Teste')
for icon in manifest['icons']:
    icon['src'] = '/ReadCon/app-teste/' + icon['src']
manifest.pop('file_handlers', None)
(target / 'manifest.json').write_text(json.dumps(manifest))
english = json.loads((web / 'manifest.en.json').read_text())
manifest.update(lang='en', name='ReadCon Test', short_name='ReadCon Test',
                description=english['description'])
(target / 'manifest.en.json').write_text(json.dumps(manifest))
