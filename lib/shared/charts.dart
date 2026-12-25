import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';

/// Clean custom-painted charts (no chart package dependency).
/// Every chart is paired with labels and a text summary by its caller,
/// so the information is never locked inside the drawing.

/// Grouped income (accent) vs spending (neutral) bars.
/// [buckets] entries are (label, incomeMinor, spentMinor).
class IncomeExpenseBars extends StatelessWidget {
  const IncomeExpenseBars({
    super.key,
    required this.buckets,
    this.height = 150,
  });

  final List<(String, int, int)> buckets;
  final double height;

  @override
  Widget build(BuildContext context) {
    final maxValue = buckets.fold<int>(
      0,
      (m, b) => math.max(m, math.max(b.$2, b.$3.abs())),
    );
    return Semantics(
      label: 'Income versus spending chart with ${buckets.length} periods',
      child: SizedBox(
        height: height,
        child: CustomPaint(
          size: Size.infinite,
          painter: _BarsPainter(
            buckets: buckets,
            maxValue: maxValue,
            incomeColor: context.accent,
            spentColor: context.secondaryText.withValues(alpha: 0.55),
            labelColor: context.secondaryText,
            gridColor: context.borderColor,
          ),
        ),
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({
    required this.buckets,
    required this.maxValue,
    required this.incomeColor,
    required this.spentColor,
    required this.labelColor,
    required this.gridColor,
  });

  final List<(String, int, int)> buckets;
  final int maxValue;
  final Color incomeColor;
  final Color spentColor;
  final Color labelColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    const labelHeight = 20.0;
    final chartHeight = size.height - labelHeight;
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, chartHeight),
      Offset(size.width, chartHeight),
      gridPaint,
    );

    if (buckets.isEmpty) return;
    final groupWidth = size.width / buckets.length;
    final barWidth = math.min(14.0, groupWidth / 3.2);

    for (var i = 0; i < buckets.length; i++) {
      final (label, income, spent) = buckets[i];
      final centerX = groupWidth * i + groupWidth / 2;
      void bar(double x, int value, Color color) {
        final h = maxValue == 0
            ? 0.0
            : (value.abs() / maxValue) * (chartHeight - 8);
        if (h <= 0) return;
        final rect = RRect.fromRectAndCorners(
          Rect.fromLTWH(x, chartHeight - h, barWidth, h),
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
        );
        canvas.drawRRect(rect, Paint()..color = color);
      }

      bar(centerX - barWidth - 2, income, incomeColor);
      bar(centerX + 2, spent, spentColor);

      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(color: labelColor, fontSize: 10.5),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(
        canvas,
        Offset(centerX - textPainter.width / 2, chartHeight + 5),
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.buckets != buckets || old.maxValue != maxValue;
}

/// Donut chart for category shares. [slices] are (label, valueMinor);
/// colours cycle through a restrained palette derived from the accent.
class DonutChart extends StatelessWidget {
  const DonutChart({super.key, required this.slices, this.size = 150});

  final List<(String, int)> slices;
  final double size;

  static List<Color> palette(BuildContext context) {
    final accent = context.accent;
    final secondary = context.secondaryText;
    return [
      accent,
      accent.withValues(alpha: 0.65),
      secondary.withValues(alpha: 0.8),
      accent.withValues(alpha: 0.4),
      secondary.withValues(alpha: 0.5),
      accent.withValues(alpha: 0.25),
      secondary.withValues(alpha: 0.3),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = palette(context);
    return Semantics(
      label: 'Category spending donut chart',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _DonutPainter(
            slices: slices,
            colors: colors,
            trackColor: context.borderColor,
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.slices,
    required this.colors,
    required this.trackColor,
  });

  final List<(String, int)> slices;
  final List<Color> colors;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<int>(0, (s, e) => s + e.$2.abs());
    final rect = Offset.zero & size;
    const stroke = 20.0;
    final arcRect = rect.deflate(stroke / 2 + 2);
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = trackColor;
    canvas.drawArc(arcRect, 0, math.pi * 2, false, trackPaint);
    if (total == 0) return;

    var start = -math.pi / 2;
    for (var i = 0; i < slices.length; i++) {
      final sweep = (slices[i].$2.abs() / total) * math.pi * 2;
      if (sweep <= 0) continue;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt
        ..color = colors[i % colors.length];
      // Small gap between slices for a calm, precise look.
      canvas.drawArc(
        arcRect,
        start + 0.015,
        math.max(0, sweep - 0.03),
        false,
        paint,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.slices != slices;
}

/// Balance trend line with a soft area fill.
class TrendLine extends StatelessWidget {
  const TrendLine({super.key, required this.points, this.height = 120});

  final List<int> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Balance trend line chart',
      child: SizedBox(
        height: height,
        child: CustomPaint(
          size: Size.infinite,
          painter: _TrendPainter(
            points: points,
            lineColor: context.accent,
            fillColor: context.accent.withValues(alpha: 0.12),
            gridColor: context.borderColor,
          ),
        ),
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.points,
    required this.lineColor,
    required this.fillColor,
    required this.gridColor,
  });

  final List<int> points;
  final Color lineColor;
  final Color fillColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final minValue = points.reduce(math.min).toDouble();
    final maxValue = points.reduce(math.max).toDouble();
    final range = (maxValue - minValue) == 0 ? 1.0 : maxValue - minValue;
    const pad = 6.0;
    final usableHeight = size.height - pad * 2;

    Offset pointAt(int i) {
      final x = size.width * i / (points.length - 1);
      final y =
          pad + usableHeight - ((points[i] - minValue) / range) * usableHeight;
      return Offset(x, y);
    }

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      gridPaint,
    );

    final path = Path()..moveTo(pointAt(0).dx, pointAt(0).dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(pointAt(i).dx, pointAt(i).dy);
    }
    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(fillPath, Paint()..color = fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = lineColor,
    );
    canvas.drawCircle(
      pointAt(points.length - 1),
      3.5,
      Paint()..color = lineColor,
    );
  }

  @override
  bool shouldRepaint(_TrendPainter old) => old.points != points;
}
