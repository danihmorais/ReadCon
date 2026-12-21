import {readFileSync, writeFileSync} from 'node:fs'

const id = process.env.READCON_PUSH_D1_ID?.trim()
const {projectId, endpoint} = JSON.parse(process.env.READCON_PUSH_CONFIG || '{}')
if (!/^[a-f0-9]{8}-(?:[a-f0-9]{4}-){3}[a-f0-9]{12}$/i.test(id || '')) throw Error('READCON_PUSH_D1_ID inválido')
if (!/^[a-z][a-z0-9-]{4,28}[a-z0-9]$/.test(projectId || '')) throw Error('projectId inválido')
if (endpoint !== 'https://readcon-push.daniel-assis-morais.workers.dev/inscricoes') throw Error('Confira o endpoint de READCON_PUSH_CONFIG')
writeFileSync('wrangler.generated.toml', readFileSync('wrangler.toml','utf8')
  .replace('REPLACE_DATABASE', id).replace('REPLACE_PROJECT', projectId))
