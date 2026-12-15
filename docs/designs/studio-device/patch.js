// [DAW-MODULATORS] Control signals come from modules on the same patch as the audio path.
const boardHost=$('#graph')
const extra=[[2,'Feedback',0,95,'%'],[3,'Decay',100,5000,' ms'],[1,'Gain',-24,12,' dB']]
const catalog=[...targets.flat(),...extra]
const bounds=new Map(catalog.map(t=>[t,[Math.min(t[2],t[3]),Math.max(t[2],t[3])]]))
bounds.set(targets[0][0],[20,20000])
bounds.set(targets[0][1],[0,100])
const limit=(n,a,b)=>Math.min(b,Math.max(a,n))
const num=n=>Number(n.toFixed(2)).toLocaleString('en-US')
const title=t=>modules[t[0]]+' · '+t[1]
const ownerOf=t=>targets.findIndex(group=>group.includes(t))
function base(t){
 const i=ownerOf(t)
 return i<0?t[2]:t[2]+(t[3]-t[2])*(values[i]/100)**(t[5]??1)
}
const cables=[new Map([[catalog[0],1200]]),new Map([[catalog[1],24]]),new Map([[catalog[0],-1800]])]
const modNames=['LFO 1','ADSR 1','Envelope follower']
const ink=['#ff9356','#61ead2','#bf99ff']
const sources=['FM voice','Filter','Delay','Short room','Audio Output','LFO 1','ADSR 1','Envelope follower','MIDI notes','Audio Input']
const points=[[16,42],[218,42],[420,42],[622,42],[824,42],[16,408],[410,408],[797,408],[410,597],[797,597]]
let rate=48000,audioData,envelope,inspecting=1,dest=catalog[0],pending=-1,cursor=.375
const duration=()=>audioData.length/rate
const cfg={shape:0,speed:1.5,attack:6,release:180,gain:1.5,mode:0,a:60,d:240,s:.5,r:320}
let fileName='Example · input transients'
function signal(s,t){
 if(s===2)return envelope[Math.min(envelope.length-1,Math.floor(t*rate))]
 if(s===1){
  const ms=t*1000%1600
  if(ms<cfg.a)return ms/cfg.a
  if(ms<cfg.a+cfg.d)return 1-(1-cfg.s)*(ms-cfg.a)/cfg.d
  return ms<900?cfg.s:cfg.s*Math.max(0,1-(ms-900)/cfg.r)
 }
 const cycle=t*cfg.speed%1
 return [Math.sin(cycle*2*Math.PI),1-4*Math.abs(cycle-.5),cycle<.5?1:-1][cfg.shape]
}
function finalAt(target,t){
 const sum=cables.reduce((v,wire,s)=>v+(wire.get(target)||0)*signal(s,t),base(target))
 return limit(sum,...bounds.get(target))
}
function example(){
 rate=48000
 audioData=Float32Array.from({length:rate*4},(_,j)=>{
  const t=j/rate
  return Math.sin(2*Math.PI*143*t)*Math.exp(-18*(t%.8))*(.55+.24*Math.cos(t*5))
 })
 fileName='Example · input transients'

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
  fileName=file.name

  processAudio();drawPatch()
 }catch{$('#hint').textContent=('Could not decode audio. Try a shorter WAV under 24 MB. Previous source kept.')}
 if($('#sourceFile'))$('#sourceFile').value=''
}
function processAudio(){
 const {mode,gain}=cfg
 const coeff=ms=>ms?Math.exp(-1000/(rate*ms)):0
 const attack=coeff(cfg.attack),release=coeff(cfg.release),window=coeff(10)
 let mean=0,held=0
 envelope=audioData.map(sample=>{
  mean=window*mean+(1-window)*sample*sample
  const detected=mode===1?Math.sqrt(mean):Math.abs(sample)
  const c=detected>held?attack:release
  held=c*held+(1-c)*detected
  return Math.min(1,held*gain)
 })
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
function add(parent,tag,cls,text){
 const el=document.createElement(tag)
 el.className=cls
 if(text!==undefined)el.textContent=text
 parent.append(el)
 return el
}
function port(el,x,y,color,label){
 const socket=add(el,'button','port')
 socket.style.cssText=`left:${x}px;top:${y}px;--port:${color}`
 socket.setAttribute('aria-label',label)
 socket.title=label
 return socket
}
function moduleBox(name,n){
 const el=add($('#board'),'div','module'+(inspecting===n?' active':''))
 const [x,y]=points[n]
 el.style.cssText=`left:${x}px;top:${y}px`
 const head=add(el,'button','name')
 const type=['Instrument','Processor','Effect','Effect','Output','Modulator','Modulator','Modulator','Event input','Audio source'][n]
 add(head,'small','',type).style.color=ink[n>=5&&n<=7?1:n===8?2:0]
 head.append(name)
 head.onclick=()=>{inspecting=n;pending=-1;dest=catalog.find(t=>t[0]===n)||dest;drawPatch()}
 if(n<=4)audioBox(el,n)
 else if(n<=7)modBox(el,n-5)
 else inputBox(el,n)
}
function audioBox(el,n){
 if(n>0)port(el,0,34,ink[0],'Audio in').onclick=()=>el.firstChild.click()
 if(n<4)port(el,176,34,ink[0],'Audio out').onclick=()=>el.firstChild.click()
 if(n===4)add(el,'div','settings','Stereo · L / R')
 catalog.filter(t=>t[0]===n).forEach(t=>{
  const wired=cables.some(w=>w.has(t))
  const row=add(el,'button','parameter'+(wired?' wired':''),t[1])
  row.dataset.target=catalog.indexOf(t)
  add(row,'output','',num(base(t))+t[4])
  row.onclick=()=>selectParameter(t)
 })
}
function modBox(el,s){
 const out=port(el,88,0,ink[1],'Connect '+modNames[s]+' to a parameter')
 out.classList.add('emit')
 if(pending===s)out.classList.add('armed')
 out.onclick=()=>arm(s)
 const summary=[['Sine','Triangle','Square'][cfg.shape]+' · '+num(cfg.speed)+' Hz','Note gate · '+Math.round(cfg.s*100)+'% sustain',(cfg.mode?'RMS':'Peak')+' · '+num(cfg.release)+' ms release']
 add(el,'div','settings',summary[s])
 const scope=add(el,'canvas','signal')
 scope.width=480;scope.height=130
 scope.id='signal'+s
 scope.onclick=()=>el.firstChild.click()
 if(s>0)port(el,88,el.offsetHeight-2,ink[s===1?2:0],s===1?'Note gate':'Audio in').onclick=()=>el.firstChild.click()
}
function inputBox(el,n){
 port(el,88,0,ink[n===8?2:0],n===8?'Note gate':'Audio out').onclick=()=>el.firstChild.click()
}
function arm(s){
 pending=pending===s?-1:s
 inspecting=5+s
 drawPatch()
}
function selectParameter(t){
 const s=pending
 if(s>=0&&!cables[s].has(t)){
  const [lo,hi]=bounds.get(t)
  cables[s].set(t,(hi-lo)*.1)
 }
 pending=-1
 inspecting=t[0]
 dest=t
 drawPatch()
}
function wire(path,color){
 const line=document.createElementNS('http://www.w3.org/2000/svg','path')
 line.setAttribute('d',path)
 line.setAttribute('stroke',color)
 line.setAttribute('stroke-width',3)
 line.setAttribute('fill','none')
 $('#cables').append(line)
}
function cable(s,t,depth,lane){
 const [x,y]=points[s+5],row=$('[data-target="'+catalog.indexOf(t)+'"]')
 const [tx,ty]=points[t[0]]
 const endX=tx+(s===2?178:0),endY=ty+row.offsetTop+row.offsetHeight/2+1
 const ax=x+89,ay=y,dir=s===2?1:-1
 const bend=324+lane*30,side=endX+dir*13
 wire(`M${ax} ${ay} V${bend+10} Q${ax} ${bend} ${ax+Math.sign(side-ax)*10} ${bend} H${side+Math.sign(ax-side)*8} Q${side} ${bend} ${side} ${bend-8} V${endY+8} Q${side} ${endY} ${endX} ${endY}`,ink[1])
 port(row.parentElement,endX-tx-1,endY-ty-1,ink[1],title(t)).onclick=()=>selectParameter(t)
 const tag=add($('#board'),'button','amount',(depth>0?'+':'')+num(depth)+t[4])
 tag.style.cssText=`left:${(ax+side)/2}px;top:${bend}px`
 tag.onclick=()=>selectParameter(t)
}
function drawPatch(){
 boardHost.innerHTML='<div id="viewport"><div id="board"><svg id="cables"></svg></div></div><aside id="detail"></aside>'
 $('#board').classList.toggle('connect',pending>=0)
 sources.forEach(moduleBox)
 for(let i=0;i<4;i++)wire(`M${points[i][0]+178} 77 h24`,ink[0])
 for(const i of [8,9])wire(`M${points[i][0]+89} 597 v-45`,ink[i===8?2:0])
 let lane=0
 cables.forEach((w,s)=>w.forEach((depth,t)=>cable(s,t,depth,lane++%3)))
 const legend=add($('#board'),'div','legend')
 ;['Audio','Control','Note gate'].forEach((label,i)=>add(legend,'span','',label).style.setProperty('--port',ink[i]))
 $('#hint').textContent=pending<0?'Select a module or cable. Click a mint output, then a parameter to connect it.':'Choose a parameter for '+modNames[pending]+'. Click the output again to cancel.'
 drawDetails()
 paintSignals()
}
function paintSignals(){
 for(let s=0;s<3;s++)plot($('#signal'+s),[[t=>signal(s,t),ink[1]]],s===0?-1.1:-.1,1.1,cursor)
 if(!$('#inspectTrace'))return
 const span=cables.reduce((sum,w)=>sum+Math.abs(w.get(dest)||0),0)||1
 plot($('#inspectTrace'),[[()=>base(dest),ink[0],true],[t=>finalAt(dest,t),'#fff']],base(dest)-span*1.1,base(dest)+span*1.1,cursor)
 $('#sum').textContent=num(finalAt(dest,cursor*duration()))+dest[4]
 $('#moment').textContent=num(cursor*duration())+' s'
 cables.forEach((w,s)=>{
  if(w.has(dest))$('#delta'+s).textContent=num(signal(s,cursor*duration())*w.get(dest))+dest[4]
 })
}
function setting(label,key,min,max,unit){
 const row=add($('#detail'),'div','row pair')
 add(row,'span','',label)
 const b=add(row,'button','dial'),value=add(row,'output','')
 b.setAttribute('aria-label',label)
 b.setAttribute('role','slider')
 function set(n){
  cfg[key]=limit(n,min,max)
  paintControl(b,(cfg[key]-min)/(max-min))
  value.textContent=num(cfg[key])+unit
  b.setAttribute('aria-valuetext',value.textContent)
  if(inspecting===7)processAudio()
  paintSignals()
 }
 set(cfg[key])
 b.onpointerdown=e=>dragAmount(b,e,cfg[key],max-min,set)
 b.onpointerup=()=>drawPatch()
 b.onkeydown=e=>{if(['ArrowUp','ArrowDown'].includes(e.key))set(cfg[key]+(e.key==='ArrowUp'?1:-1)*(max-min)/100)}
}
function modDetails(s){
 const detail=$('#detail')
 if(s!==1){
  const sel=add(detail,'select','')
  sel.setAttribute('aria-label',s?'Detector':'Wave shape')
  const key=s?'mode':'shape'
  ;(s?['Peak','RMS']:['Sine','Triangle','Square']).forEach((v,i)=>sel.add(new Option(v,i,false,cfg[key]===i)))
  sel.onchange=()=>{cfg[key]=+sel.value;processAudio();drawPatch()}
 }
 if(s===0)setting('Rate','speed',.1,20,' Hz')
 if(s===1){
  setting('Attack','a',1,400,' ms');setting('Decay','d',1,480,' ms')
  setting('Sustain','s',0,1,'');setting('Release','r',1,700,' ms')
 }
 if(s===2){setting('Attack','attack',0,250,' ms');setting('Release','release',1,1000,' ms');setting('Sensitivity','gain',0,8,'×')}
 add(detail,'h3','','Control output')
 cables[s].forEach((depth,t)=>add(detail,'button','row',title(t)+' · '+num(depth)+t[4]).onclick=()=>selectParameter(t))
 add(detail,'button','',pending===s?'Cancel connection':'Connect parameter…').onclick=()=>arm(s)
}
function targetDetails(){
 const detail=$('#detail'),i=ownerOf(dest)
 add(detail,'h3','',dest[1]+' · base')
 const readout=add(detail,'div','row',i<0?'Manual':names[i]+' · '+display(i))
 add(readout,'output','',num(base(dest))+dest[4])
 const trace=add(detail,'canvas','')
 Object.assign(trace,{id:'inspectTrace',width:800,height:320})
 const range=add(detail,'input','')
 Object.assign(range,{type:'range',min:0,max:1,step:.00001,value:cursor})
 range.setAttribute('aria-label','Inspect time')
 range.oninput=()=>{cursor=+range.value;paintSignals()}
 const line=add(detail,'div','row')
 add(line,'span','').id='moment'
 add(line,'output','result').id='sum'
 add(detail,'h3','','Incoming control signals')
 cables.forEach((w,s)=>{if(w.has(dest))depthSetting(w,s)})
 const available=modNames.filter((name,s)=>!cables[s].has(dest))
 if(available.length)connectMenu(detail,available)
}
function depthSetting(w,s){
 const row=add($('#detail'),'div','wire')
 add(row,'b','',modNames[s])
 add(row,'output','').id='delta'+s
 const range=add($('#detail'),'input',''),[lo,hi]=bounds.get(dest)
 Object.assign(range,{type:'range',min:lo-hi,max:hi-lo,step:'any',value:w.get(dest)})
 range.setAttribute('aria-label',modNames[s]+' depth')
 const actions=add($('#detail'),'div','row')
 const value=add(actions,'output','',num(w.get(dest))+dest[4])
 range.oninput=()=>{w.set(dest,+range.value);value.textContent=num(+range.value)+dest[4];paintSignals()}
 range.onchange=drawPatch
 add(actions,'button','','Invert').onclick=()=>{w.set(dest,-w.get(dest));drawPatch()}
 add(actions,'button','','Disconnect').onclick=()=>{w.delete(dest);drawPatch()}
}
function connectMenu(detail,available){
 const select=add(detail,'select','')
 select.setAttribute('aria-label','Connect control source')
 select.add(new Option('Connect output…',''))
 available.forEach(name=>select.add(new Option(name,modNames.indexOf(name))))
 select.onchange=()=>{if(select.value!==''){pending=+select.value;selectParameter(dest)}}
}
function drawDetails(){
 const detail=$('#detail'),n=inspecting
 add(detail,'small','',n>=5&&n<=7?'Modulator':'Patch module')
 add(detail,'h2','',sources[n])
 if(n<4)targetDetails()
 else if(n===9||n===7){
  if(n===7)modDetails(2)
  add(detail,'h3','','Audio Input → Envelope follower')
  add(detail,'p','',fileName).id='fileName'
  const file=add(detail,'input','')
  Object.assign(file,{type:'file',accept:'audio/*',id:'sourceFile',onchange:loadFile})
  add(detail,'button','','Load audio…').onclick=()=>file.click()
  add(detail,'p','','First channel · up to four seconds · local processing')
 }else if(n===5||n===6)modDetails(n-5)
 else add(detail,'p','',n===8?'Note gate → ADSR 1. Example gate lasts 900 ms.':'Stereo L / R')
}
example()
processAudio()
if(location.hash==='#patch')$('#patch').click()
// [STUDIO-INSTRUMENT-MACRO] Detaching a base mapping leaves control cables intact.
function bindTargets(i){
 const spare=$('#addTarget')
 catalog.forEach((t,k)=>{
  if(ownerOf(t)<0)spare.add(new Option(title(t),k))
 })
 spare.onchange=()=>{
  if(!spare.value)return
  targets[i].push(catalog[+spare.value])
  choose(i)
 }
 inspector.querySelectorAll('.target').forEach((row,j)=>{
  const target=targets[i][j]
  row.querySelectorAll('input').forEach((input,k)=>bindEndpoint(input,target,k+2))
  row.querySelector('.detach').onclick=()=>{
   targets[i].splice(j,1)
   choose(i)
  }
 })
}
function bindEndpoint(input,target,key){
 const [min,max]=bounds.get(target)
 Object.assign(input,{min,max})
 input.onchange=()=>{
  if(input.value===''||!input.validity.valid){
   input.value=target[key]
   $('#hint').textContent='Use a value between '+min+' and '+max+target[4]+'. The previous value was kept.'
   return
  }
  target[key]=+input.value
  refresh()
 }
}
if(location.hash==='#designer')openDesigner()
