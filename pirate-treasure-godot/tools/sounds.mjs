// Works out every sound and song into art/sounds/, with the synthesiser in tools/sounds.html and a hidden Chromium.
// Needs chromium and ffmpeg. Run it again only when a sound changes, then tools/bake.sh.
import {createServer} from 'node:http';import {readFileSync,writeFileSync,mkdirSync,mkdtempSync,rmSync} from 'node:fs';
import {spawn,execFileSync} from 'node:child_process';import {homedir} from 'node:os';import {join} from 'node:path';
const here=new URL('.',import.meta.url).pathname,out=join(here,'../art/sounds');mkdirSync(out,{recursive:true});
const prof=mkdtempSync(join(homedir(),'.cache/pt-sounds-'));let b;
const end=code=>{b?.kill();s.close();setTimeout(()=>{rmSync(prof,{recursive:true,force:true});process.exit(code)},500)};
const s=createServer((q,r)=>{if(q.method=='GET'){r.setHeader('content-type','text/html');return r.end(q.url=='/'?readFileSync(join(here,'sounds.html')):'')}
 const a=[];q.on('data',c=>a.push(c)).on('end',()=>{r.end();const d=Buffer.concat(a),n=q.url.slice(1);
  if(n=='done'){if(d.length)console.error(String(d));else console.log('done');return end(d.length?1:0)}
  if(n.startsWith('song_')){const w=join(prof,n);writeFileSync(w,d);execFileSync('ffmpeg',['-v','error','-y','-i',w,'-c:a','libvorbis','-q:a','4',join(out,n.replace('song_','').replace('.wav','.ogg'))])}
  else if(n=='loud.json'){let was={};try{was=JSON.parse(readFileSync(join(out,n)))}catch{}writeFileSync(join(out,n),JSON.stringify({...was,...JSON.parse(d)},null,1)+'\n')}
  else writeFileSync(join(out,n),d)})}).listen(0,'127.0.0.1',()=>{
 b=spawn('chromium',['--headless=new','--mute-audio','--no-first-run',`--user-data-dir=${prof}`,`http://127.0.0.1:${s.address().port}/`],{stdio:'ignore'})});
setTimeout(()=>{console.error('took too long');end(1)},100000).unref();
