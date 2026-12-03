///|
extern "js" fn text(id : String, value : String) =
  #|(id,value)=>{document.getElementById(id).textContent=value}

///|
extern "js" fn value(id : String) -> String =
  #|id=>document.getElementById(id).value

///|
extern "js" fn clear(id : String) =
  #|id=>document.getElementById(id).replaceChildren()

///|
extern "js" fn on_input(id : String, callback : () -> Unit) =
  #|(id,cb)=>document.getElementById(id).addEventListener('input',()=>cb())

///|
extern "js" fn on_click(id : String, callback : () -> Unit) =
  #|(id,cb)=>document.getElementById(id).addEventListener('click',()=>cb())

///|
extern "js" fn file_input(callback : (String) -> Unit, error : () -> Unit) =
  #|(cb,error)=>document.getElementById('report-file').addEventListener('change',async e=>{const f=e.target.files[0];if(!f)return;if(f.size>16777216){error();return}try{cb(await f.text())}catch(_){error()}})

///|
extern "js" fn row(
  id : String,
  status : String,
  repetition : Int32,
  elapsed : Int32,
  index : Int32,
  selected : (Int32) -> Unit,
) =
  #|(id,status,repeat,elapsed,index,cb)=>{const tr=document.createElement('tr');for(const v of [id,status,String(repeat),String(elapsed)+' ms']){const td=document.createElement('td');td.textContent=v;tr.append(td)}tr.children[1].className='status '+status;const td=document.createElement('td'),b=document.createElement('button');b.textContent='Inspect';b.className='inspect';b.addEventListener('click',()=>cb(index));td.append(b);tr.append(td);document.getElementById('rows').append(tr)}

///|
extern "js" fn bar(label : String, count : Int32, percent : Double) =
  #|(label,count,percent)=>{const d=document.createElement('div');d.className='bar-row';const l=document.createElement('span');l.textContent=label;const track=document.createElement('div');track.className='track';const fill=document.createElement('div');fill.className='fill';fill.style.width=Math.max(0,Math.min(100,percent))+'%';track.append(fill);const n=document.createElement('b');n.textContent=String(count);d.append(l,track,n);document.getElementById('histogram').append(d)}
