import 'package:material_ui/material_ui.dart';

/// The official multicolor Google "G", drawn as vector paths in the
/// four brand colors (Ahmed asked for the original logo on the
/// Continue with Google button, 2026-12-27). No downloaded asset and
/// no generic icon font glyph. Paths are the standard 24x24 Google
/// "G" geometry; a tiny parser handles the M/c/l/h/v/z commands
/// they use.
class GoogleLogo extends StatelessWidget {
  const GoogleLogo({super.key, this.size = 20});

  final double size;

  static const _paths = <(String, Color)>[
    (
      'M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 '
          '2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z',
      Color(0xFF4285F4), // blue
    ),
    (
      'M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 '
          '1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z',
      Color(0xFF34A853), // green
    ),
    (
      'M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.07H2.18C1.43 '
          '8.55 1 10.22 1 12s.43 3.45 1.18 4.93l2.85-2.22.81-.62z',
      Color(0xFFFBBC05), // yellow
    ),
    (
      'M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 '
          '1 7.7 1 3.99 3.47 2.18 7.07l3.66 2.84c.87-2.6 3.3-4.53 6.16-4.53z',
      Color(0xFFEA4335), // red
    ),
  ];

  @override
  Widget build(BuildContext context) {
    // Button already announces "Continue with Google".
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _GoogleLogoPainter(),
      ),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.scale(scale);
    for (final (data, color) in GoogleLogo._paths) {
      canvas.drawPath(
        _parseSvgPath(data),
        Paint()
          ..color = color
          ..style = PaintingStyle.fill,
      );
    }
  }

  @override
  bool shouldRepaint(_GoogleLogoPainter oldDelegate) => false;
}

/// Minimal SVG path parser for the commands the Google "G" paths
/// use: M, C/c, S/s, l, h, v, z (absolute M/C/H/V, relative rest).
Path _parseSvgPath(String data) {
  final path = Path();
  final tokens = RegExp(r'[MclhvzHVCSs]|-?\d*\.?\d+(?:e-?\d+)?')
      .allMatches(data)
      .map((m) => m.group(0)!)
      .toList();
  var i = 0;
  var x = 0.0;
  var y = 0.0;
  // Previous cubic second control point, for S/s reflection.
  double? prevX2;
  double? prevY2;
  double next() => double.parse(tokens[i++]);
  bool hasNumber() => i < tokens.length && double.tryParse(tokens[i]) != null;
  while (i < tokens.length) {
    final command = tokens[i++];
    switch (command) {
      case 'M':
        x = next();
        y = next();
        path.moveTo(x, y);
        prevX2 = prevY2 = null;
      case 'C':
        while (hasNumber()) {
          final x1 = next();
          final y1 = next();
          final x2 = next();
          final y2 = next();
          x = next();
          y = next();
          path.cubicTo(x1, y1, x2, y2, x, y);
          prevX2 = x2;
          prevY2 = y2;
        }
      case 'c':
        while (hasNumber()) {
          final x1 = x + next();
          final y1 = y + next();
          final x2 = x + next();
          final y2 = y + next();
          x += next();
          y += next();
          path.cubicTo(x1, y1, x2, y2, x, y);
          prevX2 = x2;
          prevY2 = y2;
        }
      case 'S':
        while (hasNumber()) {
          final x1 = prevX2 == null ? x : 2 * x - prevX2;
          final y1 = prevY2 == null ? y : 2 * y - prevY2;
          final x2 = next();
          final y2 = next();
          x = next();
          y = next();
          path.cubicTo(x1, y1, x2, y2, x, y);
          prevX2 = x2;
          prevY2 = y2;
        }
      case 's':
        while (hasNumber()) {
          final x1 = prevX2 == null ? x : 2 * x - prevX2;
          final y1 = prevY2 == null ? y : 2 * y - prevY2;
          final x2 = x + next();
          final y2 = y + next();
          x += next();
          y += next();
          path.cubicTo(x1, y1, x2, y2, x, y);
          prevX2 = x2;
          prevY2 = y2;
        }
      case 'l':
        prevX2 = prevY2 = null;
        while (hasNumber()) {
          x += next();
          y += next();
          path.lineTo(x, y);
        }
      case 'h':
        prevX2 = prevY2 = null;
        x += next();
        path.lineTo(x, y);
      case 'H':
        prevX2 = prevY2 = null;
        x = next();
        path.lineTo(x, y);
      case 'v':
        prevX2 = prevY2 = null;
        y += next();
        path.lineTo(x, y);
      case 'V':
        prevX2 = prevY2 = null;
        y = next();
        path.lineTo(x, y);
      case 'z':
        path.close();
    }
  }
  return path;
}
