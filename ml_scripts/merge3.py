import os, json, time, sys
CL=['cardboard','glass','metal','paper','plastic','trash']
order={'omast':0,'realwaste':1,'trashnet':2}
h=json.load(open('/workspace/run/hashes.json'))
items=sorted(h.values(), key=lambda v:(order.get(v['tag'],9), v['src']))
seen=set(); idx=[]; dup=0
for v in items:
    if v['h'] is None: continue
    if v['h'] in seen: dup+=1; continue
    seen.add(v['h'])
    idx.append({'src':v['src'],'cls':v['cls'],'tag':v['tag'],
                'out':f"/workspace/data/merged/{v['cls']}/{v['tag']}_{os.path.basename(v['src']).rsplit('.',1)[0][:40]}.jpg"})
json.dump(idx, open('/workspace/run/merged_index.json','w'))
from collections import Counter
c=Counter(e['cls'] for e in idx); t=Counter(e['tag'] for e in idx)
print('unique', len(idx), 'dups', dup)
print('by class', dict(c)); print('by source', dict(t))
