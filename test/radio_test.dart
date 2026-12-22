import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakina/data/quran_radio.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/services/radio.dart';
import 'package:shared_preferences/shared_preferences.dart';

// T-75: the live Qur'an radio.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final r = QuranRadio.I;
  final opened = <String>[];
  var down = <String>{};

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('xyz.luan/audioplayers'),
          (_) async => null,
        );
    await Settings.I.load();
    opened.clear();
    down = {};
    Settings.I
      ..radioAfterAdhan = true
      ..radioLast = '';
    QuranRadio.debugPlay = (u) async {
      opened.add(u);
      if (down.contains(u)) throw Exception('down');
    };
    await r.stop();
  });

  test('every station is HTTPS, unique and placed on the map', () {
    expect(radioStations.map((s) => s.id).toSet().length, radioStations.length);
    for (final s in radioStations) {
      expect(s.cc.length, 2, reason: s.id);
      expect(s.urls, isNotEmpty, reason: s.id);
      for (final u in s.urls) {
        expect(Uri.parse(u).scheme, 'https', reason: u);
      }
      expect(s.lat.abs() <= 90 && s.lng.abs() <= 180, isTrue);
    }
  });

  test('the nearest station comes first', () {
    expect(radioNearest(30.04, 31.24).first.id, 'eg');
    expect(radioNearest(21.42, 39.83).first.id, 'sa');
    expect(radioNearest(25.2, 55.27).first.id, 'ae');
    expect(radioNearest(-6.2, 106.8).first.id, 'id');
    expect(radioNearest(0, 0).length, radioStations.length);
  });

  test('plays, remembers the station and stops', () async {
    final s = radioById('sa')!;
    await r.toggle(s);
    expect(r.state, RadioState.live);
    expect(r.isOn(s), isTrue);
    expect(Settings.I.radioLast, 'sa');
    await r.toggle(s);
    expect(r.state, RadioState.idle);
  });

  test('a dead stream falls back to the next one, then says it failed', () async {
    final s = radioById('eg')!;
    down = {s.urls.first};
    await r.play(s);
    expect(opened, s.urls);
    expect(r.state, RadioState.live);
    await r.stop();
    down = s.urls.toSet();
    await r.play(s);
    expect(r.state, RadioState.failed);
    expect(r.on, isFalse);
  });

  test('the adhan silences it; it comes back only when asked to', () async {
    final s = radioById('om')!;
    await r.play(s);
    await r.debugAdhan(start: true);
    expect(r.state, RadioState.waiting);
    await r.debugAdhan(start: false);
    expect(r.state, RadioState.live);
    Settings.I.radioAfterAdhan = false;
    await r.debugAdhan(start: true);
    expect(r.state, RadioState.idle);
    await r.debugAdhan(start: false);
    expect(r.state, RadioState.idle);
  });

  test('a redirect to http:// is followed on https://', () async {
    final c = MockClient(
      (q) async => q.url.host == 'a.test'
          ? http.Response('', 302, headers: {'location': 'http://b.test/x?k=1'})
          : http.Response('', 200),
    );
    expect(
      await QuranRadio.secureUrl('https://a.test/s', client: c),
      'https://b.test/x?k=1',
    );
  });

  test('the radio settings survive a save, and damaged ones do not', () async {
    Settings.I
      ..radioFavs = {'eg', 'tr'}
      ..radioVolume = 0.4
      ..radioAutoplay = true;
    await Settings.I.save();
    Settings.I
      ..radioFavs = {}
      ..radioVolume = 1
      ..radioAutoplay = false;
    await Settings.I.load();
    expect(Settings.I.radioFavs, {'eg', 'tr'});
    expect(Settings.I.radioVolume, 0.4);
    expect(Settings.I.radioAutoplay, isTrue);
  });
}
