import { build } from 'esbuild';
import { editorLabels, notebookMessages } from './labels.mjs';
import fs from 'node:fs';
const outdir = '../../web/notebook-assets';
const { metafile } = await build({
  entryPoints: ['editor.js'],
  outdir,
  bundle: true,
  plugins: [editorLabels],
  minify: true,
  format: 'esm',
  target: 'es2022',
  metafile: true,
  define: { READCON_NOTEBOOK_MESSAGES: JSON.stringify(notebookMessages), 'process.env.NODE_ENV': '"production"' },
  legalComments: 'inline',
});

// Resolve notices from the locked packages actually included in the web build.
import { execFileSync } from 'node:child_process';
const lock = JSON.parse(fs.readFileSync('package-lock.json')).packages;
const packages = new Set();
for (const file of Object.keys(metafile.inputs)) {
  const path = file.match(/^(.+\/)?node_modules\/(?:@[^/]+\/)?[^/]+/)?.[0];
  if (path) packages.add(path);
}
const read = (file) => fs.readFileSync(file, 'utf8');
const sources = ['labels.mjs', 'build.mjs'];
const notices = [
  'ReadCon • Cadernos | Componentes de terceiros / Third-party software',
  'Os componentes abaixo mantêm as próprias licenças. A restrição de uso comercial do ReadCon não se aplica a eles.',
  'BlockSuite © TOEVERYTHING PTE. LTD. and contributors. MPL-2.0.',
  'Source code / Código-fonte: ./sources.tar.gz (TypeScript, package sources and maps).',
  'https://github.com/toeverything/blocksuite/tree/df177511c94f1df7f63a06ed1d855a4185a34597',
  'https://github.com/toeverything/design',
  read('node_modules/@toeverything/theme/LICENSE'),
];
for (const path of [...packages].sort()) {
  const info = JSON.parse(read(path + '/package.json'));
  const license = info.license ?? (info.name === '@toeverything/theme' ? 'MPL-2.0' : null);
  notices.push('\n' + info.name + ' ' + info.version + ' • ' + license, lock[path].resolved);
  if (license === 'MPL-2.0') {
    sources.push(
      path + '/package.json',
      path + (info.name === '@toeverything/theme' ? '/dist' : '/src'),
    );
    continue;
  }
  const files = fs
    .readdirSync(path)
    .filter(
      (f) => /^(licen[sc]e|copying|notice)(\.|$)/i.test(f) && fs.statSync(path + '/' + f).isFile(),
    );
  if (files.length) notices.push(...files.map((f) => read(path + '/' + f)));
  else notices.push(read('notices/' + info.name.split('/').at(-1) + '.txt'));
}
fs.writeFileSync(outdir + '/notices.txt', notices.join('\n'));
execFileSync('tar', [
  'czf',
  outdir + '/sources.tar.gz',
  ...sources,
  'node_modules/@toeverything/theme/LICENSE',
]);
