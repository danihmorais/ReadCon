import test from 'node:test'
import assert from 'node:assert/strict'
import vm from 'node:vm'
import {readFileSync} from 'node:fs'

const source = file => readFileSync(new URL('../tool/notebook/'+file+'.js', import.meta.url), 'utf8')

function paper(label = '', width = 2) {
  const element = () => ({
    isConnected:true, children:[], style:{}, dataset:{}, classList:{toggle(){}},
    get firstChild(){ return this.children[0] ?? null },
    get nextSibling(){ return this.parent.children[this.parent.children.indexOf(this)+1] ?? null },
    append(child){ this.insertBefore(child,null) },
    insertBefore(child,next){
      child.remove()
      child.parent=this
      this.children.splice(next ? this.children.indexOf(next) : this.children.length,0,child)
    },
    replaceWith(child){ this.parent.insertBefore(child,this); this.remove() },
    removeAttribute(){},
    remove(){
      if (this.parent) this.parent.children.splice(this.parent.children.indexOf(this),1)
      this.parent=null
    },
    querySelectorAll(){return []},
    replaceChildren(){this.children=[]},
    setPointerCapture(){}, setAttribute(){}, addEventListener(){},
    getBoundingClientRect(){return {left:0,top:0,width:400,height:400}},
  })
  const viewport = element()
  const marks = new Map()
  marks.observe = callback => {marks.draw = callback}
  const doc = {
    history:{addToScope(){}}, captureSync(){},
    spaceDoc:{getMap:key => key==='paper-marks' ? marks : {observe(){}}},
    transact(fn){fn();marks.draw()},
  }
  const observer = class {observe(){}}
  const frames = new Map()
  let sequence=0
  const context = {
    requestAnimationFrame(fn){ frames.set(++sequence,fn); return sequence },
    cancelAnimationFrame(id){ frames.delete(id) },
    doc, ResizeObserver:observer, MutationObserver:observer,
    window:{getSelection(){}, prompt:()=>Array.isArray(label) ? label.shift() : label}, crypto,
    document:{createElementNS:element, querySelector:()=>viewport, elementFromPoint:()=>({closest:()=>viewport.children[0].children.findLast(g=>g.dataset.mark)})},
  }
  const api = vm.runInNewContext(source('paper').replace('export function','function')+
    '\npaperTools(doc,()=>({width:'+width+'}),s=>s)',context)
  api.mount()
  const send = (type,x,y,pointerId=1) => api.layer['on'+type]({
    pointerId, clientX:x, clientY:y,isPrimary:true,preventDefault(){},stopPropagation(){},
  })
  const drag = (tool,points) => {
    api.select(tool)
    points.forEach(([x,y],i)=>send(i===0?'pointerdown':i===points.length-1?'pointerup':'pointermove',x,y))
  }
  return {api,marks,send,drag,frames}
}

test('paper erases crossings including the release and ignores a second pointer cancellation',()=>{
  const {api,marks,send,drag}=paper()
  api.select('brush')
  send('pointerdown',50,0)
  send('pointercancel',0,0,2)
  send('lostpointercapture',0,0,2)
  send('pointerup',50,100)
  assert.equal(marks.size,1)
  drag('eraser',[[10,50],[90,50]])
  assert.equal(marks.size,0)
  drag('brush',[[50,0],[50,100]])
  drag('eraser',[[10,50],[50,50]])
  assert.equal(marks.size,0)
})

test('lasso uses rendered paths, resets opacity and clamps the whole selection',()=>{
  const {api,marks,drag}=paper()
  drag('ellipse',[[100,100],[300,300]])
  drag('connector',[[10,100],[350,100]])
  drag('lasso',[[95,95],[108,95],[108,108],[95,108]])
  const [ellipse,line]=api.layer.children
  assert.equal(ellipse.style.opacity,'')
  assert.equal(line.style.opacity,'.6')
  api.select('text')
  assert.equal(line.style.opacity,'')
  drag('lasso',[[0,0],[390,0],[390,390],[0,390]])
  drag('default',[[100,100],[-100,-100]])
  const [a,b]=marks.values()
  assert.equal(a.points[0][0],91)
  assert.equal(b.points[0][0],1)
  assert.equal(a.points[0][1],1)
})

test('pen keeps erasing during contact following a pressed hover',()=>{
  const handlers={}, erased=[]
  const mark={dataset:{mark:'id'},style:{}}
  const paper={
    marks:new Map([['id',{kind:'brush',width:2,points:[[50,0],[50,100]]}]]),
    layer:{isConnected:true,children:[mark],getBoundingClientRect:()=>({left:0,top:0,width:100,height:100})},
    eraseInk:ids=>erased.push(...ids),
  }
  vm.runInNewContext(source('pen').replace('export function','function')+'\ninstallPen(paper,true)',{
    window:{addEventListener(k,v){handlers[k]=v}},document:{querySelector:()=>({style:{}})},paper,
  })
  const send=(type,x,pressure)=>handlers[type]({type,pointerType:'pen',buttons:1,button:-1,
    clientX:x,clientY:50,pressure,stopImmediatePropagation(){}})
  send('pointermove',10,0)
  send('pointerdown',10,.5)
  send('pointermove',90,.5)
  send('pointerup',90,0)
  assert.deepEqual(erased,['id'])
})

test('editor applies a uniform format across blocks and indexes current labels',()=>{
  const js=source('editor')
  const applied=[]
  const blocks=[true,false].map(bold=>({inlineEditor:{
    getInlineRange:()=>({length:3}),getFormat:()=>({bold}),formatText:(_,v)=>applied.push(v.bold),
  }}))
  const ctx={editor:{querySelectorAll:()=>blocks}}
  vm.runInNewContext(js.slice(js.indexOf('function format(key)'),js.indexOf('let recording,'))+
    js.slice(js.indexOf('function indexText'),js.indexOf('window.readconStart')),ctx)
  ctx.format('bold')
  assert.deepEqual(applied,[true,true])
  const marks=new Map([['id',{label:'Ramo'}]])
  const doc={root:{children:[{text:'Corpo',children:[]}]},spaceDoc:{getMap:()=>marks}}
  assert.equal(ctx.indexText(doc),'Corpo\nRamo')
  marks.clear()
  assert.equal(ctx.indexText(doc),'Corpo')
})

test('empty recordings are rejected before storage and release the recorder',async()=>{
  let recording, message, opens=0
  const js=source('editor')
  const context={
    navigator:{mediaDevices:{async getUserMedia(){opens++;return {getTracks:()=>[]}}}},
    MediaRecorder:class {start(){recording=this} stop(){queueMicrotask(()=>this.onstop())}},
    Blob,t:key=>JSON.parse(readFileSync(new URL('../lib/l10n/app_pt.arb',import.meta.url)))[key],notify(){},notice:v=>message=v,console:{error(){}},
    doc:{blobSync:{set:()=>assert.fail('empty attachment')}},
  }
  vm.runInNewContext(js.slice(js.indexOf('let recording,'),js.indexOf('const stroke =')),context)
  const button={isConnected:true}
  await context.audio(button)
  recording.ondataavailable({data:new Blob([])})
  await context.audio(button)
  assert.match(message,/Falha/)
  assert.equal(button.disabled,false)
  await context.audio(button)
  assert.equal(opens,2)
})

test('switching tools cancels a pending stroke instead of committing the wrong gesture',()=>{
  const {api,marks,send,frames}=paper()
  api.select('brush')
  send('pointerdown',30,40)
  send('pointermove',70,80)
  assert.equal(frames.size,1)
  api.select('text')
  assert.equal(frames.size,0)
  send('pointerup',90,100)
  assert.equal(marks.size,0)
  assert.equal(api.layer.children.length,0)
})

test('pen includes the release segment, ignores other pens and clips scrolled paper',()=>{
  const handlers={}, erased=[]
  const mark={dataset:{mark:'id'},style:{}}
  const paper={
    marks:new Map([['id',{kind:'brush',width:2,points:[[50,0],[50,200]]}]]),
    layer:{isConnected:true,children:[mark],
      parentElement:{getBoundingClientRect:()=>({left:0,top:40,width:100,height:100})},
      getBoundingClientRect:()=>({left:0,top:-60,width:100,height:200})},
    eraseInk:ids=>erased.push(...ids),
  }
  vm.runInNewContext(source('pen').replace('export function','function')+'\ninstallPen(paper,true)',{
    window:{addEventListener(k,v){handlers[k]=v}},document:{querySelector:()=>({style:{}})},paper,
  })
  const send=(type,x,y,pointerId=1)=>handlers[type]({type,pointerId,pointerType:'pen',
    buttons:type==='pointerup'?0:2,button:-1,clientX:x,clientY:y,pressure:type==='pointermove' ? .5 : 0,stopImmediatePropagation(){}})
  send('pointermove',50,20)
  send('pointerup',50,20)
  assert.deepEqual(erased,[])
  send('pointermove',10,70)
  send('pointercancel',50,70,2)
  send('pointerup',90,70)
  assert.deepEqual(erased,['id'])
})

test('a selection tap or a drag back to the start leaves undo untouched',()=>{
  const {api,marks,drag}=paper()
  drag('brush',[[30,40],[70,80]])
  const original=[...marks.values()][0]
  drag('default',[[30,40],[30,40]])
  assert.equal([...marks.values()][0],original)
  drag('default',[[30,40],[90,80],[30,40]])
  assert.equal([...marks.values()][0],original)
  assert.equal(api.layer.children[0].style.opacity,'.6')
})

test('selection stays visible after moving and cancelling a second drag',()=>{
  const {api,send,drag}=paper()
  drag('brush',[[30,40],[70,80]])
  drag('default',[[30,40],[40,50]])
  assert.equal(api.layer.children[0].style.opacity,'.6')
  send('pointerdown',40,50)
  send('pointermove',80,100)
  send('pointercancel',80,100)
  assert.equal(api.layer.children[0].style.opacity,'.6')
})

test('existing ink remains scrollable when the viewport shrinks and releases space on erase',()=>{
  const {api,drag}=paper()
  drag('brush',[[100,120],[380,350],[200,90]])
  assert.equal(api.layer.style.minWidth,'381px')
  assert.equal(api.layer.style.minHeight,'351px')
  drag('eraser',[[100,120],[105,125]])
  assert.equal(api.layer.style.minWidth,'')
  assert.equal(api.layer.style.minHeight,'')
})

test('tapping without dragging does not store an invisible ellipse',()=>{
  const {marks,drag}=paper()
  drag('ellipse',[[50,30],[50,30]])
  drag('ellipse',[[50,30],[80,30]])
  assert.equal(marks.size,0)
  drag('brush',[[50,30],[50,30]])
  assert.equal(marks.size,1)
})

test('pressing the pen button mid-stroke does not draw a line to the release point',()=>{
  const {api,marks,send,drag}=paper()
  const handlers={}
  vm.runInNewContext(source('pen').replace('export function','function')+'\ninstallPen(api,true)',{
    window:{addEventListener(k,v){handlers[k]=v}},document:{querySelector:()=>({style:{}})},api,
  })
  drag('brush',[[100,20],[100,80]])
  send('pointerdown',20,50)
  send('pointermove',30,50)
  for (const type of ['pointermove','pointerup']) {
    const up=type==='pointerup'
    handlers[type]({type,pointerId:1,pointerType:'pen',buttons:up?0:3,button:up?0:2,
      clientX:up?140:60,clientY:50,pressure:up?0:.5,stopImmediatePropagation(){}})
  }
  send('pointerup',140,50)
  assert.equal(marks.size,0)
  drag('brush',[[70,80],[100,80]])
  assert.equal(marks.size,1)
})

test('a pen detour across the toolbar keeps previous hits without erasing a shortcut line',()=>{
  const handlers={}, erased=[]
  const marks=new Map([20,100,180].map(x=>[String(x),{kind:'brush',width:2,points:[[x,30],[x,80]]}]))
  const paper={
    marks,eraseInk:ids=>erased.push(...ids),
    layer:{isConnected:true,children:[...marks.keys()].map(mark=>({dataset:{mark},style:{}})),
      getBoundingClientRect:()=>({left:0,top:40,width:200,height:200})},
  }
  const tip={style:{}}
  vm.runInNewContext(source('pen').replace('export function','function')+'\ninstallPen(paper,true)',{
    window:{addEventListener(k,v){handlers[k]=v}},document:{querySelector:()=>tip},paper,
  })
  const send=(x,y,type='pointermove')=>handlers[type]({type,pointerId:1,pointerType:'pen',
    buttons:type==='pointerup'?0:2,pressure:type==='pointermove' ? .5 : 0,button:-1,clientX:x,clientY:y,stopImmediatePropagation(){}})
  send(20,90)
  send(20,20)
  assert.equal(tip.hidden,true)
  send(180,20)
  send(180,90)
  send(180,90,'pointerup')
  assert.deepEqual(erased,['20','180'])
})

test('compatibility mouse moves with both buttons do not commit pen erasure before cancel',()=>{
  const handlers={}, erased=[]
  const mark={dataset:{mark:'id'},style:{opacity:'.6'}}
  const paper={
    marks:new Map([['id',{kind:'brush',width:2,points:[[20,10],[20,90]]}]]),
    layer:{isConnected:true,children:[mark],getBoundingClientRect:()=>({left:0,top:0,width:100,height:100})},
    eraseInk:ids=>erased.push(...ids),
  }
  vm.runInNewContext(source('pen').replace('export function','function')+'\ninstallPen(paper,true)',{
    window:{addEventListener(k,v){handlers[k]=v}},document:{querySelector:()=>({style:{}})},paper,
  })
  for(const type of ['pointermove','mousemove','pointercancel'])
    handlers[type]({type,pointerId:1,pointerType:'pen',buttons:3,pressure:.4,button:-1,
      clientX:20,clientY:50,stopImmediatePropagation(){}})
  assert.deepEqual(erased,[])
  assert.equal(mark.style.opacity,'.6')
})

test('hover and compatibility mouse events cannot erase or connect to first contact',()=>{
  const handlers={}, erased=[]
  const marks=new Map([20,100,180].map(x=>[String(x),{kind:'brush',width:2,points:[[x,30],[x,80]]}]))
  const paper={
    marks,eraseInk:ids=>erased.push(...ids),
    layer:{isConnected:true,children:[...marks.keys()].map(mark=>({dataset:{mark},style:{}})),
      getBoundingClientRect:()=>({left:0,top:0,width:200,height:200})},
  }
  const tip={style:{}}
  vm.runInNewContext(source('pen').replace('export function','function')+'\ninstallPen(paper,true)',{
    window:{addEventListener(k,v){handlers[k]=v}},document:{querySelector:()=>tip},paper,
  })
  const send=(type,x,pressure=0)=>handlers[type]({type,pointerId:1,pointerType:'pen',
    buttons:type==='pointerup'?0:1,pressure,button:-1,clientX:x,clientY:50,stopImmediatePropagation(){}})
  send('pointerrawupdate',20)
  send('mousemove',20)
  assert.equal(tip.style.left,'20px')
  send('pointerdown',180,.4)
  send('pointerup',180)
  assert.deepEqual(erased,['180'])
})

test('wrapped notes and map centers can be erased on the last line', () => {
  for (const tool of ['sticky-blue', 'map']) {
    const {api, marks, drag} = paper('W'.repeat(100))
    drag(tool, [[110,180],[110,180]])
    assert.equal(marks.size, 1)
    const group = api.layer.children.find(g => g.dataset.mark)
    assert.ok(group.children.length > 9)
    drag('eraser', [[110,245],[111,245]])
    assert.equal(marks.size, 0)
  }
})

test('compatibility mouse events cannot erase a different stroke during pen contact',()=>{
  const handlers={}, erased=[]
  const marks=new Map([20,180].map(x=>[String(x),{kind:'brush',width:2,points:[[x,30],[x,80]]}]))
  const paper={
    marks,eraseInk:ids=>erased.push(...ids),
    layer:{isConnected:true,children:[...marks.keys()].map(mark=>({dataset:{mark},style:{}})),
      getBoundingClientRect:()=>({left:0,top:0,width:200,height:200})},
  }
  vm.runInNewContext(source('pen').replace('export function','function')+'\ninstallPen(paper,true)',{
    window:{addEventListener(k,v){handlers[k]=v}},document:{querySelector:()=>({style:{}})},paper,
  })
  const send=(type,x,buttons)=>handlers[type]({type,pointerId:1,pointerType:'pen',
    buttons,button:0,pressure:buttons ? .5 : 0,clientX:x,clientY:50,stopImmediatePropagation(){}})
  send('pointerdown',20,3)
  send('mousemove',180,1)
  send('mouseup',180,0)
  assert.deepEqual(erased,[])
  send('pointerup',20,0)
  assert.deepEqual(erased,['20'])
})

test('flat shapes do not create phantom annotations or undo entries',()=>{
  const {marks,drag}=paper()
  for (const tool of ['rect','diamond','triangle','ellipse']) {
    drag(tool,[[50,20],[50,150]])
    drag(tool,[[50,20],[150,20]])
  }
  assert.equal(marks.size,0)
  drag('connector',[[50,20],[50,150]])
  assert.equal(marks.size,1)
})

test('an eraser detour outside the paper does not cut across the drawing',()=>{
  const {marks,drag}=paper()
  drag('brush',[[200,0],[200,400]])
  drag('eraser',[[50,50],[50,-40],[350,-40],[350,50]])
  assert.equal(marks.size,1)
})

test('notes and map boxes ignore the previous brush width', () => {
  for (const width of [1,40]) for (const kind of ['sticky-yellow','sticky-green','sticky-blue','sticky-purple','map']) {
    const {api,marks,drag}=paper('test',width)
    drag(kind,[[160,220],[160,220]])
    drag('eraser',[[77,220],[77,220]])
    assert.equal(marks.size,1)
    drag('lasso',[[60,200],[87,200],[87,240],[60,240]])
    assert.equal(api.layer.firstChild.style.opacity,'')
  }
})

test('a 40px stroke keeps its round caps inside the sheet', () => {
  const {marks,drag}=paper('',40)
  drag('brush',[[100,100],[200,200]])
  drag('lasso',[[40,40],[260,40],[260,260],[40,260]])
  drag('default',[[100,100],[0,0]])
  assert.equal([...marks.values()][0].points[0][0],20)
  drag('default',[[20,20],[400,400]])
  assert.equal([...marks.values()][0].points.at(-1)[1],380)
})

test('blank notes can be corrected or cancelled before committing', () => {
  for (const kind of ['sticky-blue','map']) {
    const {marks,drag}=paper(['  ',null,'  ',' text '])
    drag(kind,[[160,220],[160,220]])
    assert.equal(marks.size,0)
    drag(kind,[[160,220],[160,220]])
    assert.equal([...marks.values()][0].label,'text')
  }
})

test('selecting a stroke on a margin never nudges it on an untouched axis', () => {
  const {drag,marks}=paper('',40)
  drag('brush',[[2,80],[70,80]])
  const original=[...marks.values()][0]
  drag('default',[[45,80],[45,80]])
  assert.equal([...marks.values()][0],original)
  drag('default',[[45,80],[45,100]])
  assert.equal([...marks.values()][0].points[0][0],2)
  assert.equal([...marks.values()][0].points[0][1],100)
})

test('eraser clips the release segment at each paper edge', () => {
  for (const [x,y] of [[401,200],[-1,200],[200,401],[200,-1]]) {
    const {drag,marks}=paper()
    const a=x===200?200:x<0?10:390, b=y===200?200:y<0?10:390
    drag('brush',[[a,b],[a+1,b+1]])
    drag('eraser',[[200,200],[x,y]])
    assert.equal(marks.size,0)
  }
})

test('lasso taps and tiny jitter cannot delete crossed strokes', () => {
  for (const end of [[90,80],[91,81]]) {
    const {drag,api,marks}=paper()
    drag('brush',[[70,80],[120,80]])
    drag('brush',[[90,60],[90,100]])
    drag('lasso',[[90,80],end])
    assert.equal(api.deleteSelection(),false)
    assert.equal(marks.size,2)
  }
})

test('splitting a checked task keeps the state of its trailing text', () => {
  const js = source('editor')
  const added = []
  const model = {flavour:'affine:list',type:'todo',checked:true,
    text:{length:6,split:i=>'abcdef'.slice(i)}}
  const doc = {
    captureSync(){}, transact(fn){fn()}, getBlock:()=>({model}),
    getParent:()=>({id:'parent',children:[model]}),
    addBlock(flavour,props,parent,index){added.push({flavour,props,parent,index});return 'id'},
  }
  const ctx={doc,requestAnimationFrame(){},cursor:null}
  vm.runInNewContext(js.slice(js.indexOf('function place('),js.indexOf('let imports')),ctx)
  ctx.place('affine:image',{}, {id:'task',offset:3})
  assert.equal(added[0].props.text,'def')
  assert.equal(added[0].props.checked,true)
})

function notebookMic(failStop) {
  const js = source('editor')
  const state={stops:0,button:{isConnected:true}}
  const ctx={
    navigator:{mediaDevices:{async getUserMedia(){
      return {getTracks:()=>[{stop(){state.stops++}}]}
    }}},
    MediaRecorder:class {
      start(){this.ondataavailable({data:new Blob(['audio'],{type:'audio/ogg;codecs=opus'})})}
      stop(){if(failStop) throw Error('stop');queueMicrotask(()=>this.onstop())}
    },
    Blob,t:key=>key,notify:v=>state.busy=v.audioBusy,notice:v=>state.message=v,
    console:{error(){}},doc:{blobSync:{set:async()=> 'id'}},
    place:(_,props)=>state.file=props,save(){},
  }
  vm.runInNewContext(js.slice(js.indexOf('let recording,'),js.indexOf('const stroke =')),ctx)
  state.press=()=>ctx.audio(state.button)
  return state
}

test('audio uses the actual Ogg chunk type when the recorder omits it',async()=>{
  const mic=notebookMic(false)
  await mic.press()
  await mic.press()
  assert.equal(mic.file.type,'audio/ogg;codecs=opus')
  assert.match(mic.file.name,/\.ogg$/)
  assert.equal(mic.busy,false)
})

test('a stop exception releases the microphone and editor navigation',async()=>{
  const mic=notebookMic(true)
  await mic.press()
  await mic.press()
  assert.equal(mic.busy,false)
  assert.equal(mic.button.disabled,false)
  assert.equal(mic.stops,1)
  assert.equal(mic.message,'notebookCouldNotAttachAudio')
  assert.equal(mic.file,undefined)
})

function penEraser(points) {
  const handlers = {}, erased = [], tip = {style:{}}
  const marks = new Map(points.map(([x,y],i) => [String(i),
    {kind:'brush', width:2, points:[[x,y],[x+1,y+1]]}]))
  const paper = {
    marks, eraseInk: ids => erased.push(...ids),
    layer: {
      isConnected:true,
      children:[...marks.keys()].map(mark => ({dataset:{mark},style:{}})),
      parentElement:{getBoundingClientRect:()=>({left:30,top:50,width:100,height:100})},
      getBoundingClientRect:()=>({left:10,top:30,width:180,height:180}),
    },
  }
  vm.runInNewContext(source('pen').replace('export function','function')+'\ninstallPen(paper,true)',{
    window:{addEventListener(k,v){handlers[k]=v}},document:{querySelector:()=>tip},paper,
  })
  const send = (type,x,y,buttons=3) => handlers[type]({
    type, pointerId:8, pointerType:'pen', buttons, button:-1, pressure:buttons ? .5 : 0,
    clientX:x+10, clientY:y+30, stopImmediatePropagation(){},
  })
  return {send,erased,tip}
}

test('releasing the barrel button ends erasure before the pen lifts', () => {
  const {send,erased,tip} = penEraser([[30,70],[90,70]])
  send('pointerdown',30,70)
  send('pointermove',45,70)
  send('pointerrawupdate',90,70,1)
  assert.equal(tip.hidden,true)
  send('pointermove',90,70,1)
  send('pointerup',90,70,0)
  assert.deepEqual(erased,['0'])
})

test('barrel eraser clips exits and releases to all four visible edges', () => {
  for (const [dx,dy] of [[1,0],[-1,0],[0,1],[0,-1]]) {
    for (const type of ['pointermove','pointerup']) {
      const {send,erased} = penEraser([[70+45*dx,70+45*dy],[70+65*dx,70+65*dy]])
      send('pointerdown',70,70)
      if (type==='pointermove') send(type,70+80*dx,70+80*dy)
      send('pointerup',70+80*dx,70+80*dy,0)
      assert.deepEqual(erased,['0'])
    }
  }
})

test('lasso rejects straight strokes and long narrow jitter but accepts a triangle', () => {
  for (const route of [
    [[10,10],[180,180]],
    [[10,10],[90,91],[180,180],[10,10]],
    [[10,90],[90,91],[180,90]],
  ]) {
    const {api,drag,marks} = paper()
    drag('brush',[[90,70],[90,110]])
    drag('lasso',route)
    assert.equal(api.deleteSelection(),false)
    assert.equal(marks.size,1)
    drag('lasso',[[10,10],[180,10],[90,180]])
    assert.equal(api.deleteSelection(),true)
    assert.equal(marks.size,0)
  }
})
