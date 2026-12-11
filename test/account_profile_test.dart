import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakina/services/drive_backup.dart';

// T-45: the Drive copy never carries where the phone is, and a restore keeps
// this phone's own place.
void main() {
  Map<String, dynamic> backup(Map<String, dynamic> settings) => {
    'app': 'AWBAH',
    'prefs': {
      'sakina.settings.v1': jsonEncode(settings),
      'read.mark': 'x',
    },
  };

  Map<String, dynamic> settingsOf(Map<String, dynamic> b) =>
      jsonDecode((b['prefs'] as Map)['sakina.settings.v1'] as String)
          as Map<String, dynamic>;

  test('upload strips city, coordinates and time zone', () {
    final out = DriveBackup.withoutPlace(
      backup({
        'name': 'Morfi',
        'city': 'Cairo',
        'lat': 30.0,
        'lng': 31.2,
        'manual': true,
        'timeZoneId': 'Africa/Cairo',
        'streak': 4,
      }),
    );
    final j = settingsOf(out);
    for (final k in DriveBackup.placeKeys) {
      expect(j.containsKey(k), isFalse, reason: k);
    }
    expect(j['name'], 'Morfi');
    expect(j['streak'], 4);
    expect((out['prefs'] as Map)['read.mark'], 'x');
  });

  test('restore keeps this phone place, even from an old copy with a place', () {
    final cloud = backup({'name': 'Morfi', 'city': 'Riyadh', 'lat': 24.7});
    final local = jsonEncode({
      'city': 'Giza',
      'lat': 30.01,
      'lng': 31.2,
      'manual': false,
      'timeZoneId': 'Africa/Cairo',
    });
    final j = settingsOf(DriveBackup.mergePlace(cloud, local));
    expect(j['city'], 'Giza');
    expect(j['lat'], 30.01);
    expect(j['timeZoneId'], 'Africa/Cairo');
    expect(j['name'], 'Morfi');
  });

  test('restore on a fresh phone brings no place at all', () {
    final j = settingsOf(
      DriveBackup.mergePlace(backup({'city': 'Riyadh', 'name': 'M'}), null),
    );
    expect(j.containsKey('city'), isFalse);
    expect(j['name'], 'M');
  });

  test('the account page is offered once and remembered', () async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    expect(Settings.I.accountPitched, isFalse);
    Settings.I.accountPitched = true;
    await Settings.I.save();
    Settings.I.accountPitched = false;
    await Settings.I.load();
    expect(Settings.I.accountPitched, isTrue);
  });

  test('a crafted backup cannot break settings loading', () async {
    SharedPreferences.setMockInitialValues({
      'sakina.settings.v1': jsonEncode({
        'pitched': 'yes',
        'salawatFrom': 'evil',
        'salawatTo': [1],
        'salawatEvery': 'evil', // T-48: any 0–1440 is valid now; junk falls back
        'salawatSound': '../../x',
        'name': 'M',
      }),
    });
    await Settings.I.load();
    expect(Settings.I.accountPitched, isFalse);
    expect(Settings.I.salawatEvery, 60);
    expect(Settings.I.salawatSound, 'voice');
    expect(Settings.I.salawatTo > Settings.I.salawatFrom, isTrue);
    expect(Settings.I.name, 'M');
  });
}
