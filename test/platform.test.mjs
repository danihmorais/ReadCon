import test from 'node:test'
import assert from 'node:assert/strict'
import {readFile} from 'node:fs/promises'
import {runInNewContext} from 'node:vm'
const source=(await readFile(new URL('../web/messages.js',import.meta.url),'utf8')) + await readFile(new URL('../web/platform.js',import.meta.url),'utf8')
function browser(extra={}){
  const storage=new Map(), messages=[], notices=[]
  let now=new Date(2026,1,10,9,59)
  const window={
    localStorage:{getItem:k=>storage.get(k),setItem:(k,v)=>storage.set(k,v)},
    document:{baseURI:'https://example.org/app/',addEventListener(){},getElementById(){},createElement:()=>({style:{},append(){},setAttribute(){}}),body:{append:box=>notices.push(box)}},
    Date:class extends Date {constructor(){super(now)}},
    Notification:{permission:'granted'},URL,
    navigator:{serviceWorker:{getRegistration:async()=>({active:true,showNotification:async(...args)=>messages.push(args)})}},
    setInterval(){},addEventListener(){},...extra
  }
  window.window=window
  runInNewContext(source,window)
  return {api:window.readconDevice,window,messages,notices,at:(...args)=>{now=new Date(...args)}}
}
test('lembrete local uma vez por dia, com tolerância e desativação',async()=>{
 const {api,at,messages}=browser()
 assert.equal(await api.reminder('25:00'),'error')
 await api.reminder('10:00')
 await api.tick()
 assert.equal(messages.length,0)
 at(2026,1,10,10,0)
 await Promise.all([api.tick(),api.tick()])
 assert.equal(messages.length,1)
 assert.equal(messages[0][1].tag,'readcon-study')
 at(2026,1,11,10,16)
 await api.tick()
 assert.equal(messages.length,1)
 at(2026,1,12,10,1)
 await api.tick()
 await api.reminder('')
 at(2026,1,13,10,1)
 await api.tick()
 assert.equal(messages.length,2)
})
test('sem autorização usa aviso na tela',async()=>{
 const {api,notices}=browser({Notification:undefined})
 await api.reminder('09:59')
 await api.tick()
 assert.equal(notices[0].id,'readcon-study')
})
test('vibração é opcional e tolera API indisponível',()=>{
 const pulses=[]
 const {api,window}=browser({navigator:{vibrate:n=>pulses.push(n)}})
 api.vibrate()
 api.write('haptics','off')
 api.vibrate()
 window.navigator.vibrate=()=>{throw Error()}
 api.vibrate()
 delete window.navigator.vibrate
 api.vibrate()
 assert.deepEqual(pulses,[25])
})
test('compartilha arquivo, não baixa ao cancelar e usa download sem suporte',async()=>{
 const {api,window}=browser({File})
 assert.equal(await api.share('A.csv','Q,A'),'download')
 let shared
 window.navigator={canShare:()=>true,share:({files})=>{shared=files[0]}}
 assert.equal(await api.share('A.csv','Q,A'),'sent')
 assert.equal(await shared.text(),'Q,A')
 window.navigator.share=()=>{throw new DOMException('Cancel','AbortError')}
 assert.equal(await api.share('A.csv','Q,A'),'cancel')
})
test('manifesto e fila aceitam somente APKG e CSV em ordem',async()=>{
 const manifest=JSON.parse(await readFile(new URL('../web/manifest.json',import.meta.url)))
 assert.deepEqual(Object.values(manifest.file_handlers[0].accept).flat(),['.apkg','.csv'])
 let consume
 const {api}=browser({launchQueue:{setConsumer:f=>consume=f}})
 const seen=[]
 api.consume(async(name,data)=>seen.push([name,data[0]]))
 const files=['a.csv','x.txt','b.APKG'].map(name=>({name,getFile:async()=>new File(['Q'],name)}))
 await consume({files})
 assert.deepEqual(seen,[['a.csv',81],['b.APKG',81]])
})
test('a segunda aba é avisada e a primeira continua sem aviso',()=>{
 const peers=[]
 class BroadcastChannel{
   constructor(){peers.push(this)}
   postMessage(data){for(const peer of peers)if(peer!==this)peer.onmessage({data})}
 }
 const first=browser({BroadcastChannel})
 const second=browser({BroadcastChannel})
 const third=browser({BroadcastChannel})
 assert.equal(first.notices.length,0)
 assert.equal(second.notices[0].id,'readcon-tabs')
 assert.equal(third.notices.length,1)
})
test('sem notificações uma aba oculta deixa o lembrete para a visível',async()=>{
 const {api,window,notices}=browser({Notification:undefined})
 window.document.hidden=true
 await api.reminder('09:59')
 await api.tick()
 assert.equal(notices.length,0)
 window.document.hidden=false
 await api.tick()
 assert.equal(notices.length,1)
})
test('convite somente no primeiro resumo elegível, inclusive após reabrir',()=>{
 const {api,window}=browser()
 for(let i=1;i<=9;i++) assert.equal(api.recordReview(true),false)
 assert.equal(api.recordReview(false),false)
 assert.equal(api.recordReview(true),true)
 const reopened=browser({localStorage:window.localStorage})
 assert.equal(reopened.api.recordReview(true),false)
})
test('armazenamento bloqueado não interrompe a revisão',async()=>{
 const {api}=browser({localStorage:null})
 assert.equal(api.recordReview(true),false)
 assert.equal(await api.reminder('10:00'),'error')
 api.vibrate()
})

test('Anki abre documentos por padrão e permite cancelar e repetir com APKG e ZIP', async () => {
  let current, file
  const {api} = browser({document: {
    addEventListener() {},
    body: {append(input) { current = input }},
    createElement(tag) {
      assert.equal(tag, 'input')
      return {
        style: {},
        click() {
          assert.equal(current, this)
          assert.match(this.style.cssText, /opacity:0/)
          assert.equal(this.type, 'file')
          assert.equal(this.accept, '.apkg,.zip,application/zip,application/octet-stream')
          this.files = [file]
          if (file) this.onchange()
          else this.oncancel()
        },
        remove() { current = null }
      }
    }
  }})
  const cancelled = api.pickAnkiBytes()
  assert.ok(current)
  assert.equal(await cancelled, null)
  assert.equal(current, null)
  for (const name of ['cartões.apkg', 'cartões.apkg', 'cartões.APKG']) {
    file = new File([name], name, {type: 'application/octet-stream'})
    assert.deepEqual([...await api.pickAnkiBytes()], [...new TextEncoder().encode(name)])
    assert.equal(current, null)
  }
  file = new File(['PK'], 'TJSP.zip', {type: 'application/zip'})
  assert.deepEqual([...await api.pickAnkiBytes()], [80, 75])
  assert.equal(current, null)
})

test('a tolerância cruza a meia-noite sem consumir o lembrete da noite seguinte', async () => {
  const {api, at, messages} = browser()
  at(2026, 11, 31, 23, 50)
  await api.reminder('23:55')
  at(2027, 0, 1, 0, 9)
  await api.tick()
  await api.tick()
  assert.equal(messages.length, 1)
  at(2027, 0, 1, 23, 55)
  await api.tick()
  assert.equal(messages.length, 2)
  at(2027, 0, 2, 0, 1)
  await api.tick()
  assert.equal(messages.length, 2)
  at(2027, 0, 3, 0, 10)
  await api.tick()
  assert.equal(messages.length, 2)
})

test('falha de notificação em segundo plano preserva o aviso para a aba visível', async () => {
  const {api, window, notices} = browser()
  window.navigator.serviceWorker.getRegistration = async () => {
    throw new Error('service worker unavailable')
  }
  window.document.hidden = true
  await api.reminder('09:59')
  await api.tick()
  assert.equal(notices.length, 0)
  window.document.hidden = false
  await api.tick()
  await api.tick()
  assert.equal(notices.length, 1)
})

test('um novo lembrete perto da meia-noite não dispara retroativamente', async () => {
  const {api, at, messages} = browser()
  at(2027, 0, 1, 0, 2)
  await api.reminder('23:55')
  await api.tick()
  assert.equal(messages.length, 0)
})

test('lembrete respeita os dias da semana escolhidos', async () => {
  const {api,at,messages}=browser()
  api.write('reminderDays','3')
  await api.reminder('09:59')
  await api.tick()
  assert.equal(messages.length,0)
  at(2026,1,11,9,59)
  await api.tick()
  assert.equal(messages.length,1)
})

test('voz retoma na palavra atual a 150%, ignora eventos antigos e recupera uma trava',async () => {
  const spoken = []
  let watchdog
  const {api}=browser({
    SpeechSynthesisUtterance:class { constructor(text) {this.text=text} },
    speechSynthesis:{speak: voice=>spoken.push(voice),cancel(){},pause(){throw Error()},resume(){}},
    setTimeout: fn => {watchdog=fn},clearTimeout(){},
  })
  const task=api.narrate('Um novo trecho','pt-BR')
  spoken[0].onboundary({charIndex:3})
  api.controlVoice('rate',1.5)
  spoken[0].onend()
  assert.equal(spoken[1].text,'novo trecho')
  assert.equal(spoken[1].rate,1.5)
  api.controlVoice('pause')
  api.controlVoice('resume')
  assert.equal(spoken[2].text,'novo trecho')
  watchdog()
  assert.equal(spoken.length,4)
  spoken[3].onend()
  await task
  const stopped=api.narrate('Outro texto','pt-BR')
  api.controlVoice('stop')
  await stopped
})

test('voz sem eventos de palavra mantém a fala original e muda a taxa no próximo trecho', async () => {
  const spoken = [], actions = []
  const {api} = browser({
    SpeechSynthesisUtterance: class { constructor(text) { this.text = text } },
    speechSynthesis: {
      speak: u => spoken.push(u), cancel: () => actions.push('cancel'),
      pause: () => actions.push('pause'), resume: () => actions.push('resume'),
    },
    setTimeout, clearTimeout,
  })
  const first = api.narrate('um dois três', 'pt-BR')
  api.controlVoice('pause')
  api.controlVoice('resume')
  api.controlVoice('rate', 1.2)
  assert.deepEqual(actions, ['pause', 'resume'])
  assert.equal(spoken.length, 1)
  spoken[0].onend()
  await first
  const next = api.narrate('quatro', 'pt-BR')
  assert.equal(spoken[1].rate, 1.2)
  api.controlVoice('pause')
  api.controlVoice('stop')
  await next
  assert.deepEqual(actions.slice(-3), ['pause', 'cancel', 'resume'])
})

test('Android sem eventos de posição continua na palavra seguinte mesmo após duas pausas', async () => {
  const spoken = []
  const {api} = browser({
    navigator: {userAgent: 'Android'},
    SpeechSynthesisUtterance: class { constructor(text) { this.text = text } },
    speechSynthesis: {speak: u => spoken.push(u), cancel(){}, pause(){}, resume(){}},
    setTimeout, clearTimeout,
  })
  const done = api.narrate('um dois três quatro', 'pt-BR')
  spoken[0].onend()
  api.controlVoice('pause')
  spoken[1].onend()
  assert.equal(spoken.length, 2)
  api.controlVoice('resume')
  spoken[0].onend()
  api.controlVoice('pause')
  api.controlVoice('resume')
  spoken[2].onend()
  spoken[3].onend()
  await done
  assert.deepEqual(spoken.map(x => x.text.trim()), ['um', 'dois', 'três', 'quatro'])
})

test('pausa nativa mantém a mesma fala mesmo quando há eventos de palavra', async () => {
  const spoken = [], actions = []
  const {api} = browser({
    SpeechSynthesisUtterance: class { constructor(text) { this.text = text } },
    speechSynthesis: {
      speak: u => spoken.push(u), cancel: () => actions.push('cancel'),
      pause: () => actions.push('pause'), resume: () => actions.push('resume'),
    },
    setTimeout, clearTimeout,
  })
  const done = api.narrate('um dois três', 'pt-BR')
  spoken[0].onboundary({charIndex: 3})
  api.controlVoice('pause')
  api.controlVoice('resume')
  assert.deepEqual(actions, ['pause', 'resume'])
  assert.equal(spoken.length, 1)
  spoken[0].onend()
  await done
})

test('native pause followed by end restarts at the last boundary at the new rate', async () => {
  for (const ended of [true, false]) {
    const spoken = []
    const {api} = browser({
      SpeechSynthesisUtterance: class { constructor(text) { this.text = text } },
      speechSynthesis: {speak: u => spoken.push(u), cancel(){}, pause(){}, resume(){}},
      setTimeout, clearTimeout,
    })
    const done = api.narrate('um dois três', 'pt-BR')
    spoken[0].onboundary({charIndex:8})
    api.controlVoice('pause')
    if (ended) spoken[0].onend()
    api.controlVoice('rate', 1.5)
    api.controlVoice('resume')
    assert.equal(spoken[1].text, 'três')
    assert.equal(spoken[1].rate, 1.5)
    spoken[1].onend()
    await done
  }
})

test('local reminders follow the device language after switching', async () => {
  const {api,at,messages} = browser()
  api.write('language','en')
  await api.reminder('10:00')
  at(2026,1,10,10,0)
  await api.tick()
  assert.equal(messages[0][1].body,'Time to review your cards.')
  api.write('language','pt')
  at(2026,1,11,10,0)
  await api.tick()
  assert.equal(messages[1][1].body,'Hora de revisar seus cartões.')
})

test('leitor usa a voz local escolhida e tolera sua remoção', async () => {
  const voice = { name: 'Maria', lang: 'pt-PT', localService: true }
  const voices = [voice]
  const spoken = []
  const {api} = browser({
    SpeechSynthesisUtterance: class { constructor(text) { this.text = text } },
    speechSynthesis: { getVoices: () => voices, speak: u => spoken.push(u), cancel(){}, pause(){}, resume(){} },
    setTimeout(){}, clearTimeout(){},
  })
  api.write('readerVoice', JSON.stringify([voice.name, voice.lang]))
  const first = api.narrate('Texto', 'pt-BR')
  assert.equal(spoken[0].voice, voice)
  assert.equal(spoken[0].lang, 'pt-PT')
  spoken[0].onend()
  await first
  voices.pop()
  const second = api.narrate('Outro', 'pt-BR')
  assert.equal(spoken[1].voice, undefined)
  assert.equal(spoken[1].lang, 'pt-BR')
  spoken[1].onend()
  await second
})
test('permissão manual é imediata, sem alterar lembretes ou repetir a solicitação',async()=>{
  let calls=0
  const notification={permission:'default',requestPermission(){
    calls++
    return Promise.resolve(this.permission='granted')
  }}
  const {api}=browser({Notification:notification})
  assert.equal(api.permission(),'default')
  assert.equal(calls,0)
  const pending=api.requestNotifications()
  assert.equal(calls,1)
  assert.equal(await pending,'granted')
  assert.equal(await api.requestNotifications(),'granted')
  notification.permission='denied'
  assert.equal(await api.requestNotifications(),'denied')
  assert.equal(calls,1)
  assert.equal(api.read('reminder'),'')
  assert.equal(await browser({Notification:undefined}).api.requestNotifications(),'unsupported')
})

test('the reader requests landscape and releases the lock on exit', async () => {
  const calls = []
  const {api} = browser({screen: {orientation: {
    lock: async mode => calls.push(mode),
    unlock: () => calls.push('unlock')
  }}})
  await api.landscape(true)
  await api.landscape(false)
  assert.deepEqual(calls, ['landscape', 'unlock'])
  await browser().api.landscape(true)
})

test('changing language keeps the manifest in the same installation scope', () => {
  const {api, window} = browser()
  const base = 'https://example.org/ReadCon/app-teste/'
  const link = {href: base + 'manifest.json'}
  window.document.documentElement = {}
  window.document.querySelector = () => link
  api.write('language', 'en')
  assert.equal(link.href, base + 'manifest.en.json')
  api.write('language', 'pt')
  assert.equal(link.href, base + 'manifest.json')
})

test('successive Android words each recover from a transient interruption', async () => {
  const spoken = []
  const {api} = browser({
    SpeechSynthesisUtterance: class { constructor(text) {this.text = text} },
    speechSynthesis: {speak: v => spoken.push(v), cancel() {}},
    setTimeout, clearTimeout,
  })
  const task = api.narrate('primeira segunda', 'pt-BR')
  const result = task.catch(error => error.message)
  spoken[0].onerror({error:'interrupted'})
  spoken[1].onend()
  spoken[2].onerror({error:'synthesis-failed'})
  spoken[3]?.onend()
  assert.equal(await result, undefined)
  assert.deepEqual(spoken.map(u => u.text.trim()), ['primeira','primeira','segunda','segunda'])
})

test('a broken speech engine cannot leave stop or the next narration pending', async () => {
  const spoken = []
  const {api} = browser({
    SpeechSynthesisUtterance: class { constructor(text) {this.text = text} },
    speechSynthesis: {speak: v => spoken.push(v), cancel() {throw Error('engine disconnected')}},
    setTimeout, clearTimeout,
  })
  const pending = api.narrate('anterior', 'pt-BR')
  api.controlVoice('stop')
  await pending
  const current = api.narrate('seguinte', 'pt-BR')
  spoken[0].onend()
  spoken[1].onend()
  await current
})

test('reader releases a pending landscape lock after leaving the reader', async () => {
  let locked = false, finish
  const {api} = browser({screen:{orientation:{
    lock: () => new Promise(resolve => { finish = () => { locked = true; resolve() } }),
    unlock: () => { locked = false }
  }}})
  const opening = api.landscape(true)
  await api.landscape(false)
  finish()
  await opening
  assert.equal(locked, false)
})
