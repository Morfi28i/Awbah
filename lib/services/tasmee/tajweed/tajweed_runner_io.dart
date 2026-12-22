import 'dart:typed_data';

import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

class TajweedRunner {
  TajweedRunner._(this._s);
  final OrtSession _s;

  static Future<TajweedRunner> open(String path) async =>
      TajweedRunner._(await OnnxRuntime().createSession(path));

  /// Log-probs, row-major [frames × classes].
  Future<(List<double>, int, int)> run(Float32List mel, int frames) async {
    final melV = await OrtValue.fromList(mel, [1, 80, frames]);
    final riwaya = await OrtValue.fromList(Int64List.fromList([0]), [1]);
    final out = await _s.run({'mel': melV, 'riwaya': riwaya});
    final lpV = out[_s.outputNames.first]!;
    final shape = lpV.shape;
    final lp = (await lpV.asFlattenedList())
        .map((e) => (e as num).toDouble())
        .toList();
    for (final v in [melV, riwaya, ...out.values]) {
      await v.dispose();
    }
    return (lp, shape[1], shape[2]);
  }

  Future<void> close() => _s.close();
}
