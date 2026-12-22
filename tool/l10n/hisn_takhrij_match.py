import json, re, difflib
import os
# WORK holds rn0x/hisn_almuslim.json (github.com/rn0x/hisn_almuslim_json),
# all.json (dump of the app's adhkar) and notes.json (output of the match step).
S=os.environ.get('WORK','.')
d=json.load(open(S+'/rn0x/hisn_almuslim.json',encoding='utf-8-sig'))
app=json.load(open(S+'/all.json'))
H=re.compile('[ؐ-ًؚ-ٰٟۖ-ۭـ]')
def n(t):
    t=H.sub('',t).replace('ٱ','ا'); t=re.sub('[أإآ]','ا',t).replace('ى','ي').replace('ة','ه')
    t=t.replace('ﷺ',' صلي الله عليه وسلم ')
    return ' '.join(re.sub(r'[^ء-ي ]',' ',t).split())
BOOKS=[('البخاري',r'البخاري'),('مسلم',r'(^|[^ا-ي])مسلم'),('أبو داود',r'(أبو|ابو|أبي) ?داود'),('الترمذي',r'الترمذي'),('النسائي',r'النسائي'),('ابن ماجه',r'ابن ماجه'),('أحمد',r'(^|[^ا-ي])أحمد(?! شاكر)'),('الحاكم',r'الحاكم'),('مالك',r'مالك|الموطأ'),('البيهقي',r'البيهقي'),('ابن السني',r'ابن السني'),('الطبراني',r'الطبراني'),('ابن حبان',r'ابن حبان')]
def books(s):
    s=s.replace('متفق عليه','البخاري مسلم').replace('أصحاب السنن الأربعة','أبو داود الترمذي النسائي ابن ماجه').replace('أصحاب السنن إلا النسائي','أبو داود الترمذي ابن ماجه')
    s=re.sub(r'صحيح (الترمذي|ابن ماجه|أبي? داود|الجامع|الترغيب|سنن)[^،.]*','',s) # Albani's grading books
    return {b for b,p in BOOKS if re.search(p,s)}
REF=re.compile(r'(أصحاب السنن|رواه|أخرجه|متفق عليه|البخاري|مسلم ?\d|مسلم،|مسلم \(|أبو داود|أبي داود|الترمذي|النسائي|ابن ماجه|أحمد ?\d|أحمد،|أحمد و|الحاكم|الموطأ|البيهقي|ابن السني|الطبراني|ابن حبان)')
CUT=re.compile(r'\s*[،,.]?\s*(و?انظر|و?صححه|و?حسنه|و?حسن |و?صحح |وقال|وعزاه|بإسنادين|وإسناده|وهو في|ووافقه|بلفظه).*$')
def split(fn):
    fn=' '.join(fn.replace('‏','').split())
    m=REF.search(fn)
    pre=(fn[:m.start()] if m else fn).strip(' .،:-…')
    ref=(fn[m.start():] if m else '').strip()
    ref=CUT.sub('',ref).strip(' .،,')
    ref=re.sub(r'^(رواه|أخرجه)\s*','',ref)
    ref=re.sub(r'\s*/\s*','/',ref); ref=re.sub(r'(\D)(\d)',r'\1 \2',ref).replace('/ ','/'); ref=' '.join(ref.split())
    pre=re.sub(r'^سورة [^،]+،? ?آية:? ?[\d\- ]+','',pre).strip(' .،:-')
    virt=None
    if re.match(r'^(من |قال صلى الله عليه وسلم لمن)',pre) and len(pre.split())>=5 and 'الحديث' not in pre and '..' not in pre:
        virt=pre.rstrip(' ،.')+'.'
    return virt, ref
# chapter pairs
pairs=[]
def drop(x): x=x.strip(); return x.startswith('*') or x.startswith('وإذا أمسى')
for k,v in d.items():
    f=[x for x in v['footnote'] if not drop(x)]
    if len(f)==len(v['text']):
        pairs+= [(k,t,fn) for t,fn in zip(v['text'],f)]
# manual alignments (checked by eye)
mv=d['أذكار الصباح والمساء']; F=mv['footnote']
for ti,fi in zip(range(1,25),[1,2,5,7,9,11,13,14,15,16,17,18,19,20,23,25,26,27,29,30,31,32,33,34]):
    pairs.append(('أذكار الصباح والمساء',mv['text'][ti],F[fi]))
sv=d['أذكار النوم']; F=sv['footnote']
for ti,fi in [(0,0),(1,1),(2,2),(3,4),(4,5),(5,7),(6,8),(7,9),(8,10),(9,11),(10,12),(11,13),(12,15)]:
    pairs.append(('أذكار النوم',sv['text'][ti],F[fi]))
idx=[]
for k,t,fn in pairs:
    b=n(t); idx.append((b,k,t,fn))
    # the book writes the evening wording after the morning one in the
    # same text ("وإذا أمسى فليقل: ..."): index each wording on its own
    if 'واذا امسي' in b:
        for part in re.split(r'واذا امسي (?:فليقل|قال) ?', b):
            if part.strip(): idx.append((part.strip(),k,t,fn))
def csim(x,y):
    x,y=n(x),n(y)
    return 1.0 if (x in y or y in x) else difflib.SequenceMatcher(None,x,y).ratio()
def match(a,ch):
    best=None
    short=len(a.split())<5
    for b,k,t,fn in idx:
        if not b: continue
        if short and csim(k,ch)<0.6: continue
        if a==b: return (1.0,k,t,fn)
        if len(a)>25 and (a in b or b in a) and min(len(a),len(b))/max(len(a),len(b))>0.85: return (0.99,k,t,fn)
        if abs(len(a)-len(b))<0.15*max(len(a),len(b)):
            r=difflib.SequenceMatcher(None,a,b).ratio()
            if r>=0.9 and (not best or r>best[0]): best=(r,k,t,fn)
    return best
notes={}; rep=[]; st={'items':0,'matched':0,'ref':0,'virt':0,'reject':0}
for x in app:
    if x['q'] or x['c']=='_short': continue
    st['items']+=1
    a=n(x['t'])
    if len(a.split())<2: continue
    m=match(a,x['c'])
    if not m and x['c']=='أذكار المساء':
        # the book gives the morning wording; the evening one is the same hadith
        ev=a
        for p,q in [('امسينا','اصبحنا'),('وامسي','واصبح'),('امسيت','اصبحت'),('امسي','اصبح'),('هذه الليله','هذا اليوم'),('الليله','اليوم'),('بعدها','بعده')]:
            ev=ev.replace(p,q)
        m=match(ev,'أذكار الصباح والمساء')
    if not m: continue
    st['matched']+=1
    virt,ref=split(m[3])
    ab=books(x['s']); fb=books(ref)
    if not ref or not fb: continue
    if ab and not (ab & fb):
        st['reject']+=1; rep.append(('REJECT',x['c'],x['t'][:50],x['s'],ref)); continue
    e={'ref':ref}
    st['ref']+=1
    if virt and not x['v']:
        e['v']=virt; st['virt']+=1
    e['c']=x['c']; e['t']=x['t']; e['src_book']=m[1]; e['fn']=' '.join(m[3].split())
    notes[x['c']+'|'+x['t']]=e
    rep.append(('OK',x['c'],x['t'][:50],x['s'],ref,e.get('v','')))
print(st)
json.dump(notes,open(S+'/notes.json','w'),ensure_ascii=False,indent=1)
open(S+'/notes_report.txt','w').write('\n'.join(' | '.join(map(str,r)) for r in rep))
