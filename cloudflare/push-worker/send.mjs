import {describeFailure} from './diagnostics.mjs'
const body = process.env.MESSAGE?.trim()
const validate = process.env.MODE === 'Validar sem enviar'
if (!body || body.length > 240) throw Error('Informe uma mensagem de até 240 caracteres.')
if (!validate && (process.env.MODE !== 'Todos os inscritos' || process.env.CONFIRMATION !== 'ENVIAR')) {
  throw Error('Confirmação de envio ausente.')
}

const oidc = new URL(process.env.ACTIONS_ID_TOKEN_REQUEST_URL)
oidc.searchParams.set('audience','readcon-push')
let jwt, renewAt = 0
let cursor = 0
let accepted = 0
let invalid = 0
let failed = 0
do {
  if (Date.now() >= renewAt) {
    const response = await fetch(oidc, {
      redirect:'error',
      headers:{Authorization:'Bearer ' + process.env.ACTIONS_ID_TOKEN_REQUEST_TOKEN}
    })
    if (!response.ok) throw Error('Falha de autenticação do GitHub.')
    jwt = (await response.json()).value
    renewAt = Date.now() + 180000
  }
  const response = await fetch('https://readcon-push.daniel-assis-morais.workers.dev/enviar', {
    method:'POST', redirect:'error', signal:AbortSignal.timeout(90000),
    headers:{Authorization:'Bearer ' + jwt, 'Content-Type':'application/json'},
    body:JSON.stringify({validate,body,cursor})
  })
  const result = await response.json().catch(() => null)
  if (result?.accepted != null) {
    accepted += result.accepted
    invalid += result.invalid
    failed += result.failed
    console.log(validate ? 'Validação sem entrega' : 'Envio', {accepted,invalid,failed})
  }
  if (validate && result?.diagnostic) throw Error(describeFailure(result.diagnostic))
  if (!response.ok || result?.accepted == null) {
    throw Error('Lote interrompido (HTTP ' + response.status + '). Confira as configurações e os lotes anteriores antes de iniciar outro envio.')
  }
  cursor = result.next
} while (cursor !== null)
if (!accepted && !invalid && !failed) throw Error('Nenhuma inscrição ativa. Ative as notificações em um dispositivo primeiro.')
if (failed || (validate && !accepted)) throw Error('Verifique as falhas antes de um novo envio.')
