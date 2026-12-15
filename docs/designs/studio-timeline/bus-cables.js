const $ = selector => document.querySelector(selector)
const board = $('#board')
const ctx = $('#cables').getContext('2d')
const orange = '#ff9356'
const db = gain => gain <= 0 ? '−∞ dB' : (20*Math.log10(gain/100)).toFixed(1)+' dB'
const busGain = {'Undertow':.94,'Objects':.98,'Pin bed':1}
let trackOffset = 0
let orderByBus = false
let search = ''
let nodes, wires, history, selected, picked, drag
let shapes = []
const node = name => nodes.find(item => item.name === name)
const status = message => $('#routingStatus').textContent = message
const historyFrame = () => structuredClone({nodes, wires})
function remember() {
  history.push(historyFrame())
  $('#undo').disabled = false
}
function init() {
  const mode = $('#project').selectedIndex
  trackOffset = 0
  orderByBus = false
  search = ''
  const tracksShown = mode === 4 ? Array.from({length:40}, (_,i) => {
    const [name,,gain,pan] = tracks[i % tracks.length]
    return [i<19?name:name+' '+(i+1), 'Bus '+(1+i%8), gain, pan]
  }) : mode === 1 ? tracks.slice(0, 1) : tracks
  nodes = tracksShown.map(([name, , gain, pan], i) => ({name, gain, pan, x: 24, y: 39 + i * 36, type: 'track'}))
  const shown = mode === 4 ? Array.from({length:8},(_,i)=>['Bus '+(i+1),'Master']) :
    mode === 2 || mode === 1 ? [] : buses
  nodes.push(...shown.map(([name,to], i) => ({
    name, gain:busGain[name]??1, x:to==='Master'?620:390,
    y:mode===4?76+i*77:[174,381,381][i], type:'bus'
  })))
  if(mode===3)nodes.push(...['Reverb','Echo'].map((name,i) =>
    ({name,gain:1,x:620,y:500+i*94,type:'bus'})))
  nodes.push({name:'Master',gain:1,x:shown.length?868:655,y:mode===4?355:57,type:'master'})
  wires = tracksShown.map(([name, to]) => ({from:name,to:node(to)?to:'Master',level:100}))
  wires.push(...shown.map(([from,to]) => ({from,to,level:100})))
  if (mode===0||mode===3) wires.push({from:'Rivet pulse',to:'Undertow',level:6},
    {from:'Pressure kick',to:'Undertow',level:100,key:true})
  if(mode===4)nodes[3].midi=true
  history = []
  selected = tracksShown.length > 13 ? 'Rivet pulse' : tracksShown[0][0]
  picked = null
  drag = null
  $('#undo').disabled = true
  $('#title').textContent = $('#project').value
  render()
}
function add(parent, tag, className, content) {
  const element = document.createElement(tag)
  element.className = className
  if (content) element.textContent = content
  parent.append(element)
  return element
}
const height = n => n.type === 'track' ? 32 : 58
const output = n => [n.x + 166, n.y + height(n) / 2]
const input = (n, key) => [n.x, n.y + (key ? height(n) * .78 : height(n) / 2)]
function port(el, kind, action, label) {
  const b = add(el, 'button', 'port ' + kind)
  b.title = label
  b.setAttribute('aria-label', label)
  b.onpointerdown = action
  b.onclick = e => { if (!e.detail) action(e) }
  return b
}
function card(n) {
  const el = add(board, 'div', 'node ' + n.type + (selected === n.name ? ' active' : ''))
  el.style.cssText = `left:${n.x}px;top:${n.y}px`
  add(el, 'button', 'name', n.name).onclick = () => {
    if (drag) { plug(n.name); return }
    selected = n.name
    picked = null
    render()
  }
  gainControl(el,n)
  add(el,'i','meter').title='Output meter · stopped'
  if(n.type!=='track')add(el,'small','',n.type==='master'?'STEREO OUT':n.name==='Reverb'?'STEREO REVERB':'STEREO BUS')
  if (n.type !== 'track') {
    port(el, 'input', () => plug(n.name), n.name + ' input').dataset.input = n.name
    if (n.name === 'Undertow') {
      const key = port(el, 'input key', () => plug(n.name, true), 'Undertow compressor key input')
      key.dataset.input = n.name
      key.dataset.key = 'yes'
    }
  }
  if (n.type !== 'master') {
    port(el,'output',e=>start(e,n),n.name+' audio out')
    if(n.midi){
      const midi=port(el,'output midi',()=>status('MIDI output · this example has no MIDI destination.'),n.name+' MIDI out')
      midi.textContent='M'
    }
  }
}
function gainControl(el,n){
  const control=add(el,'button','dial')
  const label=()=>n.name+' gain '+db(n.gain*100)
  const show=()=>{paintControl(control,n.gain/2);control.title=label();control.setAttribute('aria-label',label())}
  show()
  control.onpointerdown=e=>{
    const start=n.gain
    let saved=false
    dragAmount(control,e,start,2,v=>{
      if(!saved){remember();saved=true}
      n.gain=Math.min(2,Math.max(0,v))
      show()
    })
  }
  control.onpointerup=inspect
  control.onkeydown=e=>{
    if(!['ArrowUp','ArrowDown'].includes(e.key))return
    e.preventDefault()
    remember()
    n.gain=Math.min(2,Math.max(0,n.gain+(e.key==='ArrowUp'?.02:-.02)))
    show()
    inspect()
  }
}
function stroke(start, end, color, width, bend = .55) {
  const [x, y] = start, [a, b] = end
  const mid = x + (a - x) * bend
  const path = new Path2D()
  path.moveTo(x, y)
  if (a > x) path.bezierCurveTo(mid, y, mid, b, a, b)
  else {
    const lane = Math.max(y,b) + 62
    path.bezierCurveTo(x+62,y,x+70,lane,x+25,lane)
    path.lineTo(a-27,lane)
    path.bezierCurveTo(a-56,lane,a-48,b,a,b)
  }
  ctx.strokeStyle = color
  ctx.lineWidth = width
  ctx.stroke(path)
  return path
}
function hot(w) {
  return picked === w || w.from === selected || w.to === selected
}
function paint() {
  ctx.clearRect(0, 0, 1060, 742)
  shapes = wires.filter(w=>w!==drag?.moving).sort((a, b) => Number(hot(a)) - Number(hot(b))).map(w => {
    const a = output(node(w.from)), b = input(node(w.to), w.key)
    const color = w.key ? '#c39bff' : w === picked ? '#ffbb8a' : orange
    const muted = w.key ? '#66517f' : '#75515f'
    const tone = hot(w) ? color : muted
    let paint = tone
    if(node(w.from).type==='track'&&(node(w.from).y===19||node(w.from).y===719)){
      paint=ctx.createLinearGradient(a[0],0,a[0]+85,0)
      paint.addColorStop(0,tone+'00')
      paint.addColorStop(1,tone)
    }
    if(w.to==='Master' && node(w.from).type==='track' && node('Undertow')){
      const path=new Path2D()
      const lane=77+(a[1]-50)*.04
      path.moveTo(...a)
      path.bezierCurveTo(a[0]+70,a[1],356,lane,410,lane)
      path.lineTo(806,lane)
      path.quadraticCurveTo(837,lane,...b)
      ctx.strokeStyle=paint
      ctx.lineWidth=hot(w)?3:1.3
      ctx.stroke(path)
      return [w,path]
    }
    return [w, stroke(a, b, paint, hot(w) ? 3 : 1.3)]
  })
  if (drag && drag.point) stroke(output(node(drag.from)), drag.point, '#ffbb8a', 2.5)
}
function tag(w, i) {
  const [x, y] = output(node(w.from)), [a, b] = input(node(w.to), w.key)
  const btn = add(board, 'button', 'level-tag', db(w.level))
  const right = a > x
  btn.style.cssText = `left:${right?x+(a-x)*.52:x-30}px;top:${right?(y+b)/2-8+i*4:Math.max(y,b)+53}px`
  btn.title = w.from + ' → ' + w.to
  let moved=false
  btn.onpointerdown=e=>{
    moved=false
    const origin=e.clientY
    dragAmount(btn,e,w.level,150,v=>{
      if(Math.abs(v-w.level)<.5&&!moved)return
      if(!moved){remember();moved=true}
      w.level=Math.max(0,Math.min(150,Math.round(v)))
      btn.textContent=db(w.level)
    })
    btn.onpointerup=()=>{
      if(moved)inspectWire(w)
    }
  }
  btn.onclick = () => {if(!moved)inspectWire(w)}
}
function render() {
  board.querySelectorAll(':scope > :not(canvas)').forEach(element => element.remove())
  const tracks=orderedTracks()
  tracks.forEach((n,i)=>{n.y=i<trackOffset?19:i>=trackOffset+19?719:39+(i-trackOffset)*36})
  const visible=tracks.slice(trackOffset,trackOffset+19)
  add(board,'div','heading','TRACK OUTPUTS').style.left='24px'
  if(nodes.some(n=>n.type==='bus'))add(board,'div','heading','BUSES').style.left='390px'
  nodes.filter(n=>n.type!=='track').concat(visible).forEach(card)
  wires.filter(w=>w.from===selected&&!w.key&&visible.some(n=>n.name===selected)).forEach(tag)
  if(picked&&!drag)plugGrip(picked)
  if(tracks.length>19){
    if(trackOffset)add(board,'div','boundary top',trackOffset+' more above')
    if(trackOffset+19<tracks.length)add(board,'div','boundary bottom',(tracks.length-trackOffset-19)+' more below')
  }
  paint()
  inspect()
  $('#counts').textContent = nodes.filter(n => n.type === 'track').length + ' tracks · ' +
    nodes.filter(n => n.type === 'bus').length + ' buses · ' + wires.length + ' cables'
  status(drag ? 'Choose an input for ' + drag.from + '. Escape cancels.' :
    'Drag an output to an input. Select a cable to adjust its level or unplug its input end.')
}
function graphPoint(e) {
  const rect = board.getBoundingClientRect()
  return [(e.clientX-rect.left)*1060/rect.width,(e.clientY-rect.top)*742/rect.height]
}
function start(e, n) {
  selected = n.name
  picked = null
  drag = {from:n.name,point:e.detail === 0 && e.type === 'click' ? null : graphPoint(e)}
  render()
}
window.onpointermove = e => {
  if (drag && drag.point) {drag.point = graphPoint(e); paint()}
}
window.onpointerup = e => {
  if (!drag?.point) return
  const end = document.elementFromPoint(e.clientX,e.clientY)
  if (end?.dataset.input) plug(end.dataset.input, !!end.dataset.key)
  else if (drag.moving) {
    const moving = drag.moving
    drag = null
    unplug(moving)
  } else {
    drag.point = null
    render()
  }
}
window.onkeydown = e => {
  if (e.key === 'Escape' && drag) { drag = null; render() }
  if ((e.key === 'Delete' || e.key === 'Backspace') && picked && !['INPUT','SELECT'].includes(e.target.tagName)) {
    e.preventDefault()
    unplug(picked)
  }
}
function reaches(source, target, seen = new Set()) {
  if (source === target) return true
  if (seen.has(source)) return false
  seen.add(source)
  return wires.some(w => w.from === source && w !== drag?.moving && reaches(w.to, target, seen))
}
function plug(to, key = false) {
  if (!drag) return
  const {from, moving} = drag
  const overlap = wires.some(w => w !== moving && w.from === from && w.to === to && !!w.key === key)
  if (overlap || reaches(to, from)) {
    drag = null
    render()
    status(overlap ? 'These jacks already share a cable.' : 'That cable would create feedback. The patch is unchanged.')
    return
  }
  remember()
  if (moving) wires = wires.filter(w => w !== moving)
  picked = {from,to,key,level:moving?.level ?? 100}
  wires.push(picked)
  drag = null
  selected = from
  render()
}
function unplug(w) {
  remember()
  wires = wires.filter(item => item !== w)
  picked = null
  render()
  status('Unplugged ' + w.from + ' → ' + w.to + '.')
}
function inspectWire(w) {
  picked = w
  selected = w.from
  render()
}
$('#cables').onclick = e => {
  if (drag) return
  const [x,y] = graphPoint(e)
  ctx.lineWidth = 11
  const match = [...shapes].reverse().find(([,path]) => ctx.isPointInStroke(path,x,y))
  if (match) inspectWire(match[0])
}
function slider(parent, label, min, max, current, format, change) {
  const row = add(parent, 'label', '', label)
  const value = add(row, 'output', '', format(current))
  const input = add(row, 'input', '')
  Object.assign(input,{type:'range',min,max,value:current})
  input.oninput = () => { value.textContent = format(+input.value) }
  input.onchange = () => { remember(); change(+input.value); render() }
}
function cableInspector(aside, w) {
  add(aside, 'p', '', w.from + ' → ' + w.to)
  slider(aside,'Cable level',0,150,w.level,db,n => w.level=n)
  add(aside,'button','','Unplug cable').onclick = () => unplug(w)
  add(aside,'p','','Pull the highlighted plug at the input jack to move or unplug the cable.')
}
function plugGrip(w) {
  const [x,y] = input(node(w.to),w.key)
  const grip = add(board,'button','plug-grip')
  grip.title = 'Pull input plug for ' + w.from + ' → ' + w.to
  grip.setAttribute('aria-label',grip.title)
  grip.style.cssText = `left:${x-13}px;top:${y}px`
  grip.onpointerdown = e => {
    drag = {from:w.from,moving:w,point:graphPoint(e)}
    grip.hidden = true
    paint()
  }
}
function inspect() {
  const aside = $('#inspector')
  aside.replaceChildren()
  if(picked)add(aside,'small','','CABLE')
  add(aside,'h2','',picked ? 'Cable level' : selected)
  if (picked) { cableInspector(aside,picked); return }
  const n = node(selected)
  if (n.type === 'track') {
    slider(aside,'Gain',0,200,n.gain*100,db,v => n.gain=v/100)
    slider(aside,'Pan',-100,100,n.pan*100,v => v===0?'Center':(v<0?'L ':'R ')+Math.abs(v),v => n.pan=v/100)
    add(aside,'p','','Output meter · stopped')
  }
  add(aside,'hr','')
  for (const w of wires.filter(w => w.from === selected || w.to === selected)) {
    const name = w.from === selected ? 'To ' + w.to : 'From ' + w.from
    add(aside,'button','',name + ' · ' + db(w.level)).onclick = () => inspectWire(w)
  }
}
function newNode(effect){
  const count=nodes.filter(n=>n.type==='bus').length
  const stem=effect?'Reverb':'Bus'
  let name=stem
  let next=2
  while(node(name))name=stem+' '+next++
  if(count>=8)return
  remember()
  nodes.push({name,gain:1,x:620,y:Math.min(660,90+count*76),type:'bus'})
  if(effect)wires.push({from:name,to:'Master',level:100})
  selected=name
  picked=null
  render()
}
function orderedTracks(){
  const list=nodes.filter(n=>n.type==='track')
  if(orderByBus)list.sort((a,b)=>(wires.find(w=>w.from===a.name)?.to||'').localeCompare(wires.find(w=>w.from===b.name)?.to||''))
  return list
}
$('#addBus').onclick=()=>newNode(false)
$('#addEffect').onclick=()=>newNode(true)
$('#find').oninput=e=>{
  search=e.target.value.toLowerCase().trim()
  const index=orderedTracks().findIndex(n=>n.name.toLowerCase().includes(search))
  if(index<0){status('No track matches.');return}
  trackOffset=Math.max(0,Math.min(index,orderedTracks().length-19))
  selected=orderedTracks()[index].name
  picked=null
  render()
}
$('#order').onclick=e=>{
  orderByBus=!orderByBus
  e.currentTarget.setAttribute('aria-pressed',orderByBus)
  trackOffset=0
  render()
}
board.onwheel=e=>{
  if(e.clientX-board.getBoundingClientRect().left>210||orderedTracks().length<=19)return
  e.preventDefault()
  trackOffset=Math.max(0,Math.min(orderedTracks().length-19,trackOffset+Math.sign(e.deltaY)*3))
  render()
}
$('#project').onchange = init
$('#undo').onclick = () => {
  if (!history.length) return
  ;({nodes,wires} = history.pop())
  if (!node(selected)) selected = nodes[0].name
  picked = null
  drag = null
  $('#undo').disabled = !history.length
  render()
}
$('#fit').onclick = () => {
  const viewport = $('#viewport')
  board.style.zoom = Math.min(1,viewport.clientWidth/1060,viewport.clientHeight/742)
}
init()
