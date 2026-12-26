import {open,sleep} from './cdp.mjs';
const res=[];
for(const [port,cp] of [[8766,9382],[8765,9383]]){const b=await open(`http://127.0.0.1:${port}/index.html?levels=local`,{port:cp});await sleep(3000);await b.ev('window.FM?.showing&&FM.skip(),1');await sleep(800);await b.ev('ptTest.setup(0),1');
 const texts=(await import('fs')).readFileSync(new URL('../../../web/levels.md',import.meta.url),'utf8').split('\n').filter(l=>/^- /.test(l)).map(l=>l.slice(2).split(/→|->/)[0].trim());await sleep(1500);
 texts.push('The pot is in the tub and the cat is on the hut.','The big pig is in the mud! The hen is on the rock.');
 const o=[];for(const t of texts){await b.ev('document.fonts.ready.then(()=>1)');o.push(JSON.stringify(await b.ev(`(()=>{const r=ptTest.words(${JSON.stringify(t)});return[r.font,r.two,Math.round(r.strip[0])]})()`)))}
 res.push(o);console.log(b.logs.join('\n'));b.close()}
let diff=0;res[0].forEach((x,i)=>{if(x!=res[1][i]){diff++;console.log('DIFF',i,x,res[1][i])}});console.log('clues',res[0].length,'diffs',diff);process.exit(0)
