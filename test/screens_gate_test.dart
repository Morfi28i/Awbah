// T-105: every screen must fit a small phone and large text, and every button
// must have a name. The full matrix is tool/blueprint_sweep.dart (T-106).
@Timeout(Duration(minutes: 2))
library;

import 'package:flutter_test/flutter_test.dart';

import '../tool/blueprint_sweep.dart' as blueprint;

void main() {
  group(
    'Arabic',
    () =>
        blueprint.sweep(frames: const [blueprint.bigText], langs: const ['ar']),
  );
  group(
    'English',
    () => blueprint.sweep(frames: const [blueprint.small], langs: const ['en']),
  );
}
