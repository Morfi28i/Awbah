// T-51 tajweed: the Dart port must hear exactly what the Python reference
// (HisnLabs imam.py + quran-transcript, gen/vectors.py) hears.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/services/tasmee/tajweed/edit_ops.dart';
import 'package:sakina/services/tasmee/tajweed/log_mel.dart';
import 'package:sakina/services/tasmee/tajweed/tajweed_engine.dart';
import 'package:sakina/services/tasmee/tajweed/tajweed_listen.dart';
import 'package:sakina/services/tasmee/tajweed/tajweed_ref.dart';

void main() {
  final v = jsonDecode(
    File('test/fixtures/tajweed_vectors.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('edit script matches python-Levenshtein', () {
    for (final c in v['opcodes'] as List) {
      final a = c[0] as String, b = c[1] as String;
      expect(editDistance(a, b), c[2], reason: '$a → $b');
      expect(
        editBlocks(a, b).map((e) => e.toList()).toList(),
        c[3],
        reason: '$a → $b',
      );
    }
  });

  final data = TajweedRefData.fromText(
    File('assets/quran/tajweed_ref.jsonl').readAsStringSync(),
  );

  test('the per-word reference covers the whole Mushaf', () {
    var ayat = 0;
    for (var s = 1; s <= 114; s++) {
      for (var a = 1; ; a++) {
        try {
          if (data.wordCount(s, a) < 1) fail('$s:$a has no words');
          ayat++;
        } on RangeError {
          break;
        }
      }
    }
    expect(ayat, 6236);
  });

  test('a recitation is heard as the Python reference hears it', () {
    for (final c in v['listen'] as List) {
      final note = c['note'];
      final ref = data.recited(
        c['s'] as int,
        c['a'] as int,
        c['heard'] as String,
      );
      expect(ref.phonemes, c['ref'], reason: '$note: expected script');
      expect(ref.stops, c['stops'], reason: '$note: stops');
      expect(ref.restarts, c['restarts'], reason: '$note: restarts');
      final probs = (c['probs'] as List?)
          ?.map((x) => (x as num).toDouble())
          .toList();
      final times = (c['times'] as List?)
          ?.map((x) => (x as num).toDouble())
          .toList();
      final words = tajweedListen(
        ref,
        c['heard'] as String,
        probs: probs,
        times: times,
      );
      final want = c['words'] as List;
      expect(words.length, want.length, reason: note);
      for (var k = 0; k < words.length; k++) {
        final w = words[k], x = want[k];
        expect(w.index, x['i'], reason: '$note #$k');
        expect(w.ok, x['ok'], reason: '$note #$k ok');
        expect(w.stop, x['stop'], reason: '$note #$k stop');
        expect(
          [
            for (final m in w.madd) [m.$1, m.$2],
          ],
          x['madd'],
          reason: '$note #$k madd',
        );
        final got = <List<Object>>[];
        for (final n in w.notes) {
          L10n.lang = 'ar';
          final ar = n.text;
          L10n.lang = 'en';
          got.add([n.rule, n.severity, ar, n.text]);
        }
        expect(got, x['notes'], reason: '$note #$k notes');
      }
    }
    L10n.lang = 'ar';
  });

  test('log-mel input matches Whisper\'s feature extractor', () {
    final m = v['mel'] as Map<String, dynamic>;
    final x = (m['samples'] as List).map((e) => (e as num).toDouble()).toList();
    final audio = Float32List(x.length + 2 * melLead)
      ..setRange(melLead, melLead + x.length, x);
    final one = m['one_second'] as Map<String, dynamic>;
    final (frames, mel) = logMel(audio);
    expect(frames, (one['frames'] as int) ~/ 2 * 2);
    final full = one['all'] as List;
    var worst = 0.0;
    for (var b = 0; b < melBins; b++) {
      for (var t = 0; t < frames; t++) {
        final d = (mel[b * frames + t] - ((full[b] as List)[t] as num)).abs();
        if (d > worst) worst = d;
      }
    }
    expect(worst, lessThan(2e-3), reason: 'every bin of every frame');
    for (final p in one['pick'] as List) {
      final b = p[0] as int, t = p[1] as int;
      if (t >= frames) continue;
      expect(
        mel[b * frames + t],
        closeTo((p[2] as num).toDouble(), 2e-3),
        reason: 'bin $b frame $t',
      );
    }
  });

  test('CTC decoding hears what the reference hears (112:1)', () {
    final c = v['ctc'] as Map<String, dynamic>;
    final rows = (c['logprobs'] as List).cast<List>();
    final classes = rows.first.length;
    final lp = [
      for (final r in rows)
        for (final x in r) (x as num).toDouble(),
    ];
    final h = ctcDecode(lp, rows.length, classes, c['samples'] as int);
    expect(h.heard, c['heard']);
    final probs = (c['probs'] as List).cast<num>();
    final times = (c['times'] as List).cast<num>();
    expect(h.probs.length, probs.length);
    for (var i = 0; i < probs.length; i++) {
      expect(h.probs[i], closeTo(probs[i], 1e-4), reason: 'prob $i');
    }
    expect(h.times.length, times.length);
    for (var i = 0; i < times.length; i++) {
      expect(h.times[i], closeTo(times[i], 1e-6), reason: 'time $i');
    }
  });
}
