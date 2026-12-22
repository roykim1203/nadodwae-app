// 점선 테두리 상자 — Flutter에는 점선 테두리가 없어서 직접 그린다 (새 패키지 없이).
import 'package:flutter/material.dart';

class DashedBox extends StatelessWidget {
  const DashedBox({
    super.key,
    required this.color,
    required this.background,
    required this.child,
  });

  final Color color; // 점선 색
  final Color background;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedPainter(color, background),
      child: Material(
        type: MaterialType.transparency, // 안쪽 체크박스의 누른 자국이 배경에 가리지 않게
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    );
  }
}

class _DashedPainter extends CustomPainter {
  const _DashedPainter(this.color, this.background);

  final Color color;
  final Color background;

  static const _width = 1.5, _dash = 5.0, _gap = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(_width / 2),
      const Radius.circular(16),
    );
    canvas.drawRRect(box, Paint()..color = background);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _width;
    // 테두리를 따라가며 5만큼 긋고 4만큼 쉰다
    for (final edge in (Path()..addRRect(box)).computeMetrics()) {
      for (var at = 0.0; at < edge.length; at += _dash + _gap) {
        canvas.drawPath(edge.extractPath(at, at + _dash), line);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPainter old) =>
      old.color != color || old.background != background;
}
