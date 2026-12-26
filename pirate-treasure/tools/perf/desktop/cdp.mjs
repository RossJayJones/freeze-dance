import fs from 'fs';import {spawn,execSync} from 'child_process';
export const sleep=ms=>new Promise(r=>setTimeout(r,ms));
export async function open(url,{port=9371,w=960,h=540,dsf=2,pre=''}={}){
 try{execSync('pkill -f "port='+port+' "; sleep 0.5')}catch{}
 const dir='/tmp/pt-perf-prof'+port;fs.rmSync(dir,{recursive:true,force:true});
 const p=spawn('chromium',['--headless=new','--remote-debugging-port='+port+' ','--user-data-dir='+dir,'--autoplay-policy=no-user-gesture-required','--no-first-run','--disable-gpu','--disable-background-timer-throttling','--disable-renderer-backgrounding','--disable-backgrounding-occluded-windows','about:blank'],{stdio:'ignore'});
 let j;for(let i=0;i<60;i++){try{j=await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();if(j.find(x=>x.type=='page'))break}catch{}await sleep(200)}
 const t=j.find(x=>x.type=='page');const ws=new WebSocket(t.webSocketDebuggerUrl);await new Promise(r=>ws.onopen=r);let id=0;const pend={};const logs=[];
 ws.onmessage=m=>{const d=JSON.parse(m.data);if(d.method=='Runtime.exceptionThrown'){const e=d.params.exceptionDetails;logs.push('EXC '+(e.exception?.description||e.text).slice(0,500))}
  if(d.method=='Runtime.consoleAPICalled'&&['error','warning'].includes(d.params.type))logs.push('CON '+d.params.args.map(a=>a.value??a.description).join(' ').slice(0,300));
  if(pend[d.id]){pend[d.id](d.result||d.error);delete pend[d.id]}};
 const C=(method,params={})=>new Promise(r=>{pend[++id]=r;ws.send(JSON.stringify({id,method,params}))});
 await C('Runtime.enable');await C('Page.enable');await C('Page.bringToFront');await C('Emulation.setFocusEmulationEnabled',{enabled:true});
 await C('Emulation.setDeviceMetricsOverride',{width:w,height:h,deviceScaleFactor:dsf,mobile:false});
 if(pre)await C('Page.addScriptToEvaluateOnNewDocument',{source:pre});
 await C('Page.navigate',{url});
 const ev=async e=>{const r=await C('Runtime.evaluate',{expression:e,returnByValue:true,awaitPromise:true});if(r.exceptionDetails)throw Error(JSON.stringify(r.exceptionDetails).slice(0,400));return r.result?.value};
 const shot=async f=>{const s=await C('Page.captureScreenshot');fs.writeFileSync(f,Buffer.from(s.data,'base64'))};
 const key=async(k,hold=40)=>{const code={ArrowLeft:37,ArrowUp:38,ArrowRight:39,ArrowDown:40,Enter:13,Escape:27}[k];
  await C('Input.dispatchKeyEvent',{type:'rawKeyDown',key:k,code:k,windowsVirtualKeyCode:code});await sleep(hold);await C('Input.dispatchKeyEvent',{type:'keyUp',key:k,code:k,windowsVirtualKeyCode:code})};
 return{C,ev,shot,key,logs,close:()=>{try{ws.close()}catch{};p.kill()}}}
