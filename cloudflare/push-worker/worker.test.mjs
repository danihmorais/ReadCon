import {test} from 'node:test'
import assert from 'node:assert/strict'
import {DatabaseSync} from 'node:sqlite'
import {readFileSync} from 'node:fs'
import {generateKeyPair, SignJWT, exportPKCS8, jwtVerify} from 'jose'
import {accessToken, authorize} from './auth.mjs'
import worker, {createWorker} from './worker.mjs'

const fid = 'c' + '1'.repeat(21)
const secret = 'a'.repeat(64)
const origin = 'https://danihmorais.github.io'
const message = {body:'Veja o quadro',validate:false,cursor:0}
function request(data, path = '/inscricoes', source = origin) {
  return new Request('https://example.org'+path,{
    method:'POST',headers:{Origin:source,'Content-Type':'application/json'},body:JSON.stringify(data)
  })
}

function fixture(t, size = 0) {
  const db = new DatabaseSync(':memory:')
  t.after(() => db.close())
  db.exec(readFileSync(new URL('schema.sql',import.meta.url),'utf8'))
  for (let i=0; i<size; i++) db.prepare("INSERT INTO subscriptions(fid,owner,updated) VALUES(?,'x',unixepoch())").run('id'+i)
  const env = {
    PROJECT_ID:'demo-test',FCM_SERVICE_ACCOUNT:'test',
    REGISTRATION_LIMIT:{limit:async () => ({success:true})},
    DB:{
      prepare(sql) {
        const statement = db.prepare(sql)
        return {bind: (...params) => ({
          run: () => ({meta:statement.run(...params)}),
          all: () => ({results:statement.all(...params)})
        })}
      },
      batch: statements => statements.map(s => s.run())
    }
  }
  const api = createWorker(async () => '123',async () => 'fake')
  return {env, db, count:() => db.prepare('SELECT COUNT(*) n FROM subscriptions').get().n,
    send:data => api.fetch(request(data,'/enviar'),env),
    register:data => worker.fetch(request(data),env)}
}

test('inscrição idempotente, CORS, limite e cancelamento vinculado à instalação', async t => {
  const {env,register,count,db} = fixture(t)
  const input = {fid,secret,enabled:true}
  assert.equal((await worker.fetch(request(input,'/inscricoes','https://other.example'),env)).status,403)
  assert.equal((await register({...input,fid:'bad'})).status,400)
  assert.equal((await register({...input,padding:'a'.repeat(4200)})).status,400)
  for (let i=0;i<2;i++) {
    const response = await register(input)
    assert.equal(response.status,204)
    assert.equal(response.headers.get('Access-Control-Allow-Origin'),origin)
  }
  assert.notEqual(db.prepare('SELECT owner FROM subscriptions').get().owner,secret)
  assert.equal((await register({...input,secret:'b'.repeat(64)})).status,409)
  await register({...input,enabled:false,secret:'b'.repeat(64)})
  assert.equal(count(),1)
  for (let i=0;i<2;i++) assert.equal((await register({...input,enabled:false})).status,204)
  assert.equal(count(),0)
  env.REGISTRATION_LIMIT.limit = async () => ({success:false})
  assert.equal((await register(input)).status,429)
})

test('somente a execução manual autorizada da main pode enviar', async t => {
  const {env} = fixture(t)
  assert.equal((await worker.fetch(request(message,'/enviar'),env)).status,403)
  const {publicKey,privateKey} = await generateKeyPair('RS256')
  const claims = {repository_id:'1496909433',repository:'danihmorais/ReadCon',ref:'refs/heads/main',
    event_name:'workflow_dispatch',workflow_ref:'danihmorais/ReadCon/.github/workflows/push-send.yml@refs/heads/main',run_id:'123'}
  async function check(extra) {
    const token = await new SignJWT({...claims,...extra}).setProtectedHeader({alg:'RS256'})
      .setIssuer('https://token.actions.githubusercontent.com').setAudience('readcon-push')
      .setIssuedAt().setExpirationTime('5m').sign(privateKey)
    return authorize(new Request('https://example.org',{headers:{Authorization:'Bearer '+token}}),publicKey)
  }
  assert.equal(await check({}),'123')
  for (const extra of [{event_name:'pull_request'},{ref:'refs/heads/other'},{repository_id:'2'},{workflow_ref:'other'}]) {
    assert.equal(await check(extra),null)
  }
})

test('OAuth usa o projeto configurado e o escopo de mensagens', async t => {
  const {publicKey,privateKey} = await generateKeyPair('RS256',{extractable:true})
  const account = {client_email:'test@example.org',project_id:'demo-test',private_key:await exportPKCS8(privateKey)}
  t.mock.method(globalThis,'fetch',async (url,opts) => {
    assert.equal(url,'https://oauth2.googleapis.com/token')
    assert.equal(opts.redirect,'manual')
    const {payload} = await jwtVerify(opts.body.get('assertion'),publicKey,{audience:url,issuer:account.client_email})
    assert.equal(payload.scope,'https://www.googleapis.com/auth/firebase.messaging')
    return Response.json({access_token:'mock',expires_in:3600})
  })
  const env = {PROJECT_ID:'demo-test',FCM_SERVICE_ACCOUNT:JSON.stringify(account)}
  await assert.rejects(accessToken({...env,PROJECT_ID:'another'}))
  assert.equal(await accessToken(env),'mock')
})

test('validação nunca entrega, mesmo com vários inscritos', async t => {
  const {send} = fixture(t,3)
  const calls = t.mock.method(globalThis,'fetch',async () => Response.json({}))
  assert.equal((await send({...message,body:' '})).status,400)
  assert.equal((await send({...message,validate:'false'})).status,400)
  assert.equal((await send({...message,validate:true})).status,200)
  assert.equal(calls.mock.callCount(),1)
  assert.equal(JSON.parse(calls.mock.calls[0].arguments[1].body).validate_only,true)
})

test('paginação sem duplicidade, sem novas adesões durante o envio', async t => {
  const {send,register} = fixture(t,22)
  const ids = new Set()
  t.mock.method(globalThis,'fetch',async (url,opts) => {
    assert.equal(url,'https://fcm.googleapis.com/v1/projects/demo-test/messages:send')
    const payload = JSON.parse(opts.body)
    assert.equal(payload.validate_only,false)
    assert.deepEqual(payload.message.data,{type:'bulletin',body:message.body})
    ids.add(payload.message.fid)
    return Response.json({name:'accepted'})
  })
  assert.deepEqual(await (await send(message)).json(),{accepted:20,failed:0,invalid:0,next:20})
  await register({fid,secret,enabled:true})
  assert.equal((await send(message)).status,409)
  const page = {...message,cursor:20}
  assert.deepEqual(await (await send(page)).json(),{accepted:2,failed:0,invalid:0,next:null})
  assert.equal((await send(page)).status,409)
  assert.equal(ids.size,22)
})

test('remove apenas UNREGISTERED, interrompe em 429 e limpa inativos', async t => {
  const {send,count,db,env} = fixture(t,8)
  let n = 0
  t.mock.method(globalThis,'fetch',async () => {
    n++
    if (n === 1) return Response.json({error:{details:[{errorCode:'UNREGISTERED'}]}},{status:404})
    return Response.json({}, {status:n === 2 ? 404 : 429})
  })
  assert.equal((await send(message)).status,503)
  assert.equal(n,4)
  assert.equal(count(),7)
  db.exec('UPDATE subscriptions SET updated=0')
  await worker.scheduled({},env)
  assert.equal(count(),0)
})

test('ação de envio exige confirmação, renova o cursor e oculta tokens', async t => {
  const old = process.env
  process.env = {...old,MESSAGE:'Teste',MODE:'Todos os inscritos',CONFIRMATION:'',
    ACTIONS_ID_TOKEN_REQUEST_URL:'https://example.org/oidc?key=123',
    ACTIONS_ID_TOKEN_REQUEST_TOKEN:'request'}
  t.after(() => {process.env = old})
  const calls = []
  const mock = t.mock.method(globalThis,'fetch',async (url,options) => {
    if (url instanceof URL) {
      assert.equal(url.searchParams.get('audience'),'readcon-push')
      assert.equal(options.headers.Authorization,'Bearer request')
      return Response.json({value:'identity'})
    }
    assert.equal(url,'https://readcon-push.daniel-assis-morais.workers.dev/enviar')
    assert.equal(options.headers.Authorization,'Bearer identity')
    const {cursor,validate} = JSON.parse(options.body)
    calls.push([cursor,validate])
    return Response.json({accepted:1,invalid:0,failed:0,next:cursor || validate ? null : 22})
  })
  await assert.rejects(import('./send.mjs?denied'),/Confirmação/)
  assert.equal(mock.mock.callCount(),0)
  process.env.CONFIRMATION = 'ENVIAR'
  await import('./send.mjs?send')
  process.env.MODE = 'Validar sem enviar'
  await import('./send.mjs?validate')
  assert.deepEqual(calls,[[0,false],[22,false],[0,true]])
})

const plan = {start:540,end:1080,interval:45,days:'12345',zone:'America/Sao_Paulo',
  pause:0,goal:false,cards:false,completed:'',review:-1,version:'b'.repeat(32)}
const studyInput = {fid,secret,enabled:true,study:plan,bulletin:false}
const preference = input => request(input,'/preferencias')

test('lembrete independente do boletim, bloqueio por instalação e cancelamento', async t => {
  const {env,db,send,count} = fixture(t)
  const put = data => worker.fetch(preference(data),env)
  assert.equal((await put(studyInput)).status,204)
  const row = () => db.prepare('SELECT * FROM study_schedules').get()
  assert.equal(row().bulletin,0)
  assert.equal((await put({...studyInput,secret:'c'.repeat(64),bulletin:true})).status,409)
  assert.equal(row().bulletin,0)
  assert.equal((await (await send(message)).json()).accepted,0)
  assert.equal((await put({...studyInput,bulletin:true})).status,204)
  assert.equal(row().bulletin,1)
  assert.equal((await put({...studyInput,bulletin:true,study:null})).status,204)
  assert.equal(row(),undefined)
  assert.equal(count(),1)
  await put(studyInput)
  await worker.fetch(request({fid,secret,enabled:false}),env)
  assert.equal(count(),0)
  assert.equal(row(),undefined)
})

test('cron concorrente entrega uma vez e avança para o próximo horário', async t => {
  const {env,db} = fixture(t)
  const at = Date.parse('2026-12-21T12:00:00Z')
  t.mock.method(Date,'now',() => at)
  const api = createWorker(async () => '123',async () => 'fake')
  const input = {...studyInput,study:{...plan,goal:true,cards:true,review:at/1000,completed:'2026-12-21'}}
  await api.fetch(preference(input),env)
  db.exec('UPDATE study_schedules SET next_due='+at/1000)
  const calls = t.mock.method(globalThis,'fetch',async () => Response.json({name:'ok'}))
  const tick = () => api.scheduled({cron:'* * * * *',scheduledTime:at},env)
  await Promise.all([tick(),tick()])
  assert.equal(calls.mock.callCount(),1)
  const sent = JSON.parse(calls.mock.calls[0].arguments[1].body).message
  assert.equal(sent.fid,fid)
  assert.equal(sent.data.type,'study')
  assert.equal(sent.data.version,plan.version)
  assert.equal(sent.webpush.headers.TTL,'600')
  assert.match(sent.data.body,/flashcards/)
  assert.doesNotMatch(sent.data.body,/meta/)
  assert.equal(db.prepare('SELECT next_due FROM study_schedules').get().next_due,at/1000+2700)
  await api.fetch(preference({...input,study:{...input.study,review:-1}}),env)
  db.exec('UPDATE study_schedules SET next_due='+at/1000)
  await tick()
  assert.equal(calls.mock.callCount(),1)
})

test('FCM interrompe o lote em redirecionamento sem remover a inscrição', async t => {
  const {send,count} = fixture(t,1)
  const calls = t.mock.method(globalThis,'fetch',async () => Response.json(
    {error:{details:[{errorCode:'UNREGISTERED'}]}},
    {status:307,headers:{Location:'https://example.org/other'}}
  ))
  const response = await send({...message,validate:true})
  assert.equal(response.status,503)
  assert.equal((await response.json()).error,'interrupted')
  assert.equal(calls.mock.callCount(),1)
  assert.equal(calls.mock.calls[0].arguments[1].redirect,'manual')
  assert.equal(count(),1)
})

test('validação usa a renovação mais recente e não divulga a resposta bruta', async t => {
  const {send,db,count} = fixture(t,3)
  db.exec("UPDATE subscriptions SET updated=updated-60 WHERE fid!='id1'")
  const calls = t.mock.method(globalThis,'fetch',async () => Response.json({
    error:{status:'PERMISSION_DENIED',message:'private',details:[{errorCode:'SENDER_ID_MISMATCH',fid:'private'}]}
  },{status:403}))
  const result = await (await send({...message,validate:true})).json()
  assert.equal(calls.mock.callCount(),1)
  assert.equal(JSON.parse(calls.mock.calls[0].arguments[1].body).message.fid,'id1')
  assert.deepEqual(result,{accepted:0,invalid:0,failed:1,next:null,
    diagnostic:{status:403,code:'SENDER_ID_MISMATCH'}})
  assert.equal(count(),3)
})

test('workflow mostra somente códigos conhecidos, inclusive quando o Worker interrompe o lote', async t => {
  const old = process.env
  process.env = {...old,MESSAGE:'Teste',MODE:'Validar sem enviar',
    ACTIONS_ID_TOKEN_REQUEST_URL:'https://example.org/oidc',ACTIONS_ID_TOKEN_REQUEST_TOKEN:'test'}
  t.after(() => {process.env = old})
  let code = 'SERVICE_DISABLED'
  t.mock.method(globalThis,'fetch',async url => url instanceof URL ? Response.json({value:'test'}) :
    Response.json({diagnostic:{status:403,code},message:'private'}, {status:503}))
  await assert.rejects(import('./send.mjs?disabled'),/FCM HTTP 403 \(SERVICE_DISABLED\)/)
  code = 'private'
  await assert.rejects(import('./send.mjs?unknown'),/^Error: FCM HTTP 403 sem código reconhecido\.$/)
})

test('cancelamento durante a autenticação impede o envio do lembrete', async t => {
  const {env,db} = fixture(t)
  const at = Date.parse('2026-12-21T12:00:00Z')
  t.mock.method(Date,'now',() => at)
  const api = createWorker(async () => '123',async () => {
    db.exec('DELETE FROM study_schedules')
    return 'fake'
  })
  await api.fetch(preference(studyInput),env)
  db.exec('UPDATE study_schedules SET next_due='+at/1000)
  const calls = t.mock.method(globalThis,'fetch',async () => Response.json({name:'ok'}))
  await api.scheduled({cron:'* * * * *',scheduledTime:at},env)
  assert.equal(calls.mock.callCount(),0)
})
