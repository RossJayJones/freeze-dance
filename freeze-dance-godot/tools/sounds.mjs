// Works out the sound effects into art/sounds/, and the stand-in tunes into art/standin/, with the synthesiser in
// tools/sounds.html and a hidden Chromium. Needs chromium and ffmpeg. Run it again only when a sound changes, then tools/bake.sh.
import {createServer} from 'node:http';import {readFileSync,writeFileSync,mkdirSync,mkdtempSync,rmSync} from 'node:fs';
import {spawn,execFileSync} from 'node:child_process';import {homedir} from 'node:os';import {join} from 'node:path';
const here=new URL('.',import.meta.url).pathname,out=join(here,'../art/sounds'),songs=join(here,'../art/standin');for(const d of[out,songs])mkdirSync(d,{recursive:true});
const prof=mkdtempSync(join(homedir(),'.cache/sounds-'));let b;
const end=code=>{b?.kill();s.close();setTimeout(()=>{rmSync(prof,{recursive:true,force:true});process.exit(code)},700)};
const s=createServer((q,r)=>{if(q.method=='GET'){r.setHeader('content-type','text/html');return r.end(q.url=='/'?readFileSync(join(here,'sounds.html')):'')}
 const a=[];q.on('data',c=>a.push(c)).on('end',()=>{r.end();const d=Buffer.concat(a),n=q.url.slice(1);
  if(n=='done'){if(d.length)console.error(String(d));else console.log('done');return end(d.length?1:0)}
  if(n.startsWith('song_')){const w=join(prof,n);writeFileSync(w,d);execFileSync('ffmpeg',['-v','error','-y','-i',w,'-c:a','libvorbis','-q:a','4',join(songs,n.slice(5).replace('.wav','.ogg'))])}
  else writeFileSync(join(n.endsWith('.json')?songs:out,n),d)})}).listen(0,'127.0.0.1',()=>{
 b=spawn('chromium',['--headless=new','--mute-audio','--no-first-run',`--user-data-dir=${prof}`,`http://127.0.0.1:${s.address().port}/`],{stdio:'ignore'})});
setTimeout(()=>{console.error('took too long');end(1)},100000).unref();
