import json,re,sys
import os
# WORK holds rn0x/hisn_almuslim.json (github.com/rn0x/hisn_almuslim_json),
# all.json (dump of the app's adhkar) and notes.json (output of the match step).
S=os.environ.get('WORK','.')
notes=json.load(open(S+'/notes.json'))
def key(t):
    h=0x811c9dc5
    for c in t.encode('utf-16-le').decode('utf-16-le'):
        for u in ([ord(c)] if ord(c)<0x10000 else [0xD800+((ord(c)-0x10000)>>10),0xDC00+((ord(c)-0x10000)&0x3FF)]):
            h=(h^u)&0xffffffff
            h=(h+(h<<1)+(h<<4)+(h<<7)+(h<<8)+(h<<24))&0xffffffff
    return '%08x'%h
TAIL=re.compile(r'\s*[،,]?\s*(قال ابن الأثير|وعلقه|ونص على|وزاد|وأخرجه مسلم عن|كان رسول|وما بين|وزيادة|والآي|والآية|ومما يطرد|وفيه|بنحوه وفيه).*$')
V={ # curated, checked against the footnote of the book
 ('أذكار قصيرة جامعة','رَضِيتُ'):'من قالها ثلاثاً حين يصبح وحين يمسي كان حقاً على الله أن يرضيه يوم القيامة.',
 ('الدعاء إذا تقلب ليلا','((لاَ إِلَهَ'):'يقولها إذا تقلّب من جنبٍ إلى جنبٍ في الليل.',
 ('دعاء طرد الشيطان ووساوسه','((الْأَذْكَارُ'):'«لا تجعلوا بيوتكم مقابر، إن الشيطان ينفر من البيت الذي تُقرأ فيه سورة البقرة».',
 ('الدعاء حينما يقع ما لا يرضاه أو ُ غلب على أمره','((قَدَرُ'):'«وإن أصابك شيء فلا تقل: لو أني فعلت كان كذا وكذا، ولكن قل: قدر الله وما شاء فعل، فإن «لو» تفتح عمل الشيطان».',
 ('الدعاء بعد دفن الميت','((اللَّهُمَّ اغْفِرْ'):'كان النبي ﷺ إذا فرغ من دفن الميت وقف عليه فقال: «استغفروا لأخيكم وسلوا له التثبيت، فإنه الآن يُسأل».',
 ('ذكر الرجوع من السفر','((يُكَبِّرُ'):'كان النبي ﷺ يقوله إذا قفل من غزوٍ أو حج.',
}
H=re.compile('[\u0610-\u061a\u064b-\u065f\u0670]')
def strip(t): return H.sub('',t)
# T-66: the grading is kept in the footnote's own words, never worked out here.
# `j` = the part of the footnote that grades the hadith or sends the reader to
# the book that does; `g` = the short grading inside it. Both are substrings of
# the footnote (only spaces are tidied); a Sahih collection alone gets neither.
def tidy(t):
    t=' '.join(t.split())
    t=t.replace('ووفقه الذهبي','ووافقه الذهبي').replace(' نظر صحيح',' انظر صحيح') # misprints of the digital copy
    t=re.sub(r'(\d)\s*/\s*(\d)',r'\1/\2',t)
    t=re.sub(r'([^\W\d_])(\d)',r'\1 \2',t); t=re.sub(r'(\d)([^\W\d_])',r'\1 \2',t)
    t=re.sub(r'\s+([،.:؛])',r'\1',t); t=re.sub(r'([،.:؛])(?=[^\s\d])',r'\1 ',t)
    return t
START=re.compile(r'الحاكم (?:\d+/\d+ )?وصححه|(?<!\S)و?(?:صححه|حسنه|صحح|حسن|إسناده (?:صحيح|حسن)|بسند صحيح|سنده صحيح|بإسناد صحيح|انظر:?|قال الحافظ هذا|قال الألباني) ')
# what follows the grading but is about something else
STOP=re.compile(r'[،.]? (?:والآية من|وفي الصحيح إذا|وما بين المعكوفين|والزيادة له|أما الفأل|ولفظه للترمذي|وانظر سورة|وهو موقوف|وانظر تحقيق|وانظر مجمع|وجامع الأصول|شرح النووي)|[،.]? وفي صحيح الأدب المفرد برقم$')
SHORT=re.compile(r'الحاكم (?:\d+/\d+ )?وصححه وو[ا]?فقه الذهبي|صححه الحاكم ووافقه الذهبي|(?:صححه|حسنه) (?:الألباني|ابن باز|الحافظ|عبد القادر الأرناؤوط)|(?:صحح|حسن) إسناده (?:الألباني|الأرناؤوط|العلامة ابن باز|شعيب وعبد القادر الأرناؤوط)|حسن ابن باز إسناده|إسناده حسن|بسند صحيح|بإسناد صحيح|الألباني صحيح الإسناد')
def verdict(fn, ref):
    if re.search(r'معلق|علقه', fn): return None
    if re.search(r'(^|[^ا-ي])(البخاري(?! في الأدب)|مسلم)', ref): return None
    t=tidy(fn)
    if 'البيهقي في السنن الكبرى وصحح إسناده' in t: m=re.search('البيهقي في السنن', t)
    else: m=START.search(t+' ')
    if not m: return None
    j=t[m.start():]
    c=STOP.search(j)
    if c: j=j[:c.start()]
    j=re.sub(r'^و(?=\S{3})','',j).strip(' ،.')
    if not re.search('صحيح|صحح|حسن',j): return None # sends to a book, says nothing of a grading
    letters=lambda x: re.sub(r'[^\w]','',x)
    assert letters(j) in letters(tidy(fn)), j # the footnote's own words, always
    g=SHORT.search(j)
    return j, (g.group(0) if g else None)
def stop(fn):
    if re.search(r'موقوف(?:اً|ا| على|$)|وهو موقوف', fn) and 'وأبو موقوف' not in fn: return 'موقوف'
    return None
out={}; used=set()
for e in notes.values():
    r=TAIL.sub('',e['ref']).strip(' ،,.')
    r=r.replace('صلى الله عليه وسلم','ﷺ')
    if len(r)>120: r=r[:r.rfind(' ',0,120)]+'…'
    r=re.sub(r'(\d)(و|،)',r'\1 \2',r); r=re.sub(r'\s*،\s*','، ',r); r=' '.join(r.split())
    k=key(e['t'])
    o=out.setdefault(k,{'r':r})
    fn=e.get('fn','')
    g=verdict(fn, e['ref'])
    if g and 'j' not in o:
        o['j']=g[0]
        if g[1]: o['g']=g[1]
    st=stop(fn)
    if st: o['m']=st
    for (c,p),v in V.items():
        if e['c']==c and strip(e['t']).startswith(strip(p)): o['v']=v; used.add((c,p))
    out[k]=o
missing=set(V)-used
print(len(out),'virtues',sum('v' in o for o in out.values()),'missing',missing)
# the same text can sit in two chapters with different sources: keep a
# takhrij only when it agrees with every one of them
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'hisn_takhrij_match.py')).read()
B=re.search(r"BOOKS=\[.*?\]\n",src,re.S).group(0); exec(B); exec(re.search(r"def books\(s\):.*?return [^\n]*\n",src,re.S).group(0))
app=json.load(open(S+'/all.json'))
for x in app:
    k=key(x['t'])
    if k in out:
        ab=books(x['s']); fb=books(out[k]['r'])
        if ab and not (ab & fb): print('drop',x['c'],x['t'][:30],x['s'],'|',out[k]['r']); del out[k]
print('final',len(out),sum('v' in o for o in out.values()))
json.dump(out,open(sys.argv[1],'w'),ensure_ascii=False,separators=(',',':'),sort_keys=True)
