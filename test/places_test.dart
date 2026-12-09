import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:sakina/data/places.dart';

/// T-27.1: the bundled GeoNames towns parse and are searchable in Arabic and
/// English (no tashkeel, any alef / taa marbuta spelling, no accents).
void main() {
  final all = Places.parse(
    File('assets/places/places.tsv').readAsStringSync(),
  );

  test('the world list is big and well formed', () {
    expect(all.length, greaterThan(30000));
    for (final p in all) {
      expect(p.en, isNotEmpty);
      expect(p.cc.length, 2);
      expect(p.lat.abs(), lessThanOrEqualTo(90));
      expect(p.lng.abs(), lessThanOrEqualTo(180));
      expect(p.tz, contains('/'));
    }
    // every Arab country is covered down to small towns
    expect(all.where((p) => p.cc == 'EG').length, greaterThan(200));
    expect(all.where((p) => p.cc == 'SA').length, greaterThan(100));
  });

  test('Arabic search folds spelling', () {
    final r = Places.search(all, 'اسكندريه');
    expect(r.first.en, 'Alexandria');
    expect(r.first.cc, 'EG');
    expect(Places.search(all, 'طنطا').first.en, 'Tanta');
    expect(Places.search(all, 'مَكَّة').first.cc, 'SA');
  });

  test('English search ignores case and accents', () {
    expect(Places.search(all, 'istanbul').first.cc, 'TR');
    // «München» has no exact match (en is «Munich»); the spelling fallback
    // may only offer German towns written «…Muenchen».
    expect(Places.search(all, 'MUNCHEN').every((p) => p.cc == 'DE'), isTrue);
    expect(Places.search(all, 'munich').first.cc, 'DE');
    expect(Places.search(all, 'zagazig').first.cc, 'EG');
  });

  test('other spellings of a town still find it', () {
    for (final q in const ['Bilbays', 'bilbis', 'Belbeis']) {
      expect(
        Places.search(all, q).any((p) => p.en == 'Bilbeis'),
        isTrue,
        reason: q,
      );
    }
    expect(Places.search(all, 'Ismailiya').first.en, 'Ismailia');
    // a real name still ranks above a skeleton look-alike
    expect(Places.search(all, 'bilbeis').first.en, 'Bilbeis');
  });

  test('one letter is not a search, and results are capped', () {
    expect(Places.search(all, 'ا'), isEmpty);
    expect(Places.search(all, 'al').length, lessThanOrEqualTo(60));
  });

  test('a picked town carries its country’s method and time zone', () {
    final c = Places.search(all, 'jeddah').first.toCity();
    expect(c.method, 'umm_al_qura');
    expect(c.timeZoneId, 'Asia/Riyadh');
    expect(Places.methodFor('EG'), 'egyptian');
    expect(Places.methodFor('GB'), 'muslim_world_league');
  });
}
