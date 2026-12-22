// T-51 tajweed: runs the model. Android / iOS: flutter_onnxruntime (native
// ONNX Runtime). Web: onnxruntime-web directly through js_interop (the
// plugin's web side does not work under the WASM build).
export 'tajweed_runner_io.dart'
    if (dart.library.js_interop) 'tajweed_runner_web.dart';
