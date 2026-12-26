import json,sys
labs=sys.argv[1:]
rows={}
for l in open('results.jsonl'):
  d=json.loads(l)
  if d['label'] not in labs:continue
  r=rows.setdefault((d['name']),{})
  if d['pass']=='raf':r[d['label']+'r']=f"{d['fps']}/{d['p95']}/{d['longN']}({d['longMax']})"
  else:r[d['label']+'t']=f"{round(d.get('DirectRenderer::DrawFrame',[0])[0]/d['sec'],1)} r{round(d.get('RasterTask',[0])[0]/d['sec'])}"
for n,r in rows.items():print(n.ljust(8),' | '.join(f"{k}:{v}" for k,v in sorted(r.items())))
