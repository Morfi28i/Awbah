import sys,os
out=sys.argv[1]
CSS="""
@font-face{font-family:Plex;src:url(/assets/assets/fonts/IBMPlexSansArabic-Regular.ttf);font-weight:400}
@font-face{font-family:Plex;src:url(/assets/assets/fonts/IBMPlexSansArabic-SemiBold.ttf);font-weight:600}
:root{--bg:#000;--glass:rgba(54,57,70,.32);--rim:rgba(174,192,192,.22);--sage:#AEC0C0;--teal:#819595;--pearl:#F2F5F5;--muted:#9aa3a6}
@media (prefers-color-scheme:light){:root{--bg:#F2F5F5;--glass:rgba(255,255,255,.9);--rim:rgba(105,103,115,.25);--pearl:#14161b;--muted:#545b60;--sage:#4f6767}}
*{box-sizing:border-box}html{scroll-behavior:smooth}
body{margin:0;background:radial-gradient(1200px 600px at 50% -10%,rgba(129,149,149,.18),transparent 60%),var(--bg);color:var(--pearl);font:16px/1.85 Plex,system-ui,sans-serif;min-height:100vh}
.sky{position:fixed;inset:0;pointer-events:none;background-image:radial-gradient(1px 1px at 12% 20%,#fff8,transparent),radial-gradient(1px 1px at 72% 12%,#fff6,transparent),radial-gradient(1.5px 1.5px at 40% 30%,#fff5,transparent),radial-gradient(1px 1px at 88% 40%,#fff7,transparent);animation:tw 6s ease-in-out infinite alternate;opacity:.7}
@keyframes tw{to{opacity:.25}}
main{max-width:760px;margin:0 auto;padding:56px 20px 40px;position:relative}
.arch{width:64px;height:80px;margin:0 auto 18px;border:1.5px solid var(--sage);border-bottom:0;border-radius:32px 32px 0 0;position:relative;animation:rise .9s cubic-bezier(.2,.8,.2,1) both}
.arch:after{content:"";position:absolute;left:50%;top:42%;width:18px;height:18px;margin:-9px 0 0 -9px;border-radius:50%;background:radial-gradient(circle at 35% 35%,#fff,var(--teal));box-shadow:0 0 22px var(--teal)}
h1{text-align:center;font-weight:600;letter-spacing:.02em;margin:0 0 4px;animation:rise .9s .1s both}
.brand{text-align:center;color:var(--sage);letter-spacing:.5em;font-size:13px;margin-bottom:6px}
.upd{text-align:center;color:var(--muted);font-size:13px;margin-bottom:28px}
nav{display:flex;justify-content:center;gap:10px;margin-bottom:28px}
nav a{color:var(--pearl);text-decoration:none;border:1px solid var(--rim);padding:6px 16px;border-radius:99px;background:var(--glass);transition:.25s}
nav a:hover{border-color:var(--sage);transform:translateY(-2px)}
section{background:var(--glass);border:1px solid var(--rim);border-radius:22px;padding:22px 24px;margin:16px 0;backdrop-filter:blur(14px);opacity:0;transform:translateY(16px);transition:opacity .7s,transform .7s}
section.in{opacity:1;transform:none}
section:hover{border-color:var(--sage)}
h2{font-size:18px;margin:0 0 6px;color:var(--sage)}h2:before{content:"◆ ";font-size:11px;vertical-align:middle}
p,li{margin:6px 0;color:var(--pearl)}ul{padding-inline-start:20px}
.en{direction:ltr;text-align:left;color:var(--muted);font-size:14.5px;border-top:1px solid var(--rim);margin-top:10px;padding-top:8px}
a{color:var(--sage)}
footer{text-align:center;color:var(--muted);font-size:13px;margin-top:34px}
footer a{color:var(--sage);text-decoration:none;border-bottom:1px dashed var(--sage)}
@keyframes rise{from{opacity:0;transform:translateY(18px)}}
@media (prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}section{opacity:1;transform:none}}
"""
JSF="""const io=new IntersectionObserver(e=>e.forEach(x=>{if(x.isIntersecting){x.target.classList.add('in');io.unobserve(x.target)}}),{threshold:.12});document.querySelectorAll('section').forEach(s=>io.observe(s));"""
JS='<script src="/legal.js" defer></script>'
def page(title_ar,title_en,secs,other):
    body="".join(f"<section><h2>{a}</h2>{b}<div class='en'><b>{c}</b> {d}</div></section>" for a,b,c,d in secs)
    return f"""<!DOCTYPE html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>{title_ar} · AWBAH {title_en}</title><meta name="description" content="{title_en} — AWBAH prayer app"><link rel="icon" href="/favicon.png"><style>{CSS}</style></head>
<body><div class="sky"></div><main><div class="arch"></div><div class="brand">AWBAH</div><h1>{title_ar} · {title_en}</h1><div class="upd">آخر تحديث ٩ ديسمبر ٢٠٢٦ · Last updated December 9, 2026</div>
<nav><a href="/">أَوْبَة</a>{other}</nav>{body}
<footer>أَوْبَة · رجوعٌ هادئ إلى الله، خمس مرات في اليوم<br>Designed &amp; developed by <a href="https://morfi28i.github.io/portfolio/">Morfi</a> — motion designer, video editor &amp; web developer</footer></main>{JS}</body></html>"""
priv=[
("الخلاصة","<p>أوبة مفيهاش إعلانات ولا تتبّع ولا حساب إجباري. بياناتك بتفضل على جهازك.</p>","In short:","AWBAH has no ads, no tracking and no required account. Your data stays on your device."),
("اللي بيتخزن على جهازك","<ul><li>مدينتك أو إحداثياتك (عشان مواعيد الصلاة والقبلة).</li><li>إعداداتك، ورد القرآن والختمة، الأذكار، سجل الصلوات، والمحفوظات.</li></ul><p>ده كله محلي ومش بيتبعت لأي سيرفر بتاعنا — إحنا أصلاً معندناش سيرفر.</p>","On your device:","your city or coordinates (for prayer times and Qibla), settings, Qur'an progress, adhkar, prayer log and bookmarks. None of it is sent to any server of ours — we don't run one."),
("الموقع","<p>بنطلب الموقع مرة واحدة لو اخترت «لاقيني»، أو تختار مدينتك بإيدك. الحساب كله بيحصل على الجهاز.</p>","Location:","requested once only if you tap “Find me”, or you pick your city manually. All calculations run on the device."),
("تسجيل Google وGoogle Drive (اختياري)","<p>لو سجّلت بـ Google: بنحفظ اسمك وإيميلك وصورتك على جهازك بس عشان نعرضهم في ملفك. لو وافقت على Drive، أوبة بتستخدم صلاحية <code>drive.appdata</code> بس — يعني مجلد خاص مخفي للتطبيق جوه Drive بتاعك فيه ملف النسخة الاحتياطية بتاعة أوبة لوحدها. مقدرش أوبة تشوف أو تلمس أي ملف تاني عندك. تقدر تفصل الحساب من الملف الشخصي أو من <a href='https://myaccount.google.com/permissions'>إعدادات حساب Google</a>.</p>","Google Sign-In and Drive (optional):","if you sign in, your name, email and photo are stored only on your device. With Drive consent AWBAH uses only the <code>drive.appdata</code> scope — a hidden app-only folder holding AWBAH's own backup file. AWBAH cannot see or touch any other file. Disconnect anytime from your profile or your Google Account permissions."),
("الخدمات اللي التطبيق بيكلّمها","<ul><li>تلاوات وأذان: mp3quran.net وarchive.org وeveryayah.com ومصادر مماثلة (تشغيل صوت بس).</li><li>التحديثات: GitHub Releases عشان نعرف لو فيه نسخة جديدة.</li><li>Google (لو سجّلت) وGoogle Drive (لو وافقت).</li></ul><p>الطلبات دي مش بتحمل أي بيانات شخصية منك.</p>","Services contacted:","recitation and adhan audio hosts (mp3quran.net, archive.org, everyayah.com and similar), GitHub Releases for update checks, and Google/Drive only if you opt in. These requests carry no personal data from you."),
("الأمان","<p>كل الاتصالات HTTPS، ومفيش نسخ احتياطي تلقائي للنظام لبياناتك، والنسخة الاحتياطية بيتأكد منها قبل ما تتطبّق.</p>","Security:","all traffic uses HTTPS, system auto-backup is disabled, and backups are validated before they are applied."),
("الأطفال","<p>أوبة مناسبة لكل الأعمار ومش بتجمع بيانات من أي حد.</p>","Children:","AWBAH suits all ages and collects no data from anyone."),
("التواصل","<p>أي سؤال عن الخصوصية: من صفحة التواصل في <a href='https://morfi28i.github.io/portfolio/'>بورتفوليو المطوّر</a> أو من «عن أوبة» جوه التطبيق.</p>","Contact:","for privacy questions use the contact page on the <a href='https://morfi28i.github.io/portfolio/'>developer's portfolio</a> or “About AWBAH” inside the app."),
]
terms=[
("الاستخدام","<p>أوبة مجانية للاستخدام الشخصي في الصلاة والذكر وقراءة القرآن.</p>","Use:","AWBAH is free for personal use for prayer, dhikr and Qur'an reading."),
("دقة المواعيد","<p>مواعيد الصلاة بتتحسب بطرق فلكية معروفة حسب مكانك وطريقة الحساب اللي تختارها. راجعها مع مسجدك المحلي خصوصاً في الأماكن القريبة من القطبين.</p>","Accuracy:","prayer times are computed with established astronomical methods for your place and chosen method. Please confirm with your local mosque, especially at high latitudes."),
("المحتوى","<p>نص المصحف والأذكار من مصادر موثّقة مذكورة في «عن أوبة». التلاوات ملك أصحابها ومستضافة عند مزوّديها.</p>","Content:","Mushaf text and adhkar come from trusted sources credited in “About AWBAH”. Recitations belong to their reciters and are served by their hosts."),
("حسابك وبياناتك","<p>إنت المسؤول عن جهازك ونسخك الاحتياطية. تسجيل Google وDrive اختياريين وتقدر تفصلهم في أي وقت. تفاصيل البيانات في <a href='/privacy.html'>سياسة الخصوصية</a>.</p>","Your data:","you control your device and backups; Google and Drive are optional and can be disconnected anytime. See the <a href='/privacy.html'>Privacy Policy</a>."),
("بدون ضمان","<p>التطبيق متقدّم «زي ما هو» من غير ضمانات، وبنصلّح أي مشكلة توصلنا بأسرع ما نقدر.</p>","No warranty:","the app is provided “as is” without warranties; we fix reported issues as quickly as we can."),
("التغييرات","<p>ممكن نحدّث الشروط دي، وتاريخ آخر تحديث مكتوب فوق.</p>","Changes:","we may update these terms; the date above shows the latest revision."),
]
open(os.path.join(out,'privacy.html'),'w').write(page('سياسة الخصوصية','Privacy Policy',priv,"<a href='/terms.html'>الشروط · Terms</a>"))
open(os.path.join(out,'terms.html'),'w').write(page('شروط الاستخدام','Terms of Service',terms,"<a href='/privacy.html'>الخصوصية · Privacy</a>"))
open(os.path.join(out,'legal.js'),'w').write(JSF)
print('ok')
