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

/// FFT for the fixed size 400 (= 4 × 4 × 5 × 5): Stockham, in place of its own
/// two buffers, so a second of audio costs no allocation.
class _Fft {
  static const n = melFft;
  static const _radix = [4, 4, 5, 5];
  Float64List re = Float64List(n), im = Float64List(n);
  Float64List _re2 = Float64List(n), _im2 = Float64List(n);
  final _cos = Float64List.fromList([
    for (var k = 0; k < n; k++) math.cos(-2 * math.pi * k / n),
  ]);
  final _sin = Float64List.fromList([
    for (var k = 0; k < n; k++) math.sin(-2 * math.pi * k / n),
  ]);

  /// Transforms [re] + i·[im]; the result is in the same two fields.
  void run() {
    var len = n, stride = 1;
    for (final p in _radix) {
      final m = len ~/ p;
      p == 4 ? _four(m, stride) : _five(m, stride);
      final r = re, i = im;
      re = _re2;
      im = _im2;
      _re2 = r;
      _im2 = i;
      len = m;
      stride *= p;
    }
  }

  void _four(int m, int s) {
    final xr = re, xi = im, yr = _re2, yi = _im2;
    for (var k = 0; k < m; k++) {
      final t = k * s;
      final c1 = _cos[t], s1 = _sin[t];
      final c2 = _cos[2 * t], s2 = _sin[2 * t];
      final c3 = _cos[3 * t], s3 = _sin[3 * t];
      for (var q = 0; q < s; q++) {
        final a = q + s * k, b = a + s * m, c = b + s * m, d = c + s * m;
        final acR = xr[a] + xr[c], acI = xi[a] + xi[c];
        final amR = xr[a] - xr[c], amI = xi[a] - xi[c];
        final bdR = xr[b] + xr[d], bdI = xi[b] + xi[d];
        final bmR = xr[b] - xr[d], bmI = xi[b] - xi[d];
        final o = q + s * 4 * k;
        yr[o] = acR + bdR;
        yi[o] = acI + bdI;
        final r1 = amR + bmI, i1 = amI - bmR;
        yr[o + s] = r1 * c1 - i1 * s1;
        yi[o + s] = r1 * s1 + i1 * c1;
        final r2 = acR - bdR, i2 = acI - bdI;
        yr[o + 2 * s] = r2 * c2 - i2 * s2;
        yi[o + 2 * s] = r2 * s2 + i2 * c2;
        final r3 = amR - bmI, i3 = amI + bmR;
        yr[o + 3 * s] = r3 * c3 - i3 * s3;
        yi[o + 3 * s] = r3 * s3 + i3 * c3;
      }
    }
  }

  static final double _c1 = math.cos(2 * math.pi / 5),
      _c2 = math.cos(4 * math.pi / 5),
      _s1 = math.sin(2 * math.pi / 5),
      _s2 = math.sin(4 * math.pi / 5);

  void _five(int m, int s) {
    final xr = re, xi = im, yr = _re2, yi = _im2;
    final c1 = _c1, c2 = _c2, s1 = _s1, s2 = _s2;
    for (var k = 0; k < m; k++) {
      final t = k * s;
      final w1r = _cos[t], w1i = _sin[t];
      final w2r = _cos[2 * t], w2i = _sin[2 * t];
      final w3r = _cos[3 * t], w3i = _sin[3 * t];
      final w4r = _cos[4 * t], w4i = _sin[4 * t];
      for (var q = 0; q < s; q++) {
        final a = q + s * k;
        final b = a + s * m, c = b + s * m, d = c + s * m, e = d + s * m;
        final beR = xr[b] + xr[e], beI = xi[b] + xi[e];
        final bmR = xr[b] - xr[e], bmI = xi[b] - xi[e];
        final cdR = xr[c] + xr[d], cdI = xi[c] + xi[d];
        final cmR = xr[c] - xr[d], cmI = xi[c] - xi[d];
        final o = q + s * 5 * k;
        yr[o] = xr[a] + beR + cdR;
        yi[o] = xi[a] + beI + cdI;
        final p1r = xr[a] + c1 * beR + c2 * cdR;
        final p1i = xi[a] + c1 * beI + c2 * cdI;
        final m1r = s1 * bmR + s2 * cmR, m1i = s1 * bmI + s2 * cmI;
        final p2r = xr[a] + c2 * beR + c1 * cdR;
        final p2i = xi[a] + c2 * beI + c1 * cdI;
        final m2r = s2 * bmR - s1 * cmR, m2i = s2 * bmI - s1 * cmI;
        final r1 = p1r + m1i, i1 = p1i - m1r;
        final r4 = p1r - m1i, i4 = p1i + m1r;
        final r2 = p2r + m2i, i2 = p2i - m2r;
        final r3 = p2r - m2i, i3 = p2i + m2r;
        yr[o + s] = r1 * w1r - i1 * w1i;
        yi[o + s] = r1 * w1i + i1 * w1r;
        yr[o + 2 * s] = r2 * w2r - i2 * w2i;
        yi[o + 2 * s] = r2 * w2i + i2 * w2r;
        yr[o + 3 * s] = r3 * w3r - i3 * w3i;
        yi[o + 3 * s] = r3 * w3i + i3 * w3r;
        yr[o + 4 * s] = r4 * w4r - i4 * w4i;
        yi[o + 4 * s] = r4 * w4i + i4 * w4r;
      }
    }
  }
}

/// [samples]: 16 kHz mono in [-1, 1], already padded with [melLead] of
/// silence on both sides. Returns (frames, data) with data row-major
/// [80 × frames], frames even and at most [maxFrames].
(int, Float32List) logMel(Float32List samples, {int maxFrames = 3000}) {
  final len = samples.length;
  const pad = melFft ~/ 2, bins = melFft ~/ 2 + 1;
  final padded = Float32List(len + 2 * pad)..setRange(pad, pad + len, samples);
  for (var i = 0; i < pad; i++) {
    // numpy reflect: x[1], x[2]… mirrored without the edge
    padded[pad - 1 - i] = len > i + 1 ? samples[i + 1] : 0;
    padded[pad + len + i] = len - 2 - i >= 0 ? samples[len - 2 - i] : 0;
  }
  final all =
      1 + (padded.length - melFft) ~/ melHop - 1; // the last frame is dropped
  var frames = math.min(maxFrames, all ~/ 2 * 2);
  if (frames < 0) frames = 0;
  final window = Float32List.fromList([
    for (var i = 0; i < melFft; i++)
      0.5 - 0.5 * math.cos(2 * math.pi * i / melFft),
  ]);
  final filters = melFilters();
  // each filter covers only a few bins: [from, to)
  final from = Int32List(melBins), to = Int32List(melBins);
  for (var b = 0; b < melBins; b++) {
    final f = filters[b];
    var lo = 0, hi = bins;
    while (lo < hi && f[lo] == 0) {
      lo++;
    }
    while (hi > lo && f[hi - 1] == 0) {
      hi--;
    }
    from[b] = lo;
    to[b] = hi;
  }
  final fft = _Fft();
  // the reference rounds the windowed audio to float32
  final one = Float32List(melFft), two = Float32List(melFft);
  final p1 = Float64List(bins), p2 = Float64List(bins);
  final out = Float32List(melBins * frames);
  // the clipping floor comes from every frame, kept or not (like the reference)
  var peak = -double.infinity;
  void keep(int t, Float64List power) {
    for (var b = 0; b < melBins; b++) {
      final f = filters[b], hi = to[b];
      var s = 0.0;
      for (var k = from[b]; k < hi; k++) {
        s += f[k] * power[k];
      }
      final v = math.log(s < 1e-10 ? 1e-10 : s) / math.ln10;
      if (t < frames) out[b * frames + t] = v;
      if (v > peak) peak = v;
    }
  }

  // two frames share one complex transform
  for (var t = 0; t < all; t += 2) {
    final a = t * melHop, b = a + melHop, both = t + 1 < all;
    final re = fft.re, im = fft.im;
    for (var i = 0; i < melFft; i++) {
      one[i] = padded[a + i] * window[i];
      two[i] = both ? padded[b + i] * window[i] : 0;
      re[i] = one[i];
      im[i] = two[i];
    }
    fft.run();
    final fr = fft.re, fi = fft.im;
    for (var k = 0; k < bins; k++) {
      final j = k == 0 ? 0 : melFft - k;
      final xr = (fr[k] + fr[j]) / 2, xi = (fi[k] - fi[j]) / 2;
      final yr = (fi[k] + fi[j]) / 2, yi = (fr[j] - fr[k]) / 2;
      p1[k] = xr * xr + xi * xi;
      p2[k] = yr * yr + yi * yi;
    }
    keep(t, p1);
    if (both) keep(t + 1, p2);
  }
  final floor = peak - 8.0;
  for (var i = 0; i < out.length; i++) {
    out[i] = ((out[i] < floor ? floor : out[i]) + 4.0) / 4.0;
  }
  return (frames, out);
}
