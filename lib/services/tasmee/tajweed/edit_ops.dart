// T-51 tajweed: the edit script between the expected and the heard phonetic
// script, the same alignment as python-Levenshtein / rapidfuzz (used by
// HisnLabs imam.py): common prefix and suffix stripped first, then a
// back-trace that prefers a deletion, then a replacement, then an
// insertion, then a match (3000/3000 random pairs agree with rapidfuzz).
// Checked against Python vectors in test/tajweed_test.dart.

/// One block of [opcodes]: `tag` is equal / replace / delete / insert,
/// `a[i1:i2]` became `b[j1:j2]`.
class EditBlock {
  final String tag;
  final int i1, i2, j1, j2;
  const EditBlock(this.tag, this.i1, this.i2, this.j1, this.j2);
  List<Object> toList() => [tag, i1, i2, j1, j2];
  @override
  String toString() => '($tag $i1 $i2 $j1 $j2)';
}

/// Plain Levenshtein distance (unit costs), on UTF-16 code units: every
/// symbol of the phonetic script is one code unit.
int editDistance(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var prev = List<int>.generate(b.length + 1, (j) => j);
  var cur = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    cur[0] = i;
    final ca = a.codeUnitAt(i - 1);
    for (var j = 1; j <= b.length; j++) {
      final sub = prev[j - 1] + (ca == b.codeUnitAt(j - 1) ? 0 : 1);
      final del = prev[j] + 1, ins = cur[j - 1] + 1;
      cur[j] = sub < del ? (sub < ins ? sub : ins) : (del < ins ? del : ins);
    }
    final t = prev;
    prev = cur;
    cur = t;
  }
  return prev[b.length];
}

class _Op {
  final String tag; // replace / delete / insert
  final int i, j;
  const _Op(this.tag, this.i, this.j);
}

List<_Op> _editops(String a, String b) {
  var pre = 0;
  while (pre < a.length &&
      pre < b.length &&
      a.codeUnitAt(pre) == b.codeUnitAt(pre)) {
    pre++;
  }
  var suf = 0;
  while (suf < a.length - pre &&
      suf < b.length - pre &&
      a.codeUnitAt(a.length - 1 - suf) == b.codeUnitAt(b.length - 1 - suf)) {
    suf++;
  }
  final s1 = a.substring(pre, a.length - suf),
      s2 = b.substring(pre, b.length - suf);
  final n = s1.length, m = s2.length, w = m + 1;
  final d = List<int>.filled((n + 1) * w, 0);
  for (var j = 0; j <= m; j++) {
    d[j] = j;
  }
  for (var i = 1; i <= n; i++) {
    d[i * w] = i;
    final c = s1.codeUnitAt(i - 1);
    for (var j = 1; j <= m; j++) {
      final sub = d[(i - 1) * w + j - 1] + (c == s2.codeUnitAt(j - 1) ? 0 : 1);
      final del = d[(i - 1) * w + j] + 1, ins = d[i * w + j - 1] + 1;
      d[i * w + j] = sub < del
          ? (sub < ins ? sub : ins)
          : (del < ins ? del : ins);
    }
  }
  final ops = <_Op>[];
  var i = n, j = m;
  while (i > 0 && j > 0) {
    final v = d[i * w + j];
    final same = s1.codeUnitAt(i - 1) == s2.codeUnitAt(j - 1);
    if (v == d[(i - 1) * w + j] + 1) {
      i--;
      ops.add(_Op('delete', i + pre, j + pre));
    } else if (!same && v == d[(i - 1) * w + j - 1] + 1) {
      i--;
      j--;
      ops.add(_Op('replace', i + pre, j + pre));
    } else if (v == d[i * w + j - 1] + 1) {
      j--;
      ops.add(_Op('insert', i + pre, j + pre));
    } else {
      i--;
      j--;
    }
  }
  while (i > 0) {
    i--;
    ops.add(_Op('delete', i + pre, j + pre));
  }
  while (j > 0) {
    j--;
    ops.add(_Op('insert', i + pre, j + pre));
  }
  return ops.reversed.toList();
}

/// The blocks that turn [a] into [b], equal blocks included, in order
/// (python-Levenshtein `opcodes`).
List<EditBlock> editBlocks(String a, String b) {
  final ops = _editops(a, b);
  final out = <EditBlock>[];
  var si = 0, di = 0, k = 0;
  while (k < ops.length) {
    final op = ops[k];
    if (si < op.i || di < op.j) {
      out.add(EditBlock('equal', si, op.i, di, op.j));
      si = op.i;
      di = op.j;
    }
    final i0 = si, j0 = di, tag = op.tag;
    while (k < ops.length &&
        ops[k].tag == tag &&
        ops[k].i == si &&
        ops[k].j == di) {
      if (tag != 'insert') si++;
      if (tag != 'delete') di++;
      k++;
    }
    out.add(EditBlock(tag, i0, si, j0, di));
  }
  if (si < a.length || di < b.length) {
    out.add(EditBlock('equal', si, a.length, di, b.length));
  }
  return out;
}
