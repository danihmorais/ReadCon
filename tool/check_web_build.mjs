import {readdirSync, statSync} from 'node:fs'
import {join} from 'node:path'

const root = process.argv[2] ?? 'build/web'
const entries = readdirSync(root).filter(name => name.startsWith('main.dart.'))

for (const extension of ['wasm', 'mjs', 'js']) {
  const pattern = new RegExp('^main\\.dart\\.(?:[a-f0-9]+\\.)?' + extension + '$')
  const valid = entries.some(name => {
    if (!pattern.test(name)) return false
    const file = statSync(join(root, name))
    return file.isFile() && file.size > 0
  })
  if (!valid) {
    console.error('Arquivo ausente ou vazio: main.dart.[hash.]' + extension)
    console.error('Arquivos encontrados:', entries)
    process.exitCode = 1
  }
}
