// T-51 tajweed: the model's input, Whisper's 80-bin log-mel spectrogram of
// 16 kHz audio (faster-whisper FeatureExtractor: periodic Hann window of 400,
// hop 160, centred with reflect padding, power spectrum, Slaney mel filters,
// log10 clipped 8 below the peak, scaled (x + 4) / 4). No 30 s padding: the
// tajweed model takes any even number of frames up to 3000.
import 'dart:math' as math;
import 'dart:typed_data';

const melSampleRate = 16000, melHop = 160, melFft = 400, melBins = 80;

/// The model hears 0.4 s of silence before and after (its training clips).
const melLead = 6400;

List<Float64List>? _filters;

/// Slaney-style mel filter bank, 80 × 201 (librosa / Whisper).
List<Float64List> melFilters() => _filters ??= () {
  const nFreq = melFft ~/ 2 + 1;
  final fftFreqs = [for (var i = 0; i < nFreq; i++) i * melSampleRate / melFft];
  const maxMel = 45.245640471924965, fSp = 200.0 / 3, minLogHz = 1000.0;
  const minLogMel = minLogHz / fSp;
  final logStep = math.log(6.4) / 27.0;
  final freqs = List<double>.generate(melBins + 2, (i) {
    final m = maxMel * i / (melBins + 1);
    return m >= minLogMel
        ? minLogHz * math.exp(logStep * (m - minLogMel))
        : fSp * m;
  });
  return [
    for (var i = 0; i < melBins; i++)
      Float64List.fromList([
        for (var k = 0; k < nFreq; k++)
          () {
            final lower = -(freqs[i] - fftFreqs[k]) / (freqs[i + 1] - freqs[i]);
            final upper =
                (freqs[i + 2] - fftFreqs[k]) / (freqs[i + 2] - freqs[i + 1]);
            final w = math.max(0.0, math.min(lower, upper));
            // float32 like the reference
            return Float32List.fromList([
              w * 2.0 / (freqs[i + 2] - freqs[i]),
            ])[0];
          }(),
      ]),
  ];
}();

/// Mixed-radix FFT for the fixed size 400 (= 2⁴ × 5²), recursive
/// decimation in time with precomputed twiddles.
class _Fft {
  final int n;
  final Float64List cos, sin;
  _Fft(this.n)
    : cos = Float64List.fromList([
        for (var k = 0; k < n; k++) math.cos(-2 * math.pi * k / n),
      ]),
      sin = Float64List.fromList([
        for (var k = 0; k < n; k++) math.sin(-2 * math.pi * k / n),
      ]);

  void run(
    Float64List re,
    Float64List im,
    Float64List outRe,
    Float64List outIm,
  ) {
    _rec(re, im, 0, 1, n, outRe, outIm, 0);
  }

  int _factor(int m) {
    for (final p in const [4, 2, 5, 3]) {
      if (m % p == 0) return p;
    }
    return m;
  }

  void _rec(
    Float64List re,
    Float64List im,
    int off,
    int stride,
    int m,
    Float64List oRe,
    Float64List oIm,
    int o,
  ) {
    if (m == 1) {
      oRe[o] = re[off];
      oIm[o] = im[off];
      return;
    }
    final p = _factor(m), q = m ~/ p;
    for (var r = 0; r < p; r++) {
      _rec(re, im, off + r * stride, stride * p, q, oRe, oIm, o + r * q);
    }
    final tRe = Float64List(p), tIm = Float64List(p);
    final step = n ~/ m;
    for (var k = 0; k < q; k++) {
      for (var r = 0; r < p; r++) {
        final idx = (r * k * step) % n;
        final xr = oRe[o + r * q + k], xi = oIm[o + r * q + k];
        tRe[r] = xr * cos[idx] - xi * sin[idx];
        tIm[r] = xr * sin[idx] + xi * cos[idx];
      }
      for (var s = 0; s < p; s++) {
        var sr = 0.0, si = 0.0;
        for (var r = 0; r < p; r++) {
          final idx = (r * s * q * step) % n;
          sr += tRe[r] * cos[idx] - tIm[r] * sin[idx];
          si += tRe[r] * sin[idx] + tIm[r] * cos[idx];
        }
        oRe[o + s * q + k] = sr;
        oIm[o + s * q + k] = si;
      }
    }
  }
}

/// [samples]: 16 kHz mono in [-1, 1], already padded with [melLead] of
/// silence on both sides. Returns (frames, data) with data row-major
/// [80 × frames], frames even and at most [maxFrames].
(int, Float32List) logMel(Float32List samples, {int maxFrames = 3000}) {
  final len = samples.length;
  const pad = melFft ~/ 2;
  final padded = Float64List(len + 2 * pad);
  for (var i = 0; i < len; i++) {
    padded[i + pad] = samples[i];
  }
  for (var i = 0; i < pad; i++) {
    // numpy reflect: x[1], x[2]… mirrored without the edge
    padded[pad - 1 - i] = len > i + 1 ? samples[i + 1] : 0;
    padded[pad + len + i] = len - 2 - i >= 0 ? samples[len - 2 - i] : 0;
  }
  final all =
      1 + (padded.length - melFft) ~/ melHop - 1; // the last frame is dropped
  var frames = math.min(maxFrames, all ~/ 2 * 2);
  if (frames < 0) frames = 0;
  final window = Float64List.fromList([
    for (var i = 0; i < melFft; i++)
      Float32List.fromList([0.5 - 0.5 * math.cos(2 * math.pi * i / melFft)])[0],
  ]);
  final fft = _Fft(melFft), filters = melFilters();
  final re = Float64List(melFft),
      im = Float64List(melFft),
      oRe = Float64List(melFft),
      oIm = Float64List(melFft);
  final power = Float64List(melFft ~/ 2 + 1);
  final out = Float32List(melBins * frames);
  // the clipping floor comes from every frame, kept or not (like the reference)
  var peak = -double.infinity;
  for (var t = 0; t < all; t++) {
    final at = t * melHop;
    for (var i = 0; i < melFft; i++) {
      re[i] = Float32List.fromList([padded[at + i] * window[i]])[0];
      im[i] = 0;
    }
    fft.run(re, im, oRe, oIm);
    for (var k = 0; k < power.length; k++) {
      power[k] = oRe[k] * oRe[k] + oIm[k] * oIm[k];
    }
    for (var b = 0; b < melBins; b++) {
      final f = filters[b];
      var s = 0.0;
      for (var k = 0; k < power.length; k++) {
        if (f[k] != 0) s += f[k] * power[k];
      }
      final v = math.log(s < 1e-10 ? 1e-10 : s) / math.ln10;
      if (t < frames) out[b * frames + t] = v;
      if (v > peak) peak = v;
    }
  }
  final floor = peak - 8.0;
  for (var i = 0; i < out.length; i++) {
    out[i] = ((out[i] < floor ? floor : out[i]) + 4.0) / 4.0;
  }
  return (frames, out);
}
