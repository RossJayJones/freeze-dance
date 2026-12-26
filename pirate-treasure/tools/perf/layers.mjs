import {connect,sleep} from './tv.mjs';
const t=await connect();await t.C('DOM.enable');await t.C('LayerTree.enable');await sleep(1500);
const L=t.layerEv.filter(e=>e.layers).pop()?.layers||[];
let area=0;const rows=[];
for(const l of L){if(!l.drawsContent)continue;const a=l.width*l.height;area+=a;
 let why='';try{const r=await t.C('LayerTree.compositingReasons',{layerId:l.layerId});why=(r.compositingReasonIds||r.compositingReasons||[]).join(',')}catch{}
 let node='';if(l.backendNodeId){try{const d=await t.C('DOM.describeNode',{backendNodeId:l.backendNodeId});const n=d.node;node=n.localName+(n.attributes?'['+n.attributes.join(' ').slice(0,60)+']':'')}catch{}}
 rows.push([l.width+'x'+l.height,a,l.paintCount,why.slice(0,70),node.slice(0,80)])}
rows.sort((a,b)=>b[1]-a[1]);console.log('layers drawing:',rows.length,'of',L.length,'total area px',area,'= screens',(area/(1600*900)).toFixed(2));
rows.slice(0,+(process.argv[2]||40)).forEach(r=>console.log(r.join(' | ')));
t.close();process.exit(0)
