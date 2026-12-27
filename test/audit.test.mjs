import test from 'node:test'
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import vm from 'node:vm'

const source = file => readFileSync(new URL('../'+file, import.meta.url), 'utf8')

test('PWA retries a stalled check and reloads only after first control', async () => {
  const events = {}
  let timeout, reloads = 0
  const reg = {addEventListener(){}, waiting: {postMessage(){}}}
  const sw = {
    register: async () => reg, getRegistration: async () => undefined,
    ready: new Promise(()=>{}), addEventListener(k,v){events[k]=v},
  }
  const window = {setInterval(){},addEventListener(){}}
  vm.runInNewContext(source('web/readcon_pwa.js'), {
    window, navigator:{serviceWorker:sw}, location:{reload(){reloads++}},
    setTimeout(fn){timeout=fn},clearTimeout(){},
  })
  const pending = window.readConCheckForUpdates()
  await new Promise(resolve=>setImmediate(resolve))
  timeout()
  assert.equal(await pending, 'error')
  sw.controller={}
  events.controllerchange()
  assert.equal(reloads, 0)
  sw.getRegistration=async()=>reg
  assert.equal(await window.readConCheckForUpdates(), 'available')
  assert.equal(await window.readConActivatePwaUpdate(),true)
  events.controllerchange()
  events.controllerchange()
  assert.equal(reloads,1)
})

function penPaper(node,eraseInk) {
  return {
    layer:{isConnected:true, children:[node],
      getBoundingClientRect:()=>({left:0,top:0,width:200,height:200})},
    marks:new Map([['line',{kind:'brush',points:[[0,0],[10,10]],width:2}]]),
    eraseInk,
  }
}

test('pen cancellation restores opacity and blur resets contact',()=>{
  const events={},tip={style:{}}
  const model={style:{opacity:'0.45'},dataset:{mark:'line'}}
  const paper=penPaper(model,()=>assert.fail('unexpected erasure'))
  vm.runInNewContext(source('tool/notebook/pen.js').replace('export function','function')+
    '\ninstallPen(paper,true)',{
    window:{addEventListener(k,v){events[k]=v}},document:{querySelector:()=>tip},paper,
  })
  const pen=(type,pressure=0)=>events[type]({type,pointerType:'pen',button:-1,
    buttons:1,pressure,clientX:5,clientY:5,stopImmediatePropagation(){}})
  pen('pointermove')
  assert.equal(model.style.opacity,'0.45')
  pen('pointerdown',.5)
  assert.equal(model.style.opacity,'0.25')
  pen('pointercancel')
  assert.equal(model.style.opacity,'0.45')
  pen('pointermove',.5)
  events.blur()
  pen('pointermove')
  assert.equal(tip.hidden,false)
  pen('pointercancel')
})

test('rapid microphone requests start only one recorder',async()=>{
  const editor=source('tool/notebook/editor.js')
  let opened=0
  const context={
    navigator:{mediaDevices:{async getUserMedia(){opened++;return {}}}},
    MediaRecorder:class {start(){}},t:s=>s,notify(){},
  }
  vm.runInNewContext(editor.slice(editor.indexOf('let recording,'),editor.indexOf('const stroke =')),context)
  const button={isConnected:true}
  await Promise.all([context.audio(button),context.audio(button)])
  assert.equal(opened,1)
})

test('hover alone and focus loss never commit an erasure',()=>{
  const events={}, timers=[]
  let deleted=0
  const brush={style:{opacity:'1'},dataset:{mark:'line'}}
  const paper=penPaper(brush,ids=>{deleted+=ids.length})
  vm.runInNewContext(source('tool/notebook/pen.js').replace('export function','function')+
    '\ninstallPen(paper,true)',{
    window:{addEventListener(k,v){events[k]=v}},document:{querySelector:()=>({style:{}})},
    paper,clearTimeout(){},setTimeout(fn){timers.push(fn)},
  })
  const pen=(type,pressure=0)=>events[type]({type,pointerType:'pen',button:-1,buttons:1,
    pressure,clientX:1,clientY:1,stopImmediatePropagation(){}})
  pen('pointermove')
  timers.forEach(fn=>fn())
  assert.equal(deleted,0)
  events.blur()
  assert.equal(brush.style.opacity,'1')
  assert.equal(deleted,0)
  pen('pointermove')
  pen('pointerup')
  assert.equal(deleted,0)
  pen('pointermove')
  pen('pointerdown',.5)
  pen('pointerup')
  assert.equal(deleted,1)
})

test('audio stays busy until the attachment has been saved',async()=>{
  const editor=source('tool/notebook/editor.js')
  const steps=[]
  let release,rec
  const context={
    navigator:{mediaDevices:{async getUserMedia(){return {getTracks:()=>[]}}}},
    MediaRecorder:class {start(){rec=this} stop(){queueMicrotask(()=>this.onstop())}},
    Blob,t:s=>s,notify:v=>steps.push(v.audioBusy),save:()=>steps.push('saved'),
    place(flavour,props,at){
      assert.equal(flavour,'affine:attachment')
      assert.equal(props.sourceId,'id')
      assert.equal(at.offset,3)
      steps.push('block')
    },
    doc:{blobSync:{set:()=>new Promise(resolve=>release=resolve)}},
  }
  vm.runInNewContext(editor.slice(editor.indexOf('let recording,'),editor.indexOf('const stroke =')),context)
  const button={isConnected:true}
  await context.audio(button,{id:'paragraph',offset:3})
  rec.ondataavailable({data:'audio'})
  const stopping=context.audio(button)
  await new Promise(resolve=>setImmediate(resolve))
  assert.deepEqual(steps,[true])
  release('id')
  await stopping
  assert.deepEqual(steps,[true,'block','saved',false])
})

test('worker isolates installations, keeps the shell and tolerates quota failure',async()=>{
  const handlers={}, stores=new Map()
  const scope='https://test.invalid/app/'
  let offline=false, full=false
  const self={registration:{scope},location:{origin:new URL(scope).origin},
    addEventListener:(k,v)=>handlers[k]=v,clients:{claim(){}}}
  const caches={
    keys:async()=>[...stores.keys()],delete:async k=>stores.delete(k),
    async open(name){
      if(!stores.has(name)) stores.set(name,new Map())
      const data=stores.get(name)
      return {match:async k=>data.get(k.url??k),put:async(k,r)=>{
        if(full) throw Error('quota')
        data.set(k.url??k,r)
      }}
    },
  }
  const fetch=async r=>{
    if(offline)throw Error('offline')
    const response={type:'basic',ok:true,url:r.url,clone:()=>response}
    return response
  }
  vm.runInNewContext(source('web/sw.js'),{self,caches,fetch,URL,Response})
  function get(path,mode='navigate'){
    let pending
    handlers.fetch({request:{url:scope+path,method:'GET',mode},respondWith:p=>pending=p})
    return pending
  }
  await get('')
  await get('manifest.json')
  offline=true
  assert.equal((await get('')).url,scope)
  offline=false
  full=true
  assert.equal((await get('new.js','cors')).url,scope+'new.js')
  assert.equal((await get('index.html')).url,scope)
  const other='readcon-pwa-'+encodeURIComponent(scope+'other/')+':old'
  const old='readcon-pwa-'+encodeURIComponent(scope)+':old'
  await caches.open(other)
  await caches.open(old)
  let pending
  handlers.activate({waitUntil:p=>pending=p})
  await pending
  assert.ok(stores.has(other))
  assert.ok(!stores.has(old))
})
