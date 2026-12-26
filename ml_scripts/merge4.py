import os, json, time, sys
from PIL import Image
idx=json.load(open('/workspace/run/merged_index.json'))
have={}
for c in ['cardboard','glass','metal','paper','plastic','trash']:
    d=f'/workspace/data/merged/{c}'
    have[c]=set(os.listdir(d)) if os.path.isdir(d) else set()
todo=[e for e in idx if os.path.basename(e['out']) not in have[e['cls']]]
print('have', sum(len(v) for v in have.values()), 'todo', len(todo))
budget=float(sys.argv[1]) if len(sys.argv)>1 else 80
t0=time.time(); done=0
for e in todo:
    try:
        with Image.open(e['src']) as im:
            im=im.convert('RGB'); im.thumbnail((256,256), Image.BILINEAR); im.save(e['out'],quality=92)
        done+=1
    except Exception: pass
    if time.time()-t0>budget: break
print('wrote',done)
from collections import Counter
c=Counter()
for cl in have: c[cl]=len(os.listdir(f'/workspace/data/merged/{cl}'))
print('counts', dict(c), 'total', sum(c.values()))
