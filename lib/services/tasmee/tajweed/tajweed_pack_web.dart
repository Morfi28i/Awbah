import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:web/web.dart' as web;

import 'tajweed_pack.dart';

/// On the web the checked bytes are kept in Cache Storage (so the pack is
/// downloaded once, not on every visit) and handed to the runtime as a
/// same-origin blob: URL. Cached bytes are checked again before every use.
class TajweedPack {
  static String? _blob;

  static const _cacheName = 'awbah-tajweed-${TajweedModel.revision}';

  static Future<web.Cache?> _cache() async {
    try {
      return await web.window.caches.open(_cacheName).toDart;
    } catch (_) {
      return null; // private mode / storage blocked: download each visit
    }
  }

  static Future<bool> ready() async {
    if (_blob != null) return true;
    final c = await _cache();
    if (c == null) return false;
    try {
      return (await c.match(TajweedModel.url.toJS).toDart) != null;
    } catch (_) {
      return false;
    }
  }

  static Future<void> remove() async {
    final b = _blob;
    if (b != null) web.URL.revokeObjectURL(b);
    _blob = null;
    try {
      await web.window.caches.delete(_cacheName).toDart;
    } catch (_) {}
  }

  static bool _good(Uint8List b) =>
      b.length == TajweedModel.bytes &&
      sha256.convert(b).toString() == TajweedModel.sha256;

  static String _toBlob(Uint8List bytes) => _blob = web.URL.createObjectURL(
    web.Blob(
      [bytes.toJS].toJS,
      web.BlobPropertyBag(type: 'application/octet-stream'),
    ),
  );

  static Future<Uint8List?> _cached(web.Cache c) async {
    try {
      final r = await c.match(TajweedModel.url.toJS).toDart;
      if (r == null) return null;
      final b = (await r.arrayBuffer().toDart).toDart.asUint8List();
      if (_good(b)) return b;
      await c.delete(TajweedModel.url.toJS).toDart; // damaged: fetch again
    } catch (_) {}
    return null;
  }

  static Future<String> open({void Function(double)? progress}) async {
    if (_blob != null) return _blob!;
    await _runtime();
    final cache = await _cache();
    if (cache != null) {
      final b = await _cached(cache);
      if (b != null) return _toBlob(b);
    }
    final client = http.Client();
    try {
      final res = await client
          .send(http.Request('GET', Uri.parse(TajweedModel.url)))
          .timeout(const Duration(seconds: 30));
      if (res.statusCode != 200) {
        throw const TajweedPackException(TajweedPackError.network);
      }
      final buf = BytesBuilder(copy: false);
      await for (final chunk in res.stream.timeout(
        const Duration(seconds: 45),
      )) {
        buf.add(chunk);
        if (buf.length > TajweedModel.bytes) {
          throw const TajweedPackException(TajweedPackError.corrupt);
        }
        progress?.call(buf.length / TajweedModel.bytes);
      }
      final bytes = buf.takeBytes();
      if (!_good(bytes)) {
        throw const TajweedPackException(TajweedPackError.corrupt);
      }
      try {
        await cache
            ?.put(TajweedModel.url.toJS, web.Response(bytes.toJS))
            .toDart;
      } catch (_) {} // quota: still usable for this visit
      return _toBlob(bytes);
    } on TajweedPackException {
      rethrow;
    } catch (_) {
      throw const TajweedPackException(TajweedPackError.network);
    } finally {
      client.close();
    }
  }

  static Future<void>? _loading;

  /// onnxruntime-web (MIT, self-hosted in web/ort/) is only loaded when the
  /// tajweed check is first used, so the app's first paint never pays for it.
  static Future<void> _runtime() => _loading ??= () {
    final done = Completer<void>();
    final s = web.HTMLScriptElement()
      ..src = 'ort/ort.wasm.min.js'
      ..async = true;
    s.onload = ((web.Event _) => done.complete()).toJS;
    s.onerror = ((web.Event _) {
      _loading = null;
      done.completeError(const TajweedPackException(TajweedPackError.network));
    }).toJS;
    web.document.head!.append(s);
    return done.future;
  }();
}
