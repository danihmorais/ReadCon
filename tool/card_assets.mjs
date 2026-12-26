import {cpSync, mkdirSync} from 'node:fs'

const out = 'web/card-assets'
mkdirSync(out, {recursive:true})
for (const file of ['katex.min.js','katex.min.css','fonts']) {
  cpSync('node_modules/katex/dist/'+file,out+'/'+file,{recursive:true})
}
for (const file of ['highlight.min.js','styles/github-dark.min.css']) {
  cpSync('node_modules/@highlightjs/cdn-assets/'+file,out+'/'+file.split('/').pop())
}
for (const pkg of ['katex','@highlightjs/cdn-assets']) {
  cpSync('node_modules/'+pkg+'/LICENSE',out+'/'+pkg.split('/').pop()+'-LICENSE.txt')
}
cpSync('node_modules/pdf-lib/dist/pdf-lib.min.js',out+'/pdf-lib.min.js')
cpSync('node_modules/pdf-lib/LICENSE.md',out+'/pdf-lib-LICENSE.md')
