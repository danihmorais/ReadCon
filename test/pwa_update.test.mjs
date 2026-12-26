import test from 'node:test'
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import vm from 'node:vm'

const source = file => readFileSync(new URL('../web/'+file+'.js', import.meta.url), 'utf8')
const tick = () => new Promise(resolve=>setImmediate(resolve))

async function client({path='/ReadCon/app/', currentVersion='1.0.0', getRemoteVersion=()=>currentVersion}={}) {
  const handlers = {}
  let timeout
  const window = new EventTarget()
  window.setInterval = () => {}
  window.location = {
    pathname:path,
    replace:url => {window.destination=url},
    reload:() => {window.reloaded=true},
  }
  window.readConBuildVersion = currentVersion
  const document = {baseURI:'https://test.invalid'+path}
  const requests = []
  const sw = {
    controller:{},
    registerCalls:0,
    register:async function(){this.registerCalls++;return {addEventListener(){}}},
    addEventListener(type,fn){handlers[type]=fn},
  }
  const fetch = async (url, options={}) => {
    requests.push({url:String(url), options})
    const version = getRemoteVersion()
    return {ok:version !== null, json:async()=>({version})}
  }
  vm.runInNewContext(source('readcon_pwa'), {
    window, document, URL, fetch, navigator:{serviceWorker:sw},
    setTimeout(fn){timeout=fn},clearTimeout(){},
  })
  await tick()
  return {window,sw,handlers,requests,expire:()=>timeout()}
}

test('a timed-out lookup cannot replace the next download or trigger a stale update', async()=>{
  const {window,sw,handlers,expire}=await client()
  let release,updates=0
  sw.getRegistration=()=>new Promise(resolve=>release=resolve)
  const first=window.readConCheckForUpdates()
  expire()
  assert.equal(await first,'error')
  const installing={postMessage(){}}
  sw.getRegistration=async()=>({installing})
  assert.equal(await window.readConCheckForUpdates(),'downloading')
  handlers.message({source:installing,data:{type:'READCON_PROGRESS',completed:3,total:9}})
  release({update(){updates++}})
  await tick()
  assert.equal(window.readConUpdateProgress(),'3/9')
  assert.equal(updates,0)
})

test('a late update completion cannot start watching an obsolete worker', async()=>{
  const {window,sw,handlers,expire}=await client()
  let release
  const previous={update:()=>new Promise(resolve=>release=resolve)}
  sw.getRegistration=async()=>previous
  const first=window.readConCheckForUpdates()
  await tick()
  expire()
  assert.equal(await first,'error')
  const installing={postMessage(){}}
  sw.getRegistration=async()=>({installing})
  await window.readConCheckForUpdates()
  handlers.message({source:installing,data:{type:'READCON_PROGRESS',completed:5,total:8}})
  previous.installing={postMessage(){}}
  release()
  await tick()
  assert.equal(window.readConUpdateProgress(),'5/8')
})

test('the test app checks its published version without registering a service worker', async()=>{
  let remoteVersion = '1.0.2'
  const {window,sw,requests} = await client({
    path:'/ReadCon/app-teste/',
    currentVersion:'1.0.2',
    getRemoteVersion:()=>remoteVersion,
  })
  assert.equal(sw.registerCalls,0)
  assert.equal(await window.readConCheckForUpdates(),'current')
  remoteVersion = '1.0.3'
  assert.equal(await window.readConCheckForUpdates(),'available')
  assert.equal(await window.readConIsPwaUpdateAvailable(),true)
  assert.equal(await window.readConActivatePwaUpdate(),true)
  assert.equal(window.reloaded,true)
  assert.equal(sw.registerCalls,0)
  assert.ok(requests.every(({url,options}) =>
    new URL(url).pathname === '/ReadCon/app-teste/version.json' &&
    new URL(url).searchParams.has('check') && options.cache === 'no-store'
  ))
})

test('a tab opened during precaching receives progress beyond its initial status', async()=>{
  const handlers={},messages=[]
  let resume
  const scope='https://test.invalid/app/'
  const self={registration:{scope},location:{origin:new URL(scope).origin},
    addEventListener:(name,fn)=>handlers[name]=fn,clients:{matchAll:async()=>[]}}
  vm.runInNewContext(source('sw'),{
    self,URL,Request,caches:{open:async()=>({addAll:async()=>{},put:async()=>{}})},
    fetch:async path=>typeof path==='string'
      ? {ok:true,json:async()=>[{url:'large.js'}]}
      : new Promise(resolve=>resume=()=>resolve({ok:true})),
  })
  let pending
  handlers.install({waitUntil:p=>pending=p})
  await tick()
  const tab={id:'new',postMessage:msg=>messages.push(msg.completed)}
  const status=()=>handlers.message({data:{type:'READCON_STATUS'},source:tab})
  status()
  status()
  resume()
  await pending
  assert.deepEqual(messages,[0,0,1])
})
