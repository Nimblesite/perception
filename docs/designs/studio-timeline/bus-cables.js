const $ = selector => document.querySelector(selector)
const board = $('#board')
const ctx = $('#cables').getContext('2d')
const orange = '#ff9356'
const mint = '#61ead2'
let nodes, wires, history, selected, picked, drag
let shapes = []
const node = name => nodes.find(item => item.name === name)
const status = message => $('#status').textContent = message
const historyFrame = () => structuredClone({nodes, wires})
function remember() {
  history.push(historyFrame())
  $('#undo').disabled = false
}
function init() {
  const mode = $('#project').selectedIndex
  const tracksShown = mode === 1 ? tracks.slice(0, 1) : tracks
  nodes = tracksShown.map(([name, , gain, pan], i) => ({name, gain, pan, x: 24, y: 39 + i * 36, type: 'track'}))
  const shown = mode === 2 || mode === 1 ? [] : buses
  nodes.push(...shown.map(([name], i) => ({name, x: 550, y: 120 + i * 136, type: 'bus'})))
  if (mode === 3) nodes.push(...['Reverb', 'Echo'].map((name, i) =>
    ({name, x: 550, y: 528 + i * 87, type: 'bus'})))
  nodes.push({name: 'Master', x: 860, y: 330, type: 'master'})
  wires = tracksShown.map(([name, output]) => ({from: name, to: node(output) ? output : 'Master', level: 100}))
  wires.push(...shown.map(([name, output]) => ({from: name, to: output, level: 100})))
  if (shown.length) wires.push({from: 'Rivet pulse', to: 'Undertow', level: 6, outlet: 1},
    {from: 'Pressure kick', to: 'Undertow', level: 100, key: true})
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
const split = n => n.name === 'Rivet pulse' && node('Undertow')
const output = (n, i = 0) => [n.x + 166, n.y + height(n) / 2 + (split(n) ? i * 16 - 8 : 0)]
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
  if (n.type === 'track') add(el, 'i', 'meter').title = 'Track meter · stopped'
  else add(el, 'small', '', n.type === 'master' ? 'STEREO OUT' : n.name === 'Reverb' ? 'STEREO REVERB' : 'STEREO BUS')
  if (n.type !== 'track') {
    port(el, 'input', () => plug(n.name), n.name + ' input').dataset.input = n.name
    if (n.name === 'Undertow') {
      const key = port(el, 'input key', () => plug(n.name, true), 'Undertow compressor key input')
      key.dataset.input = n.name
      key.dataset.key = 'yes'
    }
  }
  if (n.type !== 'master') {
    const main = port(el, 'output', e => start(e, n), n.name + ' output')
    if (split(n)) {
      main.style.top = '25%'
      port(el, 'output', e => start(e, n, 1), n.name + ' second patch output').style.top = '75%'
    }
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
  shapes = [...wires].sort((a, b) => Number(hot(a)) - Number(hot(b))).map(w => {
    const a = output(node(w.from), w.outlet), b = input(node(w.to), w.key)
    const color = w.key ? '#c39bff' : w === picked ? mint : orange
    const muted = w.key ? '#66517f' : '#75515f'
    return [w, stroke(a, b, hot(w) ? color : muted, hot(w) ? 3 : 1.3)]
  })
  if (drag && drag.point) stroke(output(node(drag.from), drag.outlet), drag.point, mint, 2.5)
}
function tag(w, i) {
  const [x, y] = output(node(w.from), w.outlet), [a, b] = input(node(w.to), w.key)
  const btn = add(board, 'button', 'level-tag', w.level + '%')
  const right = a > x
  btn.style.cssText = `left:${right?x+(a-x)*.52:x-30}px;top:${right?(y+b)/2-8+i*4:Math.max(y,b)+53}px`
  btn.title = w.from + ' → ' + w.to
  btn.onclick = () => inspectWire(w)
}
function render() {
  board.querySelectorAll(':scope > :not(canvas)').forEach(element => element.remove())
  for (const [title, x] of [['TRACK OUTPUTS',24], ['BUSES',550], ['MASTER',860]]) {
    add(board, 'div', 'heading', title).style.left = x + 'px'
  }
  nodes.forEach(card)
  wires.filter(w => w.from === selected && !w.key).forEach(tag)
  if (picked && !drag) plugGrip(picked)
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
function start(e, n, outlet = 0) {
  selected = n.name
  picked = null
  drag = {from:n.name,outlet,point:e.detail === 0 && e.type === 'click' ? null : graphPoint(e)}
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
  const {from, outlet, moving} = drag
  const overlap = wires.some(w => w !== moving && w.from === from && (w.outlet || 0) === outlet && w.to === to && !!w.key === key)
  if (overlap || reaches(to, from)) {
    drag = null
    render()
    status(overlap ? 'These jacks already share a cable.' : 'That cable would create feedback. The patch is unchanged.')
    return
  }
  remember()
  if (moving) wires = wires.filter(w => w !== moving)
  picked = {from,to,outlet,key,level:moving?.level ?? 100}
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
  slider(aside,'Cable level',0,150,w.level, n => n+'%', n => w.level=n)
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
    drag = {from:w.from,outlet:w.outlet || 0,moving:w,point:graphPoint(e)}
    grip.hidden = true
    paint()
  }
}
function inspect() {
  const aside = $('#inspector')
  aside.replaceChildren()
  add(aside,'small','',picked ? 'CABLE' : 'SELECTED NODE')
  add(aside,'h2','',picked ? 'Cable level' : selected)
  if (picked) { cableInspector(aside,picked); return }
  const n = node(selected)
  if (n.type === 'track') {
    const db = g => g === 0 ? '−∞ dB' : (20*Math.log10(g/100)).toFixed(1)+' dB'
    slider(aside,'Gain',0,200,n.gain*100,db,v => n.gain=v/100)
    slider(aside,'Pan',-100,100,n.pan*100,v => v===0?'Center':(v<0?'L ':'R ')+Math.abs(v),v => n.pan=v/100)
    add(aside,'p','','Output meter · stopped')
  }
  add(aside,'hr','')
  for (const w of wires.filter(w => w.from === selected || w.to === selected)) {
    const name = w.from === selected ? 'To ' + w.to : 'From ' + w.from
    add(aside,'button','',name + ' · ' + w.level+'%').onclick = () => inspectWire(w)
  }
  if (!node('Reverb')) add(aside,'button','','Add reverb').onclick = () => {
    remember()
    nodes.push({name:'Reverb',x:550,y:568,type:'bus'})
    wires.push({from:'Reverb',to:'Master',level:100})
    render()
  }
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
