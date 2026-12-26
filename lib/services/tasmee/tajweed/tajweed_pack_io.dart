import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'tajweed_pack.dart';

class TajweedPack {
  static Future<File> _file() async {
    final dir = Directory(
      '${(await getApplicationSupportDirectory()).path}/tajweed',
    );
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return File('${dir.path}/model-int8.onnx');
  }

  /// Already downloaded and of the right size (the full SHA-256 was checked
  /// when it was written; the file lives in the app's private storage).
  static Future<bool> ready() async {
    final f = await _file();
    return f.existsSync() && f.lengthSync() == TajweedModel.bytes;
  }

  static Future<void> remove() async {
    final f = await _file();
    if (f.existsSync()) f.deleteSync();
  }

  /// The model's path for the ONNX runtime, downloading and checking it the
  /// first time. [progress] gets 0..1.
  static Future<String> open({void Function(double)? progress}) async {
    final f = await _file();
    if (await ready()) return f.path;
    final part = File('${f.path}.part');
    final client = http.Client();
    try {
      final res = await client
          .send(http.Request('GET', Uri.parse(TajweedModel.url)))
          .timeout(const Duration(seconds: 30));
      if (res.statusCode != 200) {
        throw const TajweedPackException(TajweedPackError.network);
      }
      final sink = part.openWrite();
      final digest = _DigestSink();
      final hasher = sha256.startChunkedConversion(digest);
      var got = 0;
      try {
        await for (final chunk in res.stream.timeout(
          const Duration(seconds: 45),
        )) {
          got += chunk.length;
          if (got > TajweedModel.bytes) {
            throw const TajweedPackException(TajweedPackError.corrupt);
          }
          hasher.add(chunk);
          sink.add(chunk);
          progress?.call(got / TajweedModel.bytes);
        }
      } finally {
        await sink.close();
      }
      hasher.close();
      if (got != TajweedModel.bytes ||
          digest.value.toString() != TajweedModel.sha256) {
        if (part.existsSync()) part.deleteSync();
        throw const TajweedPackException(TajweedPackError.corrupt);
      }
      part.renameSync(f.path);
      return f.path;
    } on TajweedPackException {
      rethrow;
    } on FileSystemException {
      if (part.existsSync()) part.deleteSync();
      throw const TajweedPackException(TajweedPackError.storage);
    } catch (_) {
      if (part.existsSync()) part.deleteSync();
      throw const TajweedPackException(TajweedPackError.network);
    } finally {
      client.close();
    }
  }
}

class _DigestSink implements Sink<Digest> {
  late Digest value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}
