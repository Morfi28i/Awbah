// T-77: an update download survives a bad connection, and every failure has
// its own message.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakina/services/update_job.dart';
import 'package:sakina/services/updates.dart';

void main() {
  late Directory dir;
  late File part;
  final body = List.generate(1000, (i) => i % 251);
  final asked = <String?>[];

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('awbah_up');
    part = File('${dir.path}/a.apk.part');
    asked.clear();
  });
  tearDown(() => dir.delete(recursive: true));

  /// A server that hands out [cuts] bytes per answer, then drops.
  Future<void> fetch(
    List<int> cuts, {
    bool ranges = true,
    int? size = 1000,
    int tries = 3,
  }) => http.runWithClient(
    () => fetchUpdate(
      Uri.parse('https://example.test/a.apk'),
      part,
      size: size,
      tries: tries,
      stall: const Duration(milliseconds: 80),
      wait: (_) => Duration.zero,
    ),
    () => MockClient.streaming((req, _) async {
      final range = req.headers['Range'];
      asked.add(range);
      final n = asked.length <= cuts.length ? cuts[asked.length - 1] : 0;
      if (n < 0) throw const SocketException('offline');
      final from = ranges && range != null
          ? int.parse(range.substring(6, range.length - 1))
          : 0;
      final end = (from + n).clamp(0, body.length);
      return http.StreamedResponse(
        Stream.value(body.sublist(from, end)),
        from > 0 ? 206 : 200,
        contentLength: body.length - from,
      );
    }),
  );

  test('a dropped connection carries on from where it stopped', () async {
    await fetch([400, 300, 300]);
    expect(asked, [null, 'bytes=400-', 'bytes=700-']);
    expect(part.readAsBytesSync(), body);
  });

  test('a server that ignores the range starts the file over', () async {
    await fetch([400, 1000], ranges: false);
    expect(part.readAsBytesSync(), body);
  });

  test('a finished file is not fetched again', () async {
    part.writeAsBytesSync(body);
    await fetch([]);
    expect(asked, isEmpty);
  });

  test('no internet at all says so, and keeps what arrived', () async {
    await expectLater(
      fetch([400, -1, -1, -1, -1]),
      throwsA(
        isA<UpdateStopped>().having((e) => e.why, 'why', UpdateTrouble.network),
      ),
    );
    expect(part.lengthSync(), 400);
  });

  test('only the network is ever called the network', () {
    for (final w in [
      'storage',
      'corrupt',
      'untrusted',
      'otherKey',
      'older',
      'blocked',
      'cancelled',
      'failed',
      'something new',
    ]) {
      final m = UpdateTrouble.of(w);
      expect(m, isNot(UpdateTrouble.network), reason: w);
      expect(m.message, isNot(contains('النت')), reason: w);
    }
  });

  test('a stopped install always leaves the ordinary way open', () {
    for (final w in ['blocked', 'failed', 'cancelled']) {
      expect(UpdateTrouble.of(w).canOpenFile, isTrue, reason: w);
    }
    for (final w in ['untrusted', 'otherKey', 'older', 'corrupt']) {
      expect(UpdateTrouble.of(w).canOpenFile, isFalse, reason: w);
    }
  });

  test('only AWBAH releases are downloaded, checked against GitHub', () {
    UpdateInfo at(String url) =>
        UpdateInfo(version: '9', notes: '', url: '', mobileUniversalUrl: url);
    expect(
      UpdateChecker.checkedApkUrl(
        at('https://github.com/Morfi28i/Awbah/releases/download/v9/a.apk'),
      ).host,
      'github.com',
    );
    for (final bad in [
      'http://github.com/Morfi28i/Awbah/releases/download/v9/a.apk',
      'https://github.com/other/Awbah/releases/download/v9/a.apk',
      'https://evil.test/Morfi28i/Awbah/releases/download/v9/a.apk',
    ]) {
      expect(() => UpdateChecker.checkedApkUrl(at(bad)), throwsFormatException);
    }
    final sha = 'a' * 64;
    expect(UpdateChecker.assetFacts({'digest': 'sha256:$sha', 'size': 5}), (
      sha,
      5,
    ));
    expect(UpdateChecker.assetFacts({'digest': 'md5:1'}), (null, null));
  });
}
