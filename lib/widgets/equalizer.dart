import 'dart:math';
import 'package:flutter/material.dart';
import '../theme.dart';

/// Müzikle birlikte hareket eden animasyonlu ekolayzer (derste işlenmeyen özel bileşen).
class Equalizer extends StatefulWidget {
  final bool playing;
  final double height;
  final int bars;
  const Equalizer({super.key, required this.playing, this.height = 120, this.bars = 22});
  @override
  State<Equalizer> createState() => _EqualizerState();
}

class _EqualizerState extends State<Equalizer> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(
          size: Size.infinite,
          painter: _EqPainter(_c.value, widget.playing, widget.bars),
        ),
      ),
    );
  }
}

class _EqPainter extends CustomPainter {
  final double t;
  final bool playing;
  final int bars;
  _EqPainter(this.t, this.playing, this.bars);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width / (bars * 1.6);
    for (var i = 0; i < bars; i++) {
      final phase = i * 0.55;
      final v = playing
          ? 0.25 + 0.75 * ((sin(2 * pi * t * (1 + (i % 3)) + phase) + 1) / 2)
          : 0.12;
      final h = size.height * v;
      final x = i * w * 1.6 + w * 0.3;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, size.height - h, w, h),
        Radius.circular(w / 2),
      );
      final paint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [kPrimary, kAccent],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(_EqPainter old) => old.t != t || old.playing != playing;
}
