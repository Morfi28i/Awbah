import 'dart:js_interop';
import 'dart:typed_data';

@JS('ort.InferenceSession.create')
external JSPromise<_Session> _create(JSString url);

@JS('ort.Tensor')
extension type _Tensor._(JSObject _) implements JSObject {
  external factory _Tensor(JSString type, JSAny data, JSArray<JSNumber> dims);
  external JSAny get data;
  external JSArray<JSNumber> get dims;
}

extension type _Session._(JSObject _) implements JSObject {
  external JSPromise<JSObject> run(JSObject feeds);
  external JSArray<JSString> get outputNames;
  external JSPromise<JSAny?> release();
}

@JS('BigInt64Array')
extension type _BigInt64Array._(JSObject _) implements JSObject {
  external factory _BigInt64Array(JSNumber length);
}

@JS('Object')
extension type _Obj._(JSObject _) implements JSObject {
  external factory _Obj();
}

@JS('Reflect.set')
external void _set(JSObject target, JSString key, JSAny? value);

@JS('Reflect.get')
external JSAny? _get(JSObject target, JSString key);

class TajweedRunner {
  TajweedRunner._(this._s);
  final _Session _s;

  static Future<TajweedRunner> open(String url) async =>
      TajweedRunner._(await _create(url.toJS).toDart);

  Future<(List<double>, int, int)> run(Float32List mel, int frames) async {
    final feeds = _Obj();
    _set(
      feeds,
      'mel'.toJS,
      _Tensor('float32'.toJS, mel.toJS, [1.toJS, 80.toJS, frames.toJS].toJS),
    );
    // riwaya 0 (Hafs): a zero-filled BigInt64Array
    _set(
      feeds,
      'riwaya'.toJS,
      _Tensor('int64'.toJS, _BigInt64Array(1.toJS), [1.toJS].toJS),
    );
    final out = await _s.run(feeds).toDart;
    final t = _get(out, _s.outputNames.toDart.first)! as _Tensor;
    final dims = t.dims.toDart.map((d) => d.toDartInt).toList();
    final data = (t.data as JSFloat32Array).toDart;
    return (
      List<double>.generate(data.length, (i) => data[i]),
      dims[1],
      dims[2],
    );
  }

  Future<void> close() async {
    await _s.release().toDart;
  }
}
