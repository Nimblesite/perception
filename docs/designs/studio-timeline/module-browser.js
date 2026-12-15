const $ = selector=>document.querySelector(selector)
const types=['Sound source','Audio effect','Modulator','Output']
const builtins=[
 'Sine oscillator|0','Wavetable oscillator|0','Additive partials|0','Sample|0',
 'Grain cloud|0|Grains Stereo','Phase operator|02','Exciter|0|Physical','Bowed string|0|Physical',
 'Waveguide string|01|Physical','Resonator|01|Physical','Modal bank|01|Physical',
 'Strike position comb|1|Filter Physical','Loss filter|1|Filter Physical','Allpass dispersion|1|Filter Physical',
 'Low-pass filter|1|Filter','Delay|1|Delay','Fractional delay|1|Delay','FDN reverb|1|Reverb','Waveshaper|1|Distortion',
 'Frequency shifter|1|Pitch','FFT pitch shifter|1|Pitch Spectral','Spectral processor|1|Spectral','Gain|1|Mixing',
 'Mixer|1|Mixing','Modulated stereo gain|1|Mixing Stereo','Panner|1|Mixing Stereo','Mono to stereo|1|Mixing Stereo',
 'Channel split|1|Mixing Stereo','Channel join|1|Mixing Stereo','Channel route|1|Mixing Stereo',
 'LFO modulator|2','ADSR envelope|2','Smoother|2','MIDI note generator|2|Notes','Formula melody|2|Notes',
 'Audio Output|3','Audio Output (stereo)|3|Stereo'
]
const samplePlugins=[
 'Aster|0|Synth','Atom Bells|0|Physical','Chamber|1|Reverb','Cinder|1|Distortion','Contour EQ|1|Filter',
 'Drift Synth|0|Synth','Drum Cell|0|Stereo','Echo Tape|1|Delay','Field Space|1|Reverb','Flux|1|Pitch',
 'Fold|1|Distortion','Granite|0|Grains','Harmonic Gate|1|Spectral','Haze|1|Reverb','Line Step|2|Notes',
 'Orbit|1|Delay','Plate|1|Reverb','Pulse Grid|02|Synth','Room|1|Reverb','Tone Bus|1|Filter'
]
const data=[...catalog(builtins,'Built-in','Perception'),...catalog(samplePlugins,'VST3','Example plug-ins')]
function catalog(rows,origin,maker){
 return rows.map(row=>{
  const [name,kinds,tags='']=row.split('|')
  return {name,origin,maker,kinds:[...kinds].map(k=>types[k]),tags:tags.split(' ').filter(Boolean)}
 })
}
let grouping='Type', recentFirst=false, chosen=new Set(), recent=[], placed=[]
const term=()=>$('#filter').value.trim().toLowerCase()
const terms=e=>[e.origin,...e.kinds,...e.tags]
function matches(entry){
 return [...chosen].every(tag=>terms(entry).includes(tag)) &&
  term().split(/\s+/).every(word=>[entry.name,entry.maker,...terms(entry)].join(' ').toLowerCase().includes(word))
}
function chipBar(host,tags,list){
 $(host).replaceChildren()
 for(const tag of tags){
  const count=list.filter(e=>terms(e).includes(tag)).length
  const b=document.createElement('button')
  b.className='chip'
  b.textContent=tag+' '+count
  b.disabled=!count&&!chosen.has(tag)
  b.setAttribute('aria-pressed',chosen.has(tag))
  b.onclick=()=>{chosen.has(tag)?chosen.delete(tag):chosen.add(tag);render()}
  $(host).append(b)
 }
}
function resultGroup(label,list){
 if(!list.length)return
 const group=document.createElement('details')
 group.open=true
 const summary=document.createElement('summary')
 summary.textContent=label+' · '+list.length
 group.append(summary,...list.map(row))
 $('#results').append(group)
}
function row(entry){
 const b=document.createElement('button')
 b.className='entry'
 b.draggable=true
 const caption=document.createElement('strong')
 caption.textContent=entry.name
 const mark=document.createElement('em')
 mark.textContent=entry.origin==='VST3'?'VST3':''
 const tags=document.createElement('small')
 tags.textContent=[entry.origin==='VST3'?entry.maker:'Built-in',...entry.tags].join(' · ')
 const desc=document.createElement('small')
 desc.className='desc'
 desc.textContent=entry.name==='FDN reverb'?'Adds a diffuse space around the incoming sound.':entry.kinds.join(' · ')
 b.append(mark,caption,tags,desc)
 b.onclick=()=>place(entry)
 b.ondragstart=e=>e.dataTransfer.setData('text/plain',entry.name)
 return b
}
function place(entry,x,y){
 const canvas=$('.canvas'),b=document.createElement('div')
 b.className='module new'
 const taken=(a,c)=>[...canvas.querySelectorAll('.module')].some(n=>Math.abs(a-n.offsetLeft)<196&&Math.abs(c-n.offsetTop)<88)
 if(x===undefined){
  x=42+(placed.length%3)*248
  y=224+Math.floor(placed.length/3)*112
 }
 while(taken(x,y))y+=110
 b.style.cssText=`left:${x}px;top:${y}px`
 const name=document.createElement('b')
 name.textContent=entry.name
 b.append(name)
 canvas.append(b)
 placed.push(b)
 recent=[entry.name,...recent.filter(n=>n!==entry.name)]
 $('footer').textContent=entry.name+' added. Undo removes it.'
}
function render(){
 const list=data.filter(matches)
 list.sort((a,b)=>(recentFirst?(recent.indexOf(a.name)+1||999)-(recent.indexOf(b.name)+1||999):0)||a.name.localeCompare(b.name))
 chipBar('#primary',['Built-in','VST3',...types.slice(0,3)],list)
 chipBar('#fine',['Filter','Delay','Reverb','Distortion','Pitch','Spectral','Physical','Grains','Mixing','Stereo','Notes'],list)
 $('#counter').textContent=list.length+' of '+data.length+' modules'
 $('#results').replaceChildren()
 if(!list.length)$('#results').textContent='No matching modules. Clear filters to see all modules.'
 else if(grouping==='None')resultGroup('Modules',list)
 else if(grouping==='Maker')for(const name of new Set(list.map(e=>e.maker)))resultGroup(name,list.filter(e=>e.maker===name))
 else for(const type of types)resultGroup(type,list.filter(e=>e.kinds.includes(type)))
 document.querySelectorAll('[data-group]').forEach(e=>e.setAttribute('aria-pressed',e.dataset.group===grouping))
}
function toggle(){
 const aside=$('aside')
 aside.hidden=!aside.hidden
 $('main').classList.toggle('closed',aside.hidden)
 $('#toggle').setAttribute('aria-pressed',!aside.hidden)
 if(!aside.hidden)$('#filter').focus()
}
$('#toggle').onclick=toggle
$('#filter').oninput=render
$('#filter').onkeydown=e=>{if(e.key==='ArrowDown')$('.entry')?.focus()}
window.onkeydown=e=>{
 if(e.key==='Escape'&&!$('aside').hidden)toggle()
 if(e.target.matches('.entry')&&['ArrowDown','ArrowUp'].includes(e.key)){
  const rows=[...document.querySelectorAll('.entry')],i=rows.indexOf(e.target)
  rows[Math.max(0,Math.min(rows.length-1,i+(e.key==='ArrowDown'?1:-1)))].focus()
  e.preventDefault()
 }
}
document.querySelectorAll('[data-group]').forEach(b=>b.onclick=()=>{grouping=b.dataset.group;render()})
$('#sort').onclick=()=>{recentFirst=!recentFirst;$('#sort').textContent=recentFirst?'Recently used':'Name';render()}
$('#clear').onclick=()=>{chosen.clear();$('#filter').value='';render();$('#filter').focus()}
$('#undo').onclick=()=>placed.pop()?.remove()
$('.canvas').ondragover=e=>e.preventDefault()
$('.canvas').ondrop=e=>{
 e.preventDefault()
 const entry=data.find(d=>d.name===e.dataTransfer.getData('text/plain'))
 const box=$('.canvas').getBoundingClientRect()
 if(entry)place(entry,Math.max(4,e.clientX-box.left-22),Math.max(4,e.clientY-box.top-22))
}
const context=$('canvas').getContext('2d')
$('canvas').width=1000
$('canvas').height=800
context.strokeStyle='#ff9356'
context.lineWidth=3
for(const [a,b] of [[238,290],[486,538]]){
 context.beginPath()
 context.moveTo(a,145)
 context.lineTo(b,145)
 context.stroke()
}
render()
