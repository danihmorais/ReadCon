import test from 'node:test'
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import vm from 'node:vm'
import worker from '../cloudflare/app-teste/worker.mjs'

const origin = 'https://danihmorais.github.io'
const root = 'https://preview.example/app-teste/bridge.js'
const password = 'test-only-12'
const request = (pass,source=origin) => new Request(root,{
  headers:{Origin:source,...(pass ? {Authorization:'Basic '+btoa('readcon:'+pass)} : {})}
})
test('prévia exige senha, restringe CORS e remove credenciais antes de buscar o arquivo',async()=>{
  let calls = 0
  const env = {TEST_PASSWORD:password,ASSETS:{fetch(req){
    calls++
    assert.equal(req.headers.has('authorization'),false)
    assert.equal(req.url,root)
    return new Response('asset')
  }}}
  const options = await worker.fetch(new Request(root,{method:'OPTIONS',headers:{Origin:origin}}),env)
  assert.equal(options.status,204)
  assert.equal(options.headers.get('Access-Control-Allow-Headers'),'Authorization')
  assert.equal((await worker.fetch(request(password,'https://other.example'),env)).status,403)
  for (const pass of [null,password+'x',password.slice(1)+'x']) {
    assert.equal((await worker.fetch(request(pass),env)).status,401)
  }
  assert.equal((await worker.fetch(request(password),{})).status,503)
  const short = password.slice(1)
  assert.equal((await worker.fetch(request(short),{...env,TEST_PASSWORD:short})).status,503)
  assert.equal(calls,0)
  const res = await worker.fetch(request(password),env)
  assert.equal(calls,1)
  assert.equal(res.status,200)
  assert.equal(await res.text(),'asset')
  assert.equal(res.headers.get('Access-Control-Allow-Origin'),origin)
  assert.match(res.headers.get('cache-control'),/no-store/)
})
test('GA4 sends basic cookieless metrics by default and scopes the script to production',()=>{
  const script = readFileSync('tool/google_services.js','utf8')
  for (const [origin,pathname,allowed] of [
    ['https://danihmorais.github.io','/ReadCon/app/',true],
    ['https://danihmorais.github.io','/ReadCon/app-teste/',false],
    ['https://preview.example','/ReadCon/app/',false]
  ]) {
    const loaded = [], window = {}, values = new Map()
    const localStorage = {
      getItem:key=>values.get(key) ?? null,
      setItem:(key,value)=>values.set(key,String(value))
    }
    const document = {
      cookie:'',
      createElement:()=>({}),
      head:{appendChild:script=>loaded.push(script.src)}
    }
    vm.runInNewContext(script,{
      window,location:{origin,pathname,hostname:'danihmorais.github.io'},
      READCON_GOOGLE:{measurement:'G-EXAMPLE',version:'1.0.0'},
      document,localStorage
    })
    assert.equal(loaded.length,allowed ? 1 : 0)
    if (allowed) {
      const calls = window.dataLayer.map(call=>Array.from(call))
      const consent = calls.find(call=>call[0]==='consent' && call[1]==='default')
      const config = calls.find(call=>call[0]==='config')
      assert.equal(consent[2].analytics_storage,'denied')
      assert.equal(consent[2].ad_storage,'denied')
      assert.equal(config[2].page_title,'ReadCon')
      assert.equal(config[2].page_location,origin + '/ReadCon/app/')
      assert.equal(config[2].readcon_version,'1.0.0')
      assert.equal(values.get('readcon.device.analyticsConsent'),undefined)
      window.readconGoogle.setConsent('full')
      assert.equal(values.get('readcon.device.analyticsConsent'),'full')
      const update = window.dataLayer.map(call=>Array.from(call))
        .filter(call=>call[0]==='consent' && call[1]==='update').at(-1)
      assert.equal(update[2].analytics_storage,'granted')
      window.readconGoogle.setConsent('basic')
      assert.equal(values.get('readcon.device.analyticsConsent'),'basic')
      const revoke = window.dataLayer.map(call=>Array.from(call))
        .filter(call=>call[0]==='consent' && call[1]==='update').at(-1)
      assert.equal(revoke[2].analytics_storage,'denied')
      assert.equal(window.readconGoogle.setConsent('invalid'),false)
    } else {
      assert.equal(window.readconGoogle,undefined)
      assert.equal(window.dataLayer,undefined)
    }
  }
})
test('saved full consent and revocation clear analytics cookies',()=>{
  const script = readFileSync('tool/google_services.js','utf8')
  const values = new Map([['readcon.device.analyticsConsent','full']])
  const writes = []
  const localStorage = {
    getItem:key=>values.get(key) ?? null,
    setItem:(key,value)=>values.set(key,String(value))
  }
  const cookieValue = '_ga=GA1.2.3; _ga_G-EXAMPLE=GS1.1.4; other=value'
  const document = {
    get cookie(){return cookieValue},
    set cookie(value){writes.push(value)},
    createElement:()=>({}),
    head:{appendChild(){}}
  }
  const window = {}
  vm.runInNewContext(script,{
    window,location:{origin:'https://danihmorais.github.io',pathname:'/ReadCon/app/',hostname:'danihmorais.github.io'},
    READCON_GOOGLE:{measurement:'G-EXAMPLE',version:'1.2.3'},document,localStorage
  })
  const calls = window.dataLayer.map(call=>Array.from(call))
  const consent = calls.find(call=>call[0]==='consent' && call[1]==='default')
  const config = calls.find(call=>call[0]==='config')
  assert.equal(consent[2].analytics_storage,'granted')
  assert.equal(config[2].readcon_version,'1.2.3')
  assert.equal(window.readconGoogle.setConsent('off'),true)
  assert.equal(values.get('readcon.device.analyticsConsent'),'off')
  const update = window.dataLayer.map(call=>Array.from(call))
    .filter(call=>call[0]==='consent' && call[1]==='update').at(-1)
  assert.equal(update[2].analytics_storage,'denied')
  assert.ok(writes.some(value=>value.startsWith('_ga=; Max-Age=0')))
  assert.ok(writes.some(value=>value.startsWith('_ga_G-EXAMPLE=; Max-Age=0')))
})
test('preview não registra o service worker offline',()=>{
  let calls = 0
  const window = {location:{pathname:'/ReadCon/app-teste/'},addEventListener(){}}
  vm.runInNewContext(readFileSync('web/readcon_pwa.js','utf8'),{
    window,navigator:{serviceWorker:{register(){calls++}}}
  })
  assert.equal(calls,0)
})
