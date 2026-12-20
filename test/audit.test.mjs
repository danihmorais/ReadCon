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

test('pen cancellation restores opacity and blur resets contact',()=>{
  const events={},tip={style:{}}
  const model={type:'brush', opacity:.45, isLocked:()=>false,getNearestPoint:()=>[5,5]}
  const board={
    getBoundingClientRect:()=>({left:0,top:0,width:200,height:200}),
    gfx:{viewport:{zoom:1,toModelCoord:()=>[5,5]},layer:{canvasElements:[model]}},
  }
  vm.runInNewContext(source('tool/notebook/pen.js').replace('export function','function')+
    '\ninstallPen(()=>board,true)',{
    window:{addEventListener(k,v){events[k]=v}},document:{querySelector:()=>tip},
    board,clearTimeout,setTimeout,
  })
  const pen=(type,pressure=0)=>events[type]({type,pointerType:'pen',button:-1,
    buttons:1,pressure,clientX:5,clientY:5,stopImmediatePropagation(){}})
  pen('pointermove')
  assert.equal(model.opacity,.25)
  pen('pointercancel')
  assert.equal(model.opacity,.45)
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
    MediaRecorder:class {start(){}},t:s=>s,
  }
  vm.runInNewContext(editor.slice(editor.indexOf('let recording,'),editor.indexOf('let penColor')),context)
  const button={isConnected:true}
  await Promise.all([context.audio(button),context.audio(button)])
  assert.equal(opened,1)
})
