import test from 'node:test'
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {runInNewContext} from 'node:vm'
import {webcrypto as crypto} from 'node:crypto'

test('preview retries a mismatch once and never executes unverified code', async () => {
  const html = readFileSync('cloudflare/app-teste/login.html','utf8')
  const script = html.match(/<script>([\s\S]*?)<\/script>/)[1]
  const redirects = []
  let code = 401
  let executed = false
  function open(href) {
    const elements = {}
    const querySelector = key => elements[key] ??= {querySelector,focus(){}}
    const document = {querySelector,documentElement:{},createElement(){executed = true}}
    runInNewContext(script,{
      window:{},document,location:{href,replace:url=>redirects.push(url)},
      navigator:{onLine:true},URL,crypto,btoa,AbortSignal,
      fetch:async()=>new Response('invalid',{status:code})
    })
    return async () => {
      elements.input.value = 'example-only-12'
      await elements.form.onsubmit({preventDefault(){}})
      return elements.output.textContent
    }
  }
  const submit = open('https://example.org/app-teste/')
  assert.match(await submit(),/Senha incorreta/)
  assert.equal(redirects.length,0)
  code = 200
  await submit()
  assert.equal(redirects.length,1)
  assert.equal(new URL(redirects[0]).searchParams.size,1)
  assert.match(await open(redirects[0])(),/Versões diferentes/)
  assert.equal(redirects.length,1)
  assert.equal(executed,false)
})

test('check and apply with a locked library and enrolled device', async () => {
  const record = JSON.stringify({salt:btoa('s'.repeat(16)),hash:btoa('h'.repeat(32)),device:{id:'saved'}})
  const nodes = []
  function createElement(tag) {
    const node = {tag,dataset:{},append(){},addEventListener(){},setAttribute(){},showModal(){}}
    nodes.push(node)
    return node
  }
  let launches = 0, activations = 0, result = 'current'
  const writes = []
  const context = {
    document:{body:createElement('body'),createElement,addEventListener(){}},
    localStorage:{getItem:()=>record,setItem:()=>writes.push('set'),removeItem:()=>writes.push('remove')},
    addEventListener(){},atob,readconText:key=>key,setTimeout:callback=>callback(),
    readConCheckForUpdates:async()=>result,
    readConUpdateProgress:()=> 'available',
    readConActivatePwaUpdate:async()=>{activations++; return true}
  }
  runInNewContext(readFileSync('web/app_lock.js','utf8'),context)
  context.readconLock.start(()=>launches++)
  const button = nodes.find(node=>node.textContent==='bridgeLockCheckUpdate')
  assert.equal(button.type,'button')
  await button.onclick()
  assert.equal(nodes.at(-1).textContent,'bridgeLockUpToDate')
  result = 'error'
  await button.onclick()
  assert.equal(nodes.at(-1).textContent,'bridgeLockUpdateError')
  result = 'downloading'
  await button.onclick()
  assert.equal(button.textContent,'bridgeLockApply')
  assert.equal(activations,0)
  await button.onclick()
  assert.equal(activations,1)
  assert.equal(launches,0)
  assert.deepEqual(writes,[])
  assert.ok(nodes.some(node=>node.textContent==='bridgeLockDevice'))
})
