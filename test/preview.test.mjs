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
test('GA4 exige origem de produção e adesão; anúncios nunca são carregados',()=>{
  const script = readFileSync('tool/google_services.js','utf8')
  for (const [origin,pathname,allowed] of [
    ['https://danihmorais.github.io','/ReadCon/app/',true],
    ['https://danihmorais.github.io','/ReadCon/app-teste/',false],
    ['https://preview.example','/ReadCon/app/',false]
  ]) {
    const loaded = [], window = {}
    vm.runInNewContext(script,{window,location:{origin,pathname},
      READCON_GOOGLE:{measurement:'G-EXAMPLE',version:'1.0.0'},
      document:{createElement:()=>({}),head:{appendChild:s=>loaded.push(s.src)}}})
    window.readconGoogle?.enable({})
    assert.deepEqual(loaded,[])
    window.readconGoogle?.enable({analytics:true})
    assert.equal(loaded.length,allowed ? 1 : 0)
    if (allowed) {
      const config = window.dataLayer.find(call => call[0] === 'config')
      assert.equal(config[2].readcon_version,'1.0.0')
      assert.equal(config[2].page_title,'ReadCon')
      assert.equal(config[2].page_location,origin + '/ReadCon/app/')
      assert.notEqual(config[2].send_page_view,false)
    } else {
      assert.equal(window.dataLayer,undefined)
    }
    window.readconGoogle?.enable({analytics:true,ads:true})
    assert.equal(loaded.length,allowed ? 1 : 0)
    assert.ok(!loaded.some(src => /googlesyndication|adsbygoogle/.test(src)))
  }
})
test('preview não registra o service worker offline',()=>{
  let calls = 0
  const window = {location:{pathname:'/ReadCon/app-teste/'},addEventListener(){}}
  vm.runInNewContext(readFileSync('web/readcon_pwa.js','utf8'),{
    window,navigator:{serviceWorker:{register(){calls++}}}
  })
  assert.equal(calls,0)
})
