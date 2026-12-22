// T-51 tajweed: what a teacher would say about a recitation, word by word.
//
// Dart port of HisnLabs tajweed-v2 imam.listen (Apache-2.0, revision
// b3b0503d), Hafs only: the rules (madd lengths measured in seconds against
// the reciter's own natural madd, qalqalah, ikhfa, iqlab, ghunnah, idgham,
// shadda) are judged first; whatever they do not explain (another letter,
// vowel, a dropped or added sound) is a clear mistake. A remark about a sound
// the model is unsure of is left out: better say nothing than correct a
// reciter who was right.
import '../../../data/l10n.dart';
import 'edit_ops.dart';
import 'tajweed_ref.dart';

const _long = {'ا', 'ۥ', 'ۦ'};
const _harakat = {'َ', 'ُ', 'ِ'};
const _onset = 3; // first sounds of a breath: often clipped by the recording
const timeSix = 8.3, timeFive = 7.0;

/// A rule's allowed counts.
const maddAllowed = <String, Set<int>>{
  'NormalMaddRule': {2},
  'MonfaselMaddRule': {2, 4, 5},
  'MottaselMaddRule': {4, 5, 6},
  'MottaselMaddPauseRule': {4, 5, 6},
  'LazemMaddRule': {6},
  'AaredMaddRule': {2, 4, 6},
  'LeenMaddRule': {2, 4, 6},
};

String maddName(String rule) => switch (rule) {
  'NormalMaddRule' => L10n.tr('المد الطبيعي', 'natural madd'),
  'MonfaselMaddRule' => L10n.tr('المد المنفصل', 'separated madd (munfasil)'),
  'MottaselMaddRule' => L10n.tr('المد المتصل', 'joined madd (muttasil)'),
  'MottaselMaddPauseRule' => L10n.tr(
    'المد المتصل وقفا',
    'joined madd at a stop',
  ),
  'LazemMaddRule' => L10n.tr('المد اللازم', 'necessary madd (lazim)'),
  'AaredMaddRule' => L10n.tr(
    'المد العارض للسكون',
    'madd before a stop (ʿarid)',
  ),
  'LeenMaddRule' => L10n.tr('مد اللين', 'soft madd (lin)'),
  _ => rule,
};

String _counts(int n) {
  if (L10n.lang == 'ar') {
    if (n == 0) return 'بلا مد';
    return const {
          2: 'حركتان',
          3: 'ثلاث حركات',
          4: 'أربع حركات',
          5: 'خمس حركات',
          6: 'ست حركات',
        }[n] ??
        '$n حركات';
  }
  return L10n.tr('$n حركات', '$n counts');
}

String _vowel(String v) => switch (v) {
  'َ' => L10n.tr('فتحة', 'a (fatha)'),
  'ُ' => L10n.tr('ضمة', 'u (damma)'),
  _ => L10n.tr('كسرة', 'i (kasra)'),
};

/// One remark. [text] is rendered in the current language when shown.
class TajweedNote {
  final String rule; // the madd rule, qalqalah, ikhfa…, vowel, letter, dropped, added, word, <madd>:uneven
  final String severity; // jali (clear mistake) or khafi (fine point)
  final String kind; // which message
  final Map<String, Object> args;
  final int? pos; // where in the expected script (to highlight the letter)
  const TajweedNote(
    this.rule,
    this.severity,
    this.kind,
    this.pos, [
    this.args = const {},
  ]);

  bool get clear => severity == 'jali';

  String get text {
    String a(String k) => '${args[k] ?? ''}';
    String name() => maddName(a('rule'));
    return switch (kind) {
      'madd_short' => L10n.tr(
        '${name()}: ${_counts(args['heard'] as int)} بدل ${_counts(args['want'] as int)}',
        '${name()} too short: ${_counts(args['heard'] as int)} instead of ${_counts(args['want'] as int)}',
      ),
      'madd_long' => L10n.tr(
        '${name()}: ${_counts(args['heard'] as int)} بدل ${_counts(args['want'] as int)}',
        '${name()} too long: ${_counts(args['heard'] as int)} instead of ${_counts(args['want'] as int)}',
      ),
      'madd_missing' => L10n.tr(
        '${name()}: المد محذوف',
        '${name()} dropped: the vowel must be lengthened',
      ),
      'madd_added' => L10n.tr(
        'مد زائد في غير موضعه',
        'a vowel lengthened where there is no madd',
      ),
      'madd_uneven' => L10n.tr(
        '${name()}: سوِّ بين المدود (${a('lens')})',
        '${name()}: keep the same length every time (${a('lens')})',
      ),
      'ghunnah_short' => L10n.tr(
        'الغنة ناقصة: أطِل الغنة حركتين',
        'ghunnah too short: hold the nasal sound for 2 counts',
      ),
      'ikhfa_izhar' => L10n.tr(
        'إخفاء: أظهرتَ النون، والصواب إخفاؤها مع الغنة',
        'ikhfaʾ: the nun was pronounced clearly; hide it with ghunnah',
      ),
      'ikhfa_short' => L10n.tr(
        'إخفاء: الغنة قصيرة',
        'ikhfaʾ: the ghunnah is too short',
      ),
      'iqlab_missed' => L10n.tr(
        'إقلاب: تُقلب النون ميمًا مخفاة مع الغنة',
        'iqlab: the nun becomes a hidden mim with ghunnah before ب',
      ),
      'idgham_missed' => L10n.tr(
        'إدغام: أظهرتَ النون، والصواب إدغامها في ${a('letter')}',
        'idgham: the nun was pronounced; merge it into ${a('letter')}',
      ),
      'idgham_ghunnah_short' => L10n.tr(
        'إدغام بغنة: الغنة ناقصة',
        'idgham with ghunnah: the ghunnah is missing',
      ),
      'shadda_missing' => L10n.tr(
        'الشدة على ${a('letter')} غير ظاهرة',
        'the shadda on ${a('letter')} was not pronounced',
      ),
      'qalqalah_missing' => L10n.tr(
        'القلقلة غير ظاهرة على ${a('letter')}',
        'qalqalah missing on ${a('letter')}: let it bounce',
      ),
      'letter' => L10n.tr(
        'نطقتَ ${a('heard')} بدل ${a('want')}',
        'pronounced ${a('heard')} instead of ${a('want')}',
      ),
      'vowel' => L10n.tr(
        'الحركة: ${_vowel(a('heard'))} بدل ${_vowel(a('want'))}',
        'wrong vowel: ${_vowel(a('heard'))} instead of ${_vowel(a('want'))}',
      ),
      'dropped' => L10n.tr(
        'سقط حرف: ${a('want')}',
        'a sound was dropped: ${a('want')}',
      ),
      'added' => L10n.tr(
        'زيادة: ${a('heard')}',
        'an extra sound: ${a('heard')}',
      ),
      'word_missing' => L10n.tr(
        'لم تُقرأ هذه الكلمة',
        'this word was not heard',
      ),
      _ => kind,
    };
  }
}

/// What was heard of one word.
class TajweedWord {
  final int index; // in the passage
  final bool stop; // the reciter stopped on it (and went on after)
  final List<TajweedNote> notes;
  final List<(String, int)>
  madd; // every madd other than the natural one, as heard: (rule, 2|4|6)
  const TajweedWord(this.index, this.stop, this.notes, this.madd);
  bool get ok => notes.isEmpty;
}

/// Python's round(): halves go to the even neighbour.
int pyRound(double x) {
  final f = x.floorToDouble(), d = x - f;
  if (d > 0.5) return f.toInt() + 1;
  if (d < 0.5) return f.toInt();
  return f.toInt().isEven ? f.toInt() : f.toInt() + 1;
}

String _stripLen(String s) {
  final out = StringBuffer();
  String? last;
  for (final c in s.split('')) {
    if (c == last) continue;
    last = c;
    if (_long.contains(c) || c == 'ں' || c == 'ڇ' || c == '۾') continue;
    out.write(c);
  }
  return out.toString();
}

List<int> _boundaries(String ref, String heard) {
  final b = List<int>.filled(ref.length + 1, 0);
  for (final o in editBlocks(ref, heard)) {
    for (var k = o.i1; k <= o.i2; k++) {
      b[k] =
          o.j1 +
          (o.i2 > o.i1
              ? pyRound((k - o.i1) * (o.j2 - o.j1) / (o.i2 - o.i1))
              : 0);
    }
  }
  b[ref.length] = heard.length;
  return b;
}

/// The run of [c] in heard[a:b], grown over its neighbours.
(int, int, int) _run(String heard, int a, int b, String c) {
  if (b > heard.length) b = heard.length;
  int? k;
  for (var x = a; x < b; x++) {
    if (heard[x] == c) {
      k = x;
      break;
    }
  }
  if (k == null) return (0, a, a);
  var s = k, e = k;
  while (s > 0 && heard[s - 1] == c) {
    s--;
  }
  while (e < heard.length && heard[e] == c) {
    e++;
  }
  return (e - s, s, e);
}

double _dur(String heard, List<double> times, int s, int e) {
  final a = s > 0 && _harakat.contains(heard[s - 1]) ? times[s - 1] : times[s];
  final t = times[e < times.length - 1 ? e : times.length - 1] - a;
  return t > 0 ? t : 0.0;
}

double? _tempo(
  TajweedRef ref,
  String heard,
  List<int> b,
  List<double>? times,
  List<double>? tempo,
) {
  if (times == null || times.isEmpty || times.length != heard.length + 1) {
    return null;
  }
  final ends = ref.ends.isEmpty ? {ref.words - 1} : ref.ends.toSet();
  final nat = <double>[];
  for (final u in ref.units) {
    if (u.kind == 'madd' &&
        u.rule == 'NormalMaddRule' &&
        !ends.contains(u.word)) {
      final (n, s, e) = _run(
        heard,
        b[u.s] - 1 < 0 ? 0 : b[u.s] - 1,
        b[u.e] + 1 > heard.length ? heard.length : b[u.e] + 1,
        u.char,
      );
      if (n >= 1 && n <= 3) nat.add(_dur(heard, times, s, e));
    }
  }
  nat.removeWhere((d) => !(d > 0.08 && d < 2.0));
  if (tempo != null) {
    tempo.addAll(nat);
    if (tempo.length > 40) tempo.removeRange(0, tempo.length - 40);
  }
  final src = nat.length >= 2
      ? nat
      : (tempo != null && tempo.length >= 3 ? tempo : const <double>[]);
  if (src.isEmpty) return null;
  final srt = [...src]..sort();
  return srt[srt.length ~/ 2] / 2;
}

/// Judge [heard] (the phonetic script the model wrote) against [ref].
/// [probs]: the model's confidence per heard symbol; [times]: the time (s)
/// of each heard symbol plus the end of the last; [tempo]: kept by the
/// caller for the session (natural madds heard so far).
List<TajweedWord> tajweedListen(
  TajweedRef ref,
  String heard, {
  List<double>? probs,
  double minProb = 0.3,
  double minProbJali = 0.7,
  List<double>? times,
  List<double>? tempo,
}) {
  heard = heard.replaceAll(' ', '');
  final ph = ref.phonemes;
  final b = _boundaries(ph, heard);
  final notes = [for (var k = 0; k < ref.words; k++) <TajweedNote>[]];
  final covered = List<bool>.filled(ph.length, false);
  var span = (0, 0);

  bool unsure(int hs, int he, [double? thr]) {
    if (probs == null || probs.isEmpty) return false;
    final a = hs - 1 < 0 ? 0 : hs - 1,
        z = he + 1 > probs.length ? probs.length : he + 1;
    if (a >= z) return false;
    var m = probs[a];
    for (var i = a + 1; i < z; i++) {
      if (probs[i] < m) m = probs[i];
    }
    return m < (thr ?? minProb);
  }

  void add(int w, TajweedNote n) {
    if (unsure(span.$1, span.$2)) return;
    notes[w].add(n);
  }

  bool moreNun(TajweedUnit u, int hs, int he) {
    int count(String s) => 'ن'.allMatches(s).length;
    return count(
          heard.substring(
            hs - 2 < 0 ? 0 : hs - 2,
            he > heard.length ? heard.length : he,
          ),
        ) >
        count(ph.substring(u.s - 2 < 0 ? 0 : u.s - 2, u.e));
  }

  final maddSeen = <String, List<(int, int)>>{};
  final maddHeard = [for (var k = 0; k < ref.words; k++) <(String, int)>[]];
  final unit = _tempo(ref, heard, b, times, tempo);
  int lo(int x) => x < 0 ? 0 : x;
  int hi(int x) => x > heard.length ? heard.length : x;

  for (final u in ref.units) {
    for (var x = u.s; x < u.e; x++) {
      covered[x] = true;
    }
    final hs = b[u.s], he = b[u.e];
    span = (hs, he);
    final pos = u.s;
    switch (u.kind) {
      case 'madd':
        var (n, rs, re) = _run(heard, lo(hs - 1), hi(he + 1), u.char);
        if (u.rule.startsWith('Leen') && n > 0) n++;
        final sym = n;
        final allowed = u.allowed;
        var shown = n == 0
            ? 0
            : (n <= 3
                  ? 2
                  : n <= 5
                  ? 4
                  : 6);
        if (unit != null && (n == 4 || n == 5)) {
          final tc = _dur(heard, times!, rs, re) / unit;
          n = tc >= timeSix ? 6 : (tc >= timeFive ? 5 : 4);
          shown = tc >= timeSix ? 6 : 4;
        }
        final sorted = allowed.toList()..sort();
        var near = sorted.first;
        for (final a in sorted) {
          if ((a - n).abs() < (near - n).abs()) near = a;
        }
        (maddSeen[u.rule] ??= []).add((u.word, sym));
        if (shown != 0 && u.rule != 'NormalMaddRule') {
          maddHeard[u.word].add((u.rule, shown));
        }
        if (n == 0 && !u.rule.startsWith('Leen')) {
          add(
            u.word,
            TajweedNote(u.rule, 'jali', 'madd_missing', pos, {'rule': u.rule}),
          );
        } else if ((n - near).abs() > 1 && !unsure(hs, he)) {
          notes[u.word].add(
            TajweedNote(
              u.rule,
              'khafi',
              n > near ? 'madd_long' : 'madd_short',
              pos,
              {
                'rule': u.rule,
                'heard': n,
                'want': allowed.contains(u.golden) ? u.golden : near,
              },
            ),
          );
        }
      case 'qalqalah':
        if (!heard.substring(lo(hs - 1), hi(he + 1)).contains('ڇ')) {
          add(
            u.word,
            TajweedNote('qalqalah', 'khafi', 'qalqalah_missing', pos, {
              'letter': u.s > 0 ? ph[u.s - 1] : '',
            }),
          );
        }
      case 'ikhfa':
        final (n, _, _) = _run(heard, hs, he > hs + 1 ? he : hs + 1, 'ں');
        if (n == 0 && heard.substring(hi(hs), hi(he + 1)).contains('ن')) {
          add(u.word, TajweedNote('ikhfa', 'khafi', 'ikhfa_izhar', pos));
        } else if (n > 0 && n < u.golden - 1) {
          add(u.word, TajweedNote('ikhfa', 'khafi', 'ikhfa_short', pos));
        }
      case 'iqlab':
        if (!heard.substring(lo(hs - 1), hi(he + 1)).contains('۾')) {
          add(u.word, TajweedNote('iqlab', 'khafi', 'iqlab_missed', pos));
        }
      case 'ghunnah' || 'idgham_ghunnah':
        final (n, _, _) = _run(heard, lo(hs - 1), hi(he + 1), u.char);
        if (u.kind == 'idgham_ghunnah' && u.char != 'ن' && moreNun(u, hs, he)) {
          add(
            u.word,
            TajweedNote('idgham', 'khafi', 'idgham_missed', pos, {
              'letter': u.char,
            }),
          );
        } else if (n < u.golden) {
          add(
            u.word,
            TajweedNote(
              u.kind,
              'khafi',
              u.kind == 'ghunnah' ? 'ghunnah_short' : 'idgham_ghunnah_short',
              pos,
            ),
          );
        }
      case 'shadda' || 'idgham':
        final (n, _, _) = _run(heard, lo(hs - 1), hi(he + 1), u.char);
        if (u.kind == 'idgham' && moreNun(u, hs, he)) {
          add(
            u.word,
            TajweedNote('idgham', 'khafi', 'idgham_missed', pos, {
              'letter': u.char,
            }),
          );
        } else if (n == 1) {
          add(
            u.word,
            TajweedNote('shadda', 'jali', 'shadda_missing', pos, {
              'letter': u.char,
            }),
          );
        }
    }
  }

  // whatever the rules did not explain: other letters, other vowels, dropped or added sounds
  const explained = {'ڇ', 'ں', '۾', 'ن', 'م'};
  for (final o in editBlocks(ph, heard)) {
    if (o.tag == 'equal') continue;
    final exp = ph.substring(o.i1, o.i2), got = heard.substring(o.j1, o.j2);
    if (o.i2 > o.i1 && covered.sublist(o.i1, o.i2).every((c) => c)) {
      final ok = {...exp.split(''), ..._long, ...explained};
      if (got.isEmpty || got.split('').every(ok.contains)) continue;
    }
    if (o.tag == 'insert' &&
        ref.units.any(
          (u) =>
              u.kind == 'madd' &&
              u.s <= o.i1 &&
              o.i1 <= u.e &&
              got.split('').every((c) => c == u.char),
        )) {
      continue;
    }
    var w = ref.words - 1;
    for (var k = 0; k < ref.spans.length; k++) {
      if (ref.spans[k].$1 <= o.i1 && o.i1 < ref.spans[k].$2) {
        w = k;
        break;
      }
    }
    span = (o.j1, o.j2);
    if (o.i1 < _onset) continue;
    final eCore = _stripLen(exp), gCore = _stripLen(got);
    if (eCore == gCore) continue;
    if (unsure(o.j1, o.j2, minProbJali)) continue;
    if (o.tag == 'replace' &&
        eCore.length == 1 &&
        gCore.length == 1 &&
        _harakat.contains(eCore) &&
        _harakat.contains(gCore)) {
      notes[w].add(
        TajweedNote('vowel', 'jali', 'vowel', o.i1, {
          'want': eCore,
          'heard': gCore,
        }),
      );
    } else if (o.tag == 'replace') {
      add(
        w,
        TajweedNote('letter', 'jali', 'letter', o.i1, {
          'want': exp,
          'heard': got,
        }),
      );
    } else if (o.tag == 'delete') {
      if (exp.length == 1 && (_long.contains(exp) || _harakat.contains(exp))) {
        continue;
      }
      add(w, TajweedNote('dropped', 'jali', 'dropped', o.i1, {'want': exp}));
    } else if (o.tag == 'insert') {
      if (o.i1 == 0 || o.i1 == ph.length) continue;
      if (got.split('').every(_long.contains)) {
        if (got.length >= 2) {
          add(w, TajweedNote('madd_added', 'khafi', 'madd_added', o.i1));
        }
        continue;
      }
      if (got.length == 1 && _harakat.contains(got)) continue;
      add(w, TajweedNote('added', 'jali', 'added', o.i1, {'heard': got}));
    }
  }

  // a word whose sounds are (almost) all missing was skipped
  for (var k = 0; k < ref.spans.length; k++) {
    final (a, z) = ref.spans[k];
    if (z > a && b[z] - b[a] <= (z - a) ~/ 4) {
      notes[k]
        ..clear()
        ..add(TajweedNote('word', 'jali', 'word_missing', a));
    }
  }

  // the same kind of madd keeps the same length through the recitation
  for (final MapEntry(key: rule, value: seen) in maddSeen.entries) {
    if (!const {
          'MonfaselMaddRule',
          'MottaselMaddRule',
          'AaredMaddRule',
        }.contains(rule) ||
        seen.length < 2) {
      continue;
    }
    final lens = [
      for (final (_, n) in seen)
        if (n != 0) n,
    ];
    if (lens.isEmpty) continue;
    final mx = lens.reduce((x, y) => x > y ? x : y),
        mn = lens.reduce((x, y) => x < y ? x : y);
    if (mx - mn < 2) continue;
    final mean = pyRound(lens.reduce((x, y) => x + y) / lens.length);
    var pick = seen.first;
    for (final x in seen) {
      if ((x.$2 - mean).abs() > (pick.$2 - mean).abs()) pick = x;
    }
    notes[pick.$1].add(
      TajweedNote('$rule:uneven', 'khafi', 'madd_uneven', null, {
        'rule': rule,
        'lens': lens.join(' / '),
      }),
    );
  }

  final stopsAt = ref.ends.isEmpty
      ? const <int>{}
      : ref.ends.sublist(0, ref.ends.length - 1).toSet();
  return [
    for (var k = 0; k < ref.words; k++)
      TajweedWord(ref.index[k], stopsAt.contains(k), notes[k], maddHeard[k]),
  ];
}
