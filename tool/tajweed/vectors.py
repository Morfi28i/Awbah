import sys, json, wave, importlib.util, os, numpy as np, types
H = sys.argv[1]
spec = importlib.util.spec_from_file_location('fe', sys.prefix + '/lib/python3.12/site-packages/faster_whisper/feature_extractor.py')
fe = importlib.util.module_from_spec(spec); spec.loader.exec_module(fe)
pkg = types.ModuleType('faster_whisper'); pkg.feature_extractor = fe
sys.modules['faster_whisper'] = pkg; sys.modules['faster_whisper.feature_extractor'] = fe
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, H); os.chdir(H)
import inference, imam, Levenshtein
sys.path.insert(0, HERE)
import qt_compat  # noqa: F401
_run0 = imam._run
imam._run = lambda heard, a, b, c: _run0(heard, a, min(b, len(heard)), c)  # upstream: an ikhfa past the end of a short recitation indexes out of range
from quran_transcript import Aya
out = {'listen': [], 'opcodes': [], 'mel': None, 'recited': []}
def case(s, a, heard, probs=None, times=None, note=''):
    words = Aya(s, a).get().uthmani.split(' ')
    ref = imam.recited(words, heard)
    res = imam.listen(ref, heard, heard_probs=probs, min_prob=0.3, min_prob_jali=0.7, langs=('ar', 'en'), heard_times=times)
    out['listen'].append({'s': s, 'a': a, 'note': note, 'heard': heard, 'probs': probs, 'times': times,
        'ref': ref.phonemes, 'stops': ref.stops, 'restarts': ref.restarts,
        'words': [{'i': w['index'], 'ok': w['ok'], 'stop': w['stop'], 'notes': [[n['rule'], n['severity'], n['msg']['ar'], n['msg']['en']] for n in w['notes']],
                   'madd': [[m['rule'], m['heard']] for m in w['madd']]} for w in res]})
# real audio, real model output
for f, s, a in [('112001', 112, 1), ('001002', 1, 2), ('002004', 2, 4)]:
    with wave.open(f'{sys.argv[2]}/{f}.wav') as w:
        x = np.frombuffer(w.readframes(w.getnframes()), '<i2').astype(np.float32) / 32768
    heard, probs, times = inference.hear(x)
    case(s, a, heard, probs, times, 'husary ' + f)
    if f == '112001':
        audio = np.concatenate([np.zeros(inference.LEAD, np.float32), x, np.zeros(inference.LEAD, np.float32)])
        mel = fe.FeatureExtractor(feature_size=80)(audio, padding=0)
        out['mel'] = {'samples': x[:16000].round(6).tolist(), 'n': len(x), 'frames': mel.shape[1],
                      'pick': [[int(i), int(t), float(mel[i, t])] for i, t in [(0,0),(10,5),(40,100),(79,200),(5,mel.shape[1]-1),(30,150)]]}
        mel1 = fe.FeatureExtractor(feature_size=80)(np.concatenate([np.zeros(inference.LEAD, np.float32), x[:16000], np.zeros(inference.LEAD, np.float32)]), padding=0)
        out['mel']['one_second'] = {'frames': mel1.shape[1], 'all': mel1.round(5).tolist(), 'pick': [[i, t, float(mel1[i, t])] for i, t in [(0,0),(10,5),(40,50),(79,90),(20,mel1.shape[1]-1)]]}
# synthetic mistakes on Al-Baqara 4 and Al-Ikhlas
good = 'وَللَذِۦۦنَيُءمِنُۥۥنَبِمَااااءُںںںزِلَءِلَيكَوَمَااااءُںںںزِلَمِںںںقَبڇلِكَوَبِلءَااخِرَتِهُميُۥۥقِنُۥۥۥۥن'
case(2, 4, good.replace('بِمَاااا', 'بِمَاا', 1), note='munfasil 2 then 4: uneven')
case(2, 4, good.replace('ءُںںںزِلَءِلَيكَ', 'ءُنزِلَءِلَيكَ', 1), note='ikhfa izhar')
case(2, 4, good.replace('قَبڇلِكَ', 'قَبلِكَ'), note='qalqalah missing')
case(112, 1, 'قُلهُوَللَااهُءَحَدڇ'.replace('هُوَ', 'هِوَ'), note='wrong vowel')
case(112, 1, 'قُلهُوَللَااهُءَحَد', note='no qalqalah at the end')
case(1, 2, 'ءَلحَمدُلِللَااهِرَببِلعَاالَمِۦۦۦۦن'.replace('رَببِ', 'رَبِ'), note='shadda dropped')
case(1, 2, 'ءَلحَمدُلِللَااهِرَببِلعَاالَمِۦۦۦۦن'.replace('لِللَااهِ', ''), note='word skipped')
w4 = Aya(2, 4).get().uthmani.split(' ')
case(2, 4, imam.expected(w4[:5]).phonemes + imam.expected(w4[3:]).phonemes, note='stop after ilayka, restart 2 words back')
case(2, 4, imam.expected(w4[:6]).phonemes, note='recited only the first six words')
# opcodes vectors
import random
random.seed(1)
pairs = []
for _ in range(60):
    a = ''.join(random.choice('ابتثمنَُِۥۦںڇ') for _ in range(random.randint(0, 14)))
    b = list(a)
    for _ in range(random.randint(0, 5)):
        op = random.choice('idr')
        if op == 'i': b.insert(random.randint(0, len(b)), random.choice('ابمنَُ'))
        elif op == 'd' and b: b.pop(random.randrange(len(b)))
        elif b: b[random.randrange(len(b))] = random.choice('ابمنَُ')
    b = ''.join(b)
    out['opcodes'].append([a, b, Levenshtein.distance(a, b), [list(o) for o in Levenshtein.opcodes(a, b)]])
# CTC: the model's log-probs for the first 3 s of 112:1 and what inference.hear makes of them
import onnxruntime as ort
with wave.open(f'{sys.argv[2]}/112001.wav') as w:
    x3 = (np.frombuffer(w.readframes(w.getnframes()), '<i2').astype(np.float32) / 32768)[:48000]
pad3 = np.concatenate([np.zeros(inference.LEAD, np.float32), x3, np.zeros(inference.LEAD, np.float32)])
mel3 = fe.FeatureExtractor(feature_size=80)(pad3, padding=0)
mel3 = mel3[:, : min(3000, mel3.shape[1] // 2 * 2)]
sess = ort.InferenceSession('onnx/model-int8.onnx', providers=['CPUExecutionProvider'])
lp = sess.run(None, {'mel': mel3[None].astype(np.float32), 'riwaya': np.array([0], np.int64)})[0][0]
h3 = inference.hear(x3)
out['ctc'] = {'samples': len(pad3), 'logprobs': lp.round(4).tolist(), 'heard': h3[0], 'probs': h3[1], 'times': h3[2]}
json.dump(out, open(sys.argv[3], 'w'), ensure_ascii=False)
print('ok', len(out['listen']))
