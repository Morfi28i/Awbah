# -*- coding: utf-8 -*-
# T-26: lists UI text in AWBAH that is word-for-word the same as Sakina (GPL reference).
# Usage: python3 -I tool/sakina_copy_check.py ~/src-refs/Sakina/lib lib
import re,os,sys,json
def strings(root):
    out={}
    for d,_,fs in os.walk(root):
        for f in fs:
            if not f.endswith('.dart'): continue
            p=os.path.join(d,f); s=open(p,encoding='utf-8',errors='ignore').read()
            for m in re.finditer(r"'((?:[^'\\\n]|\\.)*)'|\"((?:[^\"\\\n]|\\.)*)\"",s):
                t=m.group(1) or m.group(2) or ''
                if re.search(r'[\u0600-\u06FF]',t):
                    line=s.count('\n',0,m.start())+1
                    out.setdefault(t.strip(),[]).append((os.path.relpath(p,root),line))
    return out
def norm(t): return re.sub(r'[\u064B-\u065F\u0670]','',t)
sak=strings(sys.argv[1]); aw=strings(sys.argv[2])
an={}
for k,v in aw.items(): an.setdefault(norm(k),[]).append((k,v))
skipfiles=('data/','adhan_catalog','services/audio.dart','services/planner.dart')
res=[]
for k in sak:
    n=norm(k)
    if len(n.split())<3 or n not in an: continue
    for ak,locs in an[n]:
        locs=[l for l in locs if not l[0].startswith(skipfiles)]
        if not locs: continue
        if '«' in ak or 'رواه' in ak or re.search(r'[\u064B-\u0652]{3,}',ak): continue
        res.append((ak,locs))
for ak,locs in sorted(res,key=lambda x:x[1][0]):
    print(f"{locs[0][0]}:{locs[0][1]} (x{len(locs)}) | {ak}")
print(len(res))
