// [DAW-CONTROLS-DIAL] All surfaces feed this renderer a normalized amount.
function paintControl(element,amount){
 const style=element.style
 style.setProperty('--sweep',270*amount+'deg')
 style.setProperty('--throw',40-80*amount+'%')
 style.setProperty('--amount',100*amount+'%')
 element.classList.toggle('lit',amount>0)
}
function dragAmount(button,event,start,span,set,horizontal=false){
 button.setPointerCapture(event.pointerId)
 const pos=e=>horizontal?e.clientX:-e.clientY
 let last=pos(event),amount=start
 button.onpointermove=move=>{
  amount+=(pos(move)-last)*span/(move.shiftKey?1800:180)
  set(amount)
  last=pos(move)
 }
 button.onlostpointercapture=()=>button.onpointermove=null
}
