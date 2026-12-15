// [STUDIO-INSTRUMENT-MODULATION] Time-aligned route inspection in the design fixture.
const matrix=document.createElement('div')
matrix.id='matrix'
studio.insertBefore(matrix,studio.querySelector('footer'))
matrix.innerHTML=`<aside><h3>Control</h3><label>Screen label<select id="controlPick"></select></label>
<h3>Macro</h3><div class="row"><b id="macroName"></b><output id="macroValue"></output></div>
<input type="range" id="baseAmount" aria-label="Macro amount">
<p id="sourceInfo"></p><h3>Module parameters</h3><div id="destinations"></div>
<div id="newTarget"><label>Add parameter<select id="spare"></select></label></div>
<h3>Base mapping</h3><div class="row"><label>From<input type="number" id="low"></label><label>To<input type="number" id="high"></label></div>
<label>Curve<select id="curve"><option value=".5">Root</option><option value="1">Linear</option><option value="2">Square</option></select></label>
<button id="unlink">Remove target</button>
</aside>
<div id="scope">
<div class="row"><div><div id="pathLabel"></div><h2 id="targetName"></h2></div><button id="run">▶ Play trace</button></div>
<div class="readings"></div>
<canvas id="trace" width="1500" height="400" aria-label="Result over time and base value"></canvas>
<input aria-label="Inspect time" type="range" id="time" min="0" max="1" step="0.00001" value=".375">
<div class="row"><small>0 s</small><span id="current" class="chip"></span><small id="endTime"></small></div>
<div class="row"><b>Modulation depth</b><button id="isolate">Base only</button></div>
<div id="weights"></div>
<p id="rangeNote"></p></div>
<aside>
<h3 class="violet">LFO 1 · bipolar</h3>
<div class="row"><label>Shape<select id="shape"><option>Sine</option><option>Triangle</option><option>Square</option></select></label>
<label>Rate · Hz<input id="rate" type="number" min=".1" max="20" step=".1" value="1.5"></label></div>
<h3 class="green">Audio → control</h3>
<p id="fileName">Example · input transients</p>
<input type="file" id="sourceFile" accept="audio/*"><button id="loadAudio">Load audio…</button><button id="clearAudio" hidden>Reset</button>
<p>First channel · up to four seconds · local processing</p>
<label>Detector<select id="detector"><option>Peak follower</option><option>RMS follower</option><option>Signed waveform</option></select></label>
<div id="times" class="row"><label>Attack · ms<input id="attack" type="number" min="0" max="5000" value="6"></label>
<label>Release · ms<input id="release" type="number" min="1" max="10000" value="180"></label></div>
<div class="row"><label for="sensitivity">Sensitivity</label><output id="gainValue">1.5×</output></div>
<input id="sensitivity" type="range" min="0" max="8" step=".1" value="1.5">
<h3>Source detail</h3><p id="detail"></p></aside>`
const extra=[[2,'Feedback',0,95,'%'],[3,'Decay',100,5000,' ms'],[1,'Gain',-24,12,' dB']]
const catalog=[...targets.flat(),...extra]
const bounds=new Map(catalog.map(t=>[t,[Math.min(t[2],t[3]),Math.max(t[2],t[3])]]))
bounds.set(targets[0][0],[20,20000])
bounds.set(targets[0][1],[0,100])
const sourceNames=['LFO 1','Audio follower'],colors=['#c09aff','#61ead2']
const routes=new Map(catalog.map((t,i)=>[t,[i===0?1200:0,i===0?-1800:0]]))
let owner=0,dest=targets[0][0],solo=false,running=false,frame,rate=48000,audioData,envelope,phase=0
const limit=(n,a,b)=>Math.min(b,Math.max(a,n))
const num=n=>Number(n.toFixed(2)).toLocaleString('en-US')
const duration=()=>audioData.length/rate
const unit=n=>num(n)+dest[4]
const sourceValue=(s,t)=>s===0?oscillator(t):envelope[Math.min(envelope.length-1,Math.floor(t*rate))]
function oscillator(t){
 const cycle=(t*phase)%1
 return [Math.sin(cycle*2*Math.PI),1-4*Math.abs(cycle-.5),cycle<.5?1:-1][shape]
}
let shape=0
function example(){
 rate=48000
 audioData=Float32Array.from({length:rate*4},(_,j)=>{
  const t=j/rate
  return Math.sin(2*Math.PI*143*t)*Math.exp(-18*(t%.8))*(.55+.24*Math.cos(t*5))
 })
 $('#fileName').textContent='Example · input transients'
 $('#clearAudio').hidden=true
}
async function loadFile(){
 const file=$('#sourceFile').files[0]
 if(!file)return
 try{
  if(file.size>24*1024*1024)throw Error()
  const context=new OfflineAudioContext(1,1,48000)
  const decoded=await context.decodeAudioData(await file.arrayBuffer())
  rate=decoded.sampleRate
  audioData=decoded.getChannelData(0).slice(0,rate*4)
  $('#fileName').textContent=file.name
  $('#clearAudio').hidden=false
  processAudio()
 }catch{note('Could not decode audio. Try a shorter WAV under 24 MB. Previous source kept.')}
 $('#sourceFile').value=''
}
function processAudio(){
 const mode=$('#detector').selectedIndex
 $('#times').hidden=mode===2
 const gain=+$('#sensitivity').value
 $('#gainValue').textContent=gain+'×'
 const coeff=ms=>ms?Math.exp(-1000/(rate*ms)):0
 const attack=coeff(+$('#attack').value),release=coeff(+$('#release').value),window=coeff(10)
 let mean=0,held=0
 envelope=audioData.map(sample=>{
  if(mode===2)return limit(sample*gain,-1,1)
  mean=window*mean+(1-window)*sample*sample
  const detected=mode===1?Math.sqrt(mean):Math.abs(sample)
  const c=detected>held?attack:release
  held=c*held+(1-c)*detected
  return Math.min(1,held*gain)
 })
 $('#detail').textContent=['Absolute peak → smoothed 0–1.','10 ms RMS → smoothed 0–1.','Sample → bipolar −1…+1. Proposed audio-rate adapter.'][mode]
 sourceNames[1]=mode===2?'Audio waveform':'Audio follower'
 refreshScope()
}
function plot(canvas,series,min,max,cursor){
 const ctx=canvas.getContext('2d'),w=canvas.width,h=canvas.height
 ctx.clearRect(0,0,w,h)
 ctx.strokeStyle='#332d45'
 ctx.lineWidth=1
 for(let y=0;y<h;y+=h/6)ctx.strokeRect(0,y,w,h/6)
 for(let x=0;x<w;x+=w/8)ctx.strokeRect(x,0,w/8,h)
 for(const [value,color,dash] of series){
  ctx.beginPath()
  ctx.strokeStyle=color
  ctx.setLineDash(dash?[10,8]:[])
  ctx.lineWidth=3
  for(let x=0;x<w;x++){
   const y=h-(value(duration()*x/w)-min)*h/(max-min)
   if(!x)ctx.moveTo(x,y)
   else ctx.lineTo(x,y)
  }
  ctx.stroke()
 }
 ctx.setLineDash([])
 ctx.fillStyle='#fff'
 ctx.fillRect(Math.min(w-2,cursor*w),0,2,h)
}
const depths=()=>routes.get(dest)
const base=()=>dest[2]+(dest[3]-dest[2])*(values[owner]/100)**(dest[5]??1)
const contribution=(s,t)=>solo||isOff(s)?0:sourceValue(s,t)*depths()[s]
const raw=t=>base()+contribution(0,t)+contribution(1,t)
const finalAt=t=>limit(raw(t),...bounds.get(dest))
const isOff=s=>!!depths()['mute'+s]
function refreshScope(){
 if(!dest||!studio.classList.contains('routing'))return
 phase=+$('#rate').value
 shape=$('#shape').selectedIndex
 const fraction=+$('#time').value,t=fraction*duration()
 const [lo,hi]=bounds.get(dest)
 const span=depths().reduce((a,b)=>a+Math.abs(b),0)||.1*(hi-lo)
 const min=Math.max(lo,base()-1.1*span),max=Math.min(hi,base()+1.1*span)
 plot($('#trace'),[[base,'#ff9356',true],[finalAt,'#f4eeff']],min,max,fraction)
 $('#current').textContent=num(t)+' s  ·  '+unit(finalAt(t))
 $('#endTime').textContent=num(duration())+' s'
 $('#macroValue').textContent=display(owner)
 $('#rangeNote').textContent='Display '+unit(min)+' – '+unit(max)+'   ·   Limits '+unit(lo)+' – '+unit(hi)+(raw(t)!==finalAt(t)?'   ·   Clamped here':'')
 showContributions(t,fraction)
}
function showContributions(t,fraction){
 const amounts=[base(),contribution(0,t),contribution(1,t),finalAt(t)]
 const labels=['Base','LFO 1','Audio','Result']
 $('.readings').innerHTML=amounts.map((v,i)=>`<div class="${['gold','violet','green',''][i]}"><small>${labels[i]}</small><b>${i>0&&i<3&&v>0?'+':''}${unit(v)}</b></div>`).join('')
 matrix.querySelectorAll('.strip-line').forEach((line,s)=>{
  line.classList.toggle('off',isOff(s)||solo)
  line.querySelector('b').textContent=sourceNames[s]
  line.querySelector('output').textContent=unit(depths()[s])
  plot(line.querySelector('canvas'),[[time=>sourceValue(s,time),colors[s]]],-1.1,1.1,fraction)
 })
}
function sourceRow(name,s){
 const [lo,hi]=bounds.get(dest),range=hi-lo
 const line=document.createElement('div')
 line.className='strip-line'
 line.innerHTML=`<div class="row"><b style="color:${colors[s]}">${name}</b><div><button class="invert">Invert</button> <button class="mute">${isOff(s)?'Enable':'Bypass'}</button> <button class="clear">Clear</button></div></div>
 <div class="weight"><canvas width="380" height="84"></canvas><input type="range" aria-label="${name} depth" min="${-range}" max="${range}" step="any" value="${depths()[s]}" style="accent-color:${colors[s]}"><output></output></div>`
 const change=v=>{depths()[s]=v;line.querySelector('input').value=v;refreshScope()}
 line.querySelector('input').oninput=e=>change(+e.target.value)
 line.querySelector('.invert').onclick=()=>change(-depths()[s])
 line.querySelector('.clear').onclick=()=>change(0)
 line.querySelector('.mute').onclick=()=>{depths()['mute'+s]=!isOff(s);rebuild()}
 $('#weights').append(line)
}
function rebuild(){
 $('#targetName').textContent=title(dest)
 $('#pathLabel').textContent='Control · '+($('#controlPick').selectedOptions[0]?.textContent||'')+'  →  Macro · '+names[owner]
 $('#macroName').textContent=names[owner]
 $('#baseAmount').step=step(owner)
 $('#baseAmount').value=values[owner]
 $('#sourceInfo').textContent='MIDI CC '+cc[owner]+' · OSC /track/3/instrument/'+names[owner].toLowerCase()
 $('#destinations').replaceChildren()
 targets[owner].forEach(t=>{
  const button=document.createElement('button')
  button.className='choice'+(t===dest?' active':'')
  button.textContent=title(t)
  button.onclick=()=>{dest=t;rebuild()}
  $('#destinations').append(button)
 })
 mapping()
 $('#weights').replaceChildren()
 sourceNames.forEach(sourceRow)
 refreshScope()
}
const title=t=>modules[t[0]]+' · '+t[1]
function mapping(){
 const [lo,hi]=bounds.get(dest)
 for(const [field,j] of [['#low',2],['#high',3]]){
  Object.assign($(field),{min:lo,max:hi,value:dest[j],step:'any'})
  $(field).onchange=e=>{
   if(e.target.value===''||!e.target.validity.valid){e.target.value=dest[j];note('Outside the declared range. Previous mapping kept.');return}
   dest[j]=+e.target.value
   refreshScope()
  }
 }
 $('#curve').value=dest[5]??1
 $('#unlink').disabled=targets[owner].length===1
 $('#spare').replaceChildren(new Option('Choose target…',''))
 catalog.forEach((t,i)=>{
  if(!targets.flat().includes(t))$('#spare').add(new Option(title(t),i))
 })
}
function openRoutes(){
 preview=false
 studio.classList.remove('preview')
 studio.classList.add('routing')
 for(const id of ['layout','routes','preview'])$('#'+id).setAttribute('aria-pressed',id==='routes')
 owner=items[current]?.macro??0
 if(owner<0)owner=0
 $('#controlPick').replaceChildren()
 names.forEach((name,i)=>{
  const control=items.find(o=>o.macro===i)
  $('#controlPick').add(new Option(control?.label||'Device · '+id(i),i,false,i===owner))
 })
 dest=targets[owner][0]
 rebuild()
 note('Drag across the trace to inspect a sample. The dashed line is the macro base. Modulation edits apply to the patch immediately.')
}
function stopTrace(){
 running=false
 cancelAnimationFrame(frame)
 $('#run').textContent='▶ Play trace'
}
function runTrace(){
 if(running){stopTrace();return}
 running=true
 $('#run').textContent='Ⅱ Pause'
 const start=performance.now()-1000*duration()*+$('#time').value
 function tick(now){
  if(!studio.open||!studio.classList.contains('routing')){stopTrace();return}
  $('#time').value=((now-start)/1000/duration())%1
  refreshScope()
  frame=requestAnimationFrame(tick)
 }
 frame=requestAnimationFrame(tick)
}
$('#trace').onpointerdown=e=>{
 stopTrace()
 const b=e.currentTarget
 b.setPointerCapture(e.pointerId)
 b.onpointermove=move=>{
  $('#time').value=limit((move.clientX-b.getBoundingClientRect().left)/b.clientWidth,0,1)
  refreshScope()
 }
 b.onpointermove(e)
 b.onlostpointercapture=()=>b.onpointermove=null
}
$('#routes').onclick=openRoutes
$('#controlPick').onchange=e=>{owner=+e.target.value;dest=targets[owner][0];rebuild()}
$('#curve').onchange=e=>{dest[5]=+e.target.value;refreshScope()}
$('#spare').onchange=e=>{
 if(!e.target.value)return
 dest=catalog[+e.target.value]
 targets[owner].push(dest)
 rebuild()
}
$('#unlink').onclick=()=>{
 if(targets[owner].length===1)return
 targets[owner].splice(targets[owner].indexOf(dest),1)
 dest=targets[owner][0]
 rebuild()
}
$('#isolate').onclick=e=>{
 solo=!solo
 e.target.textContent=solo?'Restore sources':'Base only'
 refreshScope()
}
$('#time').oninput=()=>{stopTrace();refreshScope()}
$('#run').onclick=runTrace
$('#baseAmount').oninput=e=>{update(owner,+e.target.value);refreshScope()}
$('#loadAudio').onclick=()=>$('#sourceFile').click()
$('#sourceFile').onchange=loadFile
$('#clearAudio').onclick=()=>{example();processAudio()}
for(const id of ['shape','rate','attack','release','detector','sensitivity']){
 $('#'+id).onchange=e=>{
  if(!e.target.validity.valid||e.target.value===''){e.target.value=e.target.defaultValue;note('Outside the supported range. Restored the default.')}
  processAudio()
 }
}
example()
processAudio()
if(location.hash==='#modulation'){openDesigner();openRoutes()}
