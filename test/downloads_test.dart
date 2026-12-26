// Downloads never hang, never save an error page, and leave nothing behind (T-76).
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakina/services/audio.dart';
import 'package:sakina/services/updates.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('awbah_dl');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => dir.path,
        );
    downloadStall = const Duration(milliseconds: 80);
  });
  tearDown(() => dir.delete(recursive: true));

  Future<File?> get(Stream<List<int>> body, {String type = 'audio/mpeg'}) =>
      http.runWithClient(
        () => download('k', 'https://example.test/a.mp3'),
        () => MockClient.streaming(
          (_, _) async =>
              http.StreamedResponse(body, 200, headers: {'content-type': type}),
        ),
      );
  List<String> files() => [
    for (final f in Directory('${dir.path}/audio').listSync())
      f.uri.pathSegments.last,
  ];

  test('a complete file is saved', () async {
    final f = await get(Stream.value(List.filled(1000, 7)));
    expect(await f!.length(), 1000);
    expect(files(), ['k.mp3']);
  });

  test('a connection that goes silent fails instead of hanging', () async {
    final silent = StreamController<List<int>>()..add(List.filled(1000, 7));
    expect(
      await get(silent.stream).timeout(const Duration(seconds: 3)),
      isNull,
    );
    expect(files(), isEmpty);
  });

  test('an error page answered with 200 is not saved as audio', () async {
    final page = Stream.value(List.filled(1000, 60));
    expect(await get(page, type: 'text/html; charset=utf-8'), isNull);
    expect(files(), isEmpty);
  });

  test('old half downloads are removed, running ones are kept', () async {
    final audio = await Directory('${dir.path}/audio').create();
    final old = await File('${audio.path}/x.mp3.1.part').writeAsString('x');
    await old.setLastModified(DateTime.now().subtract(const Duration(days: 2)));
    await File('${audio.path}/y.mp3.2.part').writeAsString('y');
    await get(Stream.value(List.filled(1000, 7)));
    expect(files().toSet(), {'y.mp3.2.part', 'k.mp3'});
  });

  test('update APKs already installed are deleted, newer ones kept', () async {
    for (final v in ['1.2.6.6', '1.2.7.0', '1.2.8.0']) {
      await File('${dir.path}/AWBAH-$v-update.apk').writeAsString('x');
    }
    await File('${dir.path}/keep.json').writeAsString('x');
    await UpdateChecker.dropInstalledApks(dir, current: '1.2.7.0');
    expect(dir.listSync().map((f) => f.uri.pathSegments.last).toSet(), {
      'AWBAH-1.2.8.0-update.apk',
      'keep.json',
    });
  });
}
