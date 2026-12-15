// [STUDIO-INSTRUMENT-EDIT] Custom screen face. Macro indices refer to the shared patch fixture.
const studio=document.createElement('dialog')
studio.id='studio'
studio.setAttribute('aria-label','Instrument Designer')
studio.innerHTML=`
<header><div><strong>Instrument Designer</strong><span>/</span>FM pluck</div>
<nav><button id="layout">Design</button><button id="routes">Modulation</button><button id="preview">Preview</button></nav>
<div><button id="cancel">Cancel</button> <button id="save">Save layout</button></div></header>
<div id="workspace">
<aside><h3>Add control</h3><div id="palette"></div>
<h3>Controls · <span id="count"></span></h3><div id="layers"></div></aside>
<div id="workbench"><div id="tools" class="row"><b>Screen layout</b>
<small>16 px grid</small><div><button id="undo">↶ Undo</button> <button id="redo">↷ Redo</button></div></div>
<div id="canvas"></div></div>
<aside id="props"></aside></div>
<footer><span id="notice" role="status"></span><span>FM pluck　 /　 Custom screen</span></footer>`
document.body.append(studio)
const kinds=['Knob','Slider','Toggle','Pad'],icons=['◴','⊶','◉','▢']
const canvas=$('#canvas'),props=$('#props')
const initial=[
 [0,0,32,32,176,176],[0,1,240,32,160,176],[0,4,448,32,160,176],
 [1,2,32,240,272,112],[1,3,336,240,272,112],
 [2,8,32,384,128,112],[2,9,176,384,128,112],[3,12,336,384,128,112],[3,13,480,384,128,112]
].map(([type,macro,x,y,w,h])=>({type,macro,x,y,w,h,label:names[macro]}))
const savedKey='perception.fm-pluck.screen.v1'
let custom=false,saved=initial,items,current,preview,back,forward,resume=false
try{saved=JSON.parse(localStorage.getItem(savedKey))||initial}catch{}
const note=message=>$('#notice').textContent=message
const snapshot=()=>structuredClone({items,current})
function checkpoint(){
 back.push(snapshot())
 forward=[]
}
function travel(from,to){
 if(!from.length)return
 to.push(snapshot())
 ;({items,current}=from.pop())
 draw()
}
function openDesigner(){
 $('#workbench').append(canvas)
 if(resume){resume=false;studio.showModal();draw();return}
 items=structuredClone(saved)
 current=items.length?0:-1
 preview=false
 back=[]
 forward=[]
 studio.showModal()
 draw()
}
function showFace(){
 const show=custom&&!graph&&!editing&&!resume
 $('#screen').hidden=editing||saved===initial
 $('#screen').textContent=custom?'Device face':'Custom screen'
 $('#panel').hidden=show
 if(show){
  $('section').append(canvas)
  items=structuredClone(saved)
  preview=true
  draw()
 }else if(!studio.open)$('#workbench').append(canvas)
}
$('#screen').onclick=()=>{custom=!custom;view()}
studio.onclose=()=>{if(!studio.open)showFace()}
function saveScreen(){
 saved=structuredClone(items)
 custom=true
 editing=false
 studio.close()
 view()
 try{localStorage.setItem(savedKey,JSON.stringify(saved))}
 catch{$('#hint').textContent='Screen layout saved for this session only.';return}
 $('#hint').textContent='Screen layout saved. Choose Device face to return to the hardware controls.'
}
function compatible(type,i){
 return type<2?i<8:i>=8&&(type===2||step(i)===100)
}
function fits(rect){
 const {x,y,w,h}=rect
 return x>=0&&y>=0&&x+w<=640&&y+h<=1056&&
 !items.some(o=>o!==rect&&x<o.x+o.w&&x+w>o.x&&y<o.y+o.h&&y+h>o.y)
}
function addControl(type){
 const macro=names.findIndex((_,i)=>compatible(type,i)&&!items.some(o=>o.macro===i))
 const o={type,macro,w:type===1?176:128,h:type===0?144:112,label:names[macro]||kinds[type]}
 for(let y=16;y<=1056-o.h;y+=16)for(let x=16;x<=640-o.w;x+=16){
  if(!fits(Object.assign(o,{x,y})))continue
  checkpoint()
  current=items.push(o)-1
  draw()
  canvas.lastChild.scrollIntoView({block:'nearest'})
  return
 }
 note('No space here. Move or shrink a control to make room.')
}
function removeControl(){
 checkpoint()
 items.splice(current,1)
 current=Math.min(current,items.length-1)
 draw()
 note('Control removed. Its macro and parameter mappings are still available.')
}
function geometry(b,o){
 for(const [key,css] of Object.entries({x:'left',y:'top',w:'width',h:'height'}))b.style[css]=o[key]+'px'
 b.style.setProperty('--diameter',Math.min(o.w-24,o.h-60,120)+'px')
}
function paint(b,o){
 const v=values[o.macro]||0
 b.style.setProperty('--sweep',2.7*v+'deg')
 b.style.setProperty('--throw',40-v*.8+'%')
 b.style.setProperty('--amount',v+'%')
 b.firstChild.classList.toggle('on',v>0)
 b.querySelector('.caption').textContent=o.label
 b.querySelector('.readout').textContent=o.macro<0?'Unassigned':display(o.macro)
}
function place(o,i){
 const b=document.createElement('button')
 b.className='item'+(i===current&&!preview?' chosen':'')
 b.innerHTML=`<i class="${['dial','fader','lever','pad'][o.type]}"></i><span class="caption"></span><span class="readout"></span>`
 if(i===current&&!preview)b.insertAdjacentHTML('beforeend','<i class="handle"></i>')
 geometry(b,o)
 paint(b,o)
 b.onpointerdown=e=>preview?perform(e,b,o):moveItem(e,b,o,i)
 b.onkeydown=e=>{
  if(!preview&&['Enter',' '].includes(e.key)){current=i;draw()}
  if(preview&&o.macro>=0){keys(e,o.macro);paint(b,o)}
 }
 canvas.append(b)
}
function perform(e,b,o){
 if(o.macro<0)return
 const i=o.macro,start=values[i]
 if(o.type>=2)update(i,(start+step(i))%(100+step(i)))
 paint(b,o)
 b.setPointerCapture(e.pointerId)
 b.onpointermove=m=>{
  if(o.type>=2)return
  update(i,start+(o.type===0?e.clientY-m.clientY:m.clientX-e.clientX))
  paint(b,o)
 }
 b.onlostpointercapture=()=>b.onpointermove=null
}
function moveItem(e,b,o,i){
 const resize=e.target.matches('.handle'),before=snapshot(),start={...o}
 current=i
 b.setPointerCapture(e.pointerId)
 b.onpointermove=m=>{
  const dx=16*Math.round((m.clientX-e.clientX)/16),dy=16*Math.round((m.clientY-e.clientY)/16)
  const last={...o}
  if(resize){o.w=Math.max(112,start.w+dx);o.h=Math.max(112,start.h+dy)}
  else{o.x=start.x+dx;o.y=start.y+dy}
  if(!fits(o))Object.assign(o,last)
  geometry(b,o)
 }
 b.onlostpointercapture=()=>{
  if(JSON.stringify(o)!==JSON.stringify(start)){back.push(before);forward=[]}
  draw()
 }
}
function layers(){
 $('#count').textContent=items.length
 $('#layers').replaceChildren()
 items.forEach((o,i)=>{
  const row=document.createElement('button')
  row.innerHTML=`<b>${icons[o.type]}</b><em></em>`
  row.lastChild.textContent=o.label
  row.setAttribute('aria-pressed',current===i)
  row.onclick=()=>{current=i;draw()}
  $('#layers').append(row)
 })
}
function routing(i){
 if(i<0)return '<p>Choose a compatible macro to play this control.</p>'
 return `<h3>Inputs</h3><div class="row">MIDI <b>Ch 1 · CC ${cc[i]}</b></div>
 <code>/track/3/instrument/${names[i].toLowerCase()}</code>
 <h3>Module parameters</h3>${targets[i].map(t=>`<div class="row">${modules[t[0]]} · ${t[1]}<output>${result(t,i)}</output></div>`).join('')}
 <button id="inspect">Edit mappings ↗</button>`
}
function properties(o){
 if(!o){props.innerHTML='<h3>Empty layout</h3><p>Add a control to start designing.</p>';return}
 props.innerHTML=`<small>Selected control</small><h2>${kinds[o.type]}</h2>
 <label>Label<input type="text" maxlength="20" id="label"></label>
 <label>Control type<select id="type"></select></label>
 <label>Macro<select id="macro"><option value="-1">Unassigned</option></select></label>
 <div class="row"><small>Position</small>${o.x}, ${o.y} px</div><div class="row"><small>Size</small>${o.w} × ${o.h} px</div>
 ${routing(o.macro)}<div><button id="remove">Remove control</button></div>`
 $('#label').value=o.label
 kinds.forEach((name,i)=>$('#type').add(new Option(name,i,false,i===o.type)))
 names.forEach((name,i)=>{
  if(!compatible(o.type,i))return
  const option=new Option(name,i,false,i===o.macro)
  option.disabled=items.some(other=>other!==o&&other.macro===i)
  $('#macro').add(option)
 })
 attach(o)
}
function attach(o){
 $('#label').onfocus=()=>$('#label').addEventListener('input',checkpoint,{once:true,capture:true})
 $('#label').oninput=e=>{
  o.label=e.target.value.trim()||kinds[o.type]
  paint(canvas.children[current],o)
  layers()
  $('#undo').disabled=false
  $('#redo').disabled=true
 }
 $('#type').onchange=e=>{
  checkpoint()
  o.type=+e.target.value
  if(!compatible(o.type,o.macro))o.macro=-1
  draw()
 }
 $('#macro').onchange=e=>{checkpoint();o.macro=+e.target.value;draw()}
 $('#remove').onclick=removeControl
 if($('#inspect'))$('#inspect').onclick=()=>{
  selected=o.macro
  editing=true
  resume=true
  studio.close()
  view()
  $('#edit').textContent='Back to Designer'
 }
}
function draw(){
 studio.classList.remove("routing")
 $("#routes").setAttribute("aria-pressed",false)
 studio.classList.toggle('preview',preview)
 $('#layout').setAttribute('aria-pressed',!preview)
 $('#preview').setAttribute('aria-pressed',preview)
 $('#undo').disabled=!back.length
 $('#redo').disabled=!forward.length
 canvas.style.height=Math.max(528,...items.map(o=>o.y+o.h+16))+'px'
 canvas.replaceChildren()
 items.forEach(place)
 layers()
 properties(items[current])
 note(preview?'Play your layout. Changes to macro values follow the patch.':'Drag to move. Resize with the lower-right handle. Labels are independent of macro names.')
}
kinds.forEach((name,i)=>{
 const button=document.createElement('button')
 button.innerHTML=`<b>${icons[i]}</b>${name}`
 button.onclick=()=>addControl(i)
 $('#palette').append(button)
})
$('#designer').onclick=openDesigner
$('#edit').addEventListener('click',()=>{
 if(resume&&!editing)openDesigner()
})
showFace()
if(location.hash==='#designer')openDesigner()
$('#layout').onclick=()=>{preview=false;draw()}
$('#preview').onclick=()=>{preview=true;draw()}
$('#undo').onclick=()=>travel(back,forward)
$('#redo').onclick=()=>travel(forward,back)
$('#cancel').onclick=()=>studio.close()
$('#save').onclick=saveScreen
