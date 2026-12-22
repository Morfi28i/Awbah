// T-51 tajweed: the offline model, fetched once with the user's consent.
//
// HisnLabs/tajweed-v2 (Apache-2.0), int8 ONNX, pinned to one revision and
// checked byte for byte (SHA-256) before it is ever opened: a file that does
// not match is deleted, never run.
export 'tajweed_pack_io.dart'
    if (dart.library.js_interop) 'tajweed_pack_web.dart';

class TajweedModel {
  static const revision = 'b3b0503d32b4d9a8a0447880b4564fd3e9d69c15';
  static const url =
      'https://huggingface.co/HisnLabs/tajweed-v2/resolve/$revision/onnx/model-int8.onnx';
  static const bytes = 23173931;
  static const sha256 =
      '79cca1a2fc7ef81e325a3071a5f26cfec69203ef2c63177549065cdc1022c373';

  /// «٢٣ م.ب» / «23 MB» for the consent line.
  static int get megabytes => (bytes / 1e6).round();
}

/// Why the model could not be made ready.
enum TajweedPackError { network, corrupt, storage }

class TajweedPackException implements Exception {
  final TajweedPackError error;
  const TajweedPackException(this.error);
  @override
  String toString() => 'TajweedPackException($error)';
}
