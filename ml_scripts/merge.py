import os, json, time, sys
from PIL import Image
CL=['cardboard','glass','metal','paper','plastic','trash']
SRC=[('omast','/workspace/data/omast',{c:c for c in CL}),
     ('realwaste','/workspace/data/realwaste',{'Cardboard':'cardboard','Glass':'glass','Metal':'metal','Paper':'paper','Plastic':'plastic','Miscellaneous':'trash'}),
     ('trashnet','/workspace/data/trashnet/dataset-resized',{c:c for c in CL}),
     ('kaggle10','/workspace/data/extra/kaggle10',{c:c for c in CL}),
     ('recycling11','/workspace/data/extra/recycling11',{c:c for c in CL})]
HF='/workspace/run/hashes.json'; MD='/workspace/data/merged'
def dhash(im):
    im=im.convert('L').resize((9,8), Image.BILINEAR)
    px=list(im.get_flattened_data()) if hasattr(im,'get_flattened_data') else list(im.getdata())
    bits=0
    for r in range(8):
        for c in range(8): bits=(bits<<1)|(1 if px[r*9+c]>px[r*9+c+1] else 0)
    return '%016x'%bits
def load():
    return json.load(open(HF)) if os.path.exists(HF) else {}
def phase1(budget):
    h=load(); t0=time.time(); n=0
    for tag,root,mp in SRC:
        for folder,cls in mp.items():
            d=os.path.join(root,folder)
            if not os.path.isdir(d): continue
            for f in sorted(os.listdir(d)):
                if not f.lower().endswith(('.jpg','.jpeg','.png')): continue
                key=f'{tag}|{cls}|{f}'
                if key in h: continue
                p=os.path.join(d,f)
                try:
                    with Image.open(p) as im:
                        h[key]={'h':dhash(im),'src':p,'cls':cls,'tag':tag}
                except Exception as e:
                    h[key]={'h':None,'src':p,'cls':cls,'tag':tag}
                n+=1
                if n%300==0:
                    json.dump(h,open(HF,'w')); 
                    if time.time()-t0>budget: json.dump(h,open(HF,'w')); print('phase1 hashed',n,'total',len(h)); return False
    json.dump(h,open(HF,'w')); print('phase1 complete', len(h)); return True
def phase2(budget):
    h=load(); order={'omast':0,'realwaste':1,'kaggle10':2,'recycling11':3,'trashnet':4}
    items=sorted(h.items(), key=lambda kv:(order.get(kv[1]['tag'],9), kv[1]['src']))
    seen={}; kept={}; dup=0; bad=0; t0=time.time(); n=0
    for k,v in items:
        if v['h'] is None: bad+=1; continue
        if v['h'] in seen: dup+=1; continue
        seen[v['h']]=k
        cls=v['cls']; os.makedirs(os.path.join(MD,cls),exist_ok=True)
        out=os.path.join(MD,cls,f"{v['tag']}_{os.path.basename(v['src']).rsplit('.',1)[0][:40]}.jpg")
        if not os.path.exists(out):
            try:
                with Image.open(v['src']) as im:
                    im=im.convert('RGB'); im.thumbnail((256,256), Image.BILINEAR); im.save(out,quality=92)
            except Exception: bad+=1; continue
        kept.setdefault(cls,{}).setdefault(v['tag'],0); kept[cls][v['tag']]+=1
        n+=1
        if time.time()-t0>budget:
            json.dump({'kept':kept,'dropped_duplicates':dup,'unreadable':bad,'partial':True},open('/workspace/run/merge_manifest.json','w'),indent=1)
            print('phase2 partial', n); return False
    json.dump({'kept':kept,'dropped_duplicates':dup,'unreadable':bad,'partial':False},open('/workspace/run/merge_manifest.json','w'),indent=1)
    print('phase2 complete', json.dumps(kept)); print('dropped dups',dup,'unreadable',bad); return True
if __name__=='__main__':
    mode=sys.argv[1]; budget=float(sys.argv[2]) if len(sys.argv)>2 else 80
    print(phase1(budget) if mode=='p1' else phase2(budget))
