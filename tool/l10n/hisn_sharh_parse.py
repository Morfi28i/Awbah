# Parse Shamela book 96495 (شرح حصن المسلم — مجدي الأحمد) pages into
# {book_number: {"t": dhikr text, "c": chapter, "s": [sharh paragraphs], "p": first printed page}}
import re, html, json, os, sys
D=sys.argv[1]; OUT=sys.argv[2]
AR='٠١٢٣٤٥٦٧٨٩'
def num(s): return int(''.join(str(AR.index(c)) if c in AR else c for c in s))
paras=[]
for i in range(1,354):
    f=os.path.join(D,f'{i}.html')
    if not os.path.exists(f): continue
    h=open(f,encoding='utf-8').read()
    m=re.search(r'class="nass"[^>]*data-page-num="(\d+)"[^>]*>(.*?)</div>\s*<div id="appended_pages"',h,re.S)
    if not m: print('no nass',i); continue
    pg=int(m.group(1)); body=m.group(2).split('<hr')[0]
    for p in re.findall(r'<p[^>]*>(.*?)</p>',body,re.S):
        p=re.sub(r'<a [^>]*class="btn_tag.*?</a>','',p,flags=re.S)
        t=html.unescape(re.sub(r'<[^>]+>','',p)).strip()
        t=' '.join(t.split())
        if t: paras.append((pg,t))
ITEM=re.compile(r'^([٠-٩]+)(?: -[ -]*| +(?=\(\())(\([٠-٩]+\)\s*)?(.*)$')
CH=re.compile(r'^([٠-٩]+) - ([^()]{3,120})$')
items={}; cur=None; chapter=''
for pg,t in paras:
    m=ITEM.match(t)
    if m and (m.group(2) or '((' in m.group(3) or len(t) > 130):
        n=num(m.group(1)); cur={'n':n,'c':chapter,'t':m.group(3),'s':[],'p':pg,'open':'))' not in m.group(3)}
        items[n]=cur; continue
    m=CH.match(t)
    if m and len(t)<130:
        chapter=m.group(2).strip(); cur=None; continue
    if cur is None: continue
    if cur['open']:
        cur['t']+=' '+t
        if '))' in t or t.endswith(')'): cur['open']=False
        continue
    cur['s'].append(t)
for it in items.values():
    it['t']=re.sub(r'\s*\([٠-٩]+\)\s*',' ',it['t']).strip(' .')
    it['s']=[re.sub(r'\s*\([٠-٩]+\)','',s) for s in it['s']]
    it.pop('open',None)
json.dump(items,open(OUT,'w'),ensure_ascii=False,indent=1)
print(len(paras),'paras',len(items),'items', 'range',min(items) if items else None,max(items) if items else None)
