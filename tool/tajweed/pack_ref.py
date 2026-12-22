"""tajweed_ref.json → assets/quran/tajweed_ref.jsonl: line 1 the header (kinds, rules,
source), then one line per surah, so the app decodes only the surah being recited."""
import json, sys
d = json.load(open(sys.argv[1], encoding='utf-8'))
with open(sys.argv[2], 'w', encoding='utf-8') as f:
    f.write(json.dumps({k: d[k] for k in ('v', 'source', 'kinds', 'rules')}, ensure_ascii=False, separators=(',', ':')) + '\n')
    for s in d['surahs']:
        f.write(json.dumps(s, ensure_ascii=False, separators=(',', ':')) + '\n')
