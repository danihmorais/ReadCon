import test from 'node:test'
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import vm from 'node:vm'
import worker from '../cloudflare/app-teste/worker.mjs'

const root = 'https://preview.example/'
const password = 'test-only-12'
const request = (path,pass) => new Request(root + path,{
  headers:pass ? {Authorization:'Basic '+btoa('readcon:'+pass)} : {}
})
test('senha obrigatória inclusive nos arquivos internos, sem cache nem credenciais no origin',async()=>{
  const env = {TEST_PASSWORD:password,ASSETS:{fetch(req){
    assert.equal(req.headers.has('authorization'),false)
    return new Response('asset')
  }}}
  for (const path of ['','app-teste/','app-teste/main.dart.js','app-teste/assets/a.pdf']) {
    for (const pass of [null,password+'x',password.slice(1)+'x']) {
      const res = await worker.fetch(request(path,pass),env)
      assert.equal(res.status,401)
      assert.match(res.headers.get('www-authenticate'),/^Basic/)
    }
    assert.equal((await worker.fetch(request(path,password),{})).status,403)
    const short = password.slice(1)
    assert.equal((await worker.fetch(request(path,short),{...env,TEST_PASSWORD:short})).status,403)
    const res = await worker.fetch(request(path,password),env)
    assert.equal(res.status,path ? 200 : 302)
    assert.match(res.headers.get('cache-control'),/no-store/)
  }
})
test('GA4 e AdSense exigem origem de produção e adesão independente',()=>{
  const script = readFileSync('tool/google_services.js','utf8')
  for (const [origin,pathname,allowed] of [
    ['https://danihmorais.github.io','/ReadCon/app/',true],
    ['https://danihmorais.github.io','/app-teste/',false],
    ['https://preview.example','/ReadCon/app/',false]
  ]) {
    const loaded = [], window = {}
    vm.runInNewContext(script,{window,location:{origin,pathname},
      READCON_GOOGLE:{measurement:'G-EXAMPLE',publisher:'ca-pub-0000000000000000'},
      document:{createElement:()=>({}),head:{appendChild:s=>loaded.push(s.src)}}})
    window.readconGoogle?.enable({})
    assert.deepEqual(loaded,[])
    window.readconGoogle?.enable({analytics:true})
    assert.equal(loaded.length,allowed ? 1 : 0)
    window.readconGoogle?.enable({analytics:true,ads:true})
    assert.equal(loaded.length,allowed ? 2 : 0)
  }
})
test('preview não registra o service worker offline',()=>{
  let calls = 0
  const window = {location:{pathname:'/app-teste/'},addEventListener(){}}
  vm.runInNewContext(readFileSync('web/readcon_pwa.js','utf8'),{
    window,navigator:{serviceWorker:{register(){calls++}}}
  })
  assert.equal(calls,0)
})
