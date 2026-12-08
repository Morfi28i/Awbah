/// Turns a GitHub release body into the short, friendly «what's new» text a
/// user reads in the update sheet and notification:
/// - picks the `<!-- LANG:AR -->` or `<!-- LANG:EN -->` section for the app's
///   language (falls back to the whole body for older releases);
/// - drops the engineering detail: headings, code fences, tables, links,
///   checksums and lines tagged `<!-- DEV -->`;
/// - turns list items into calm «• » bullets.
String userNotes(String body, {required bool ar}) {
  var text = body.replaceAll('\r\n', '\n');
  final arTag = RegExp(r'<!--\s*LANG:AR\s*-->', caseSensitive: false);
  final enTag = RegExp(r'<!--\s*LANG:EN\s*-->', caseSensitive: false);
  final a = arTag.firstMatch(text), e = enTag.firstMatch(text);
  if (a != null || e != null) {
    final want = ar ? a : e;
    final other = ar ? e : a;
    final pick = want ?? other!; // the other language beats nothing
    final start = pick.end;
    final next = [
      a,
      e,
    ].where((m) => m != null && m.start > pick.start).map((m) => m!.start);
    final end = next.isEmpty
        ? text.length
        : next.reduce((x, y) => x < y ? x : y);
    text = text.substring(start, end);
  }
  final out = <String>[];
  var inCode = false;
  for (var line in text.split('\n')) {
    final t = line.trim();
    if (t.startsWith('```')) {
      inCode = !inCode;
      continue;
    }
    if (inCode || t.isEmpty) continue;
    if (t.contains('<!-- DEV') || t.startsWith('|') || t.startsWith('<')) {
      continue;
    }
    if (RegExp(
      r'\b(sha-?256|sha-?1|apksigner|gradle|versionCode|ci|commit)\b',
      caseSensitive: false,
    ).hasMatch(t)) {
      continue;
    }
    line = t
        .replaceAll(RegExp(r'!\[[^\]]*\]\([^)]*\)'), '') // images
        .replaceAllMapped(
          RegExp(r'\[([^\]]+)\]\([^)]*\)'),
          (m) => m[1]!,
        ) // links → text
        .replaceAll(RegExp(r'`([^`]*)`'), r'$1')
        .replaceAll(RegExp(r'\*\*|__|\*|~~'), '')
        .trim();
    line = line.replaceAllMapped(RegExp(r'`([^`]*)`'), (m) => m[1]!);
    if (line.startsWith('#')) {
      final h = line.replaceFirst(RegExp(r'^#+\s*'), '');
      if (h.isNotEmpty) out.add(h);
      continue;
    }
    if (RegExp(r'^([-+•]|\d+[.)])\s+').hasMatch(line)) {
      line = '• ${line.replaceFirst(RegExp(r'^([-+•]|\d+[.)])\s+'), '')}';
    }
    if (line.isNotEmpty && line != '•') out.add(line);
  }
  return out.join('\n').trim();
}
