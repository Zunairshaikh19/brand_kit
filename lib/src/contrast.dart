import 'dart:math' as math;

/// The WCAG 2 contrast ratio between two opaque ARGB colours, from 1 to 21.
///
/// Alpha is ignored. With a Flutter `Color`, pass `color.toARGB32()`.
double contrastRatio(int argbA, int argbB) {
  final a = _luminance(argbA), b = _luminance(argbB);
  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
}

/// Black or white, whichever is easier to read on [background].
///
/// The better of the two always reaches at least 4.5:1.
int readableOn(int background) {
  const white = 0xFFFFFFFF, black = 0xFF000000;
  // Prefer white when it already passes AA: it is what most brands expect.
  return contrastRatio(white, background) >= 4.5 ? white : black;
}

double _luminance(int argb) {
  double channel(int shift) {
    final c = ((argb >> shift) & 0xFF) / 255;
    return c <= 0.04045
        ? c / 12.92
        : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0);
}
