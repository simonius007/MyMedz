import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../theme.dart';

/// Gezeichnete Pille / Darreichungsform mit Glanz und Schatten.
class PillIcon extends StatelessWidget {
  const PillIcon({super.key, required this.color, required this.form, this.size = 40, this.shine = 0.0});
  final Color color;
  final MedForm form;
  final double size;

  /// Verschiebung des Glanzlichts (-1..1), für 3D-Rotation.
  final double shine;

  @override
  Widget build(BuildContext context) {
    switch (form) {
      case MedForm.injection:
      case MedForm.inhaler:
      case MedForm.cream:
      case MedForm.patch:
      case MedForm.other:
        final icon = switch (form) {
          MedForm.injection => Icons.vaccines_rounded,
          MedForm.inhaler => Icons.air_rounded,
          MedForm.cream => Icons.sanitizer_rounded,
          MedForm.patch => Icons.healing_rounded,
          _ => Icons.medication_rounded,
        };
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: Alignment(-0.4 + shine * 0.5, -0.5),
              colors: [color.lighten(.12), color, color.darken(.12)],
            ),
            boxShadow: [
              BoxShadow(color: color.withValues(alpha: .35), blurRadius: size * .25, offset: Offset(0, size * .08)),
            ],
          ),
          child: Icon(icon, color: color.onColor, size: size * .55),
        );
      default:
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(painter: _PillPainter(color, form, shine)),
        );
    }
  }
}

class _PillPainter extends CustomPainter {
  _PillPainter(this.color, this.form, this.shine);
  final Color color;
  final MedForm form;
  final double shine;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final shadow = Paint()
      ..color = color.withValues(alpha: .35)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .06);

    switch (form) {
      case MedForm.capsule:
        canvas.save();
        canvas.translate(s / 2, s / 2);
        canvas.rotate(-math.pi / 4);
        final w = s * .9, h = s * .38;
        final rect = Rect.fromCenter(center: Offset.zero, width: w, height: h);
        final rr = RRect.fromRectAndRadius(rect, Radius.circular(h / 2));
        canvas.drawRRect(rr.shift(Offset(0, s * .05)), shadow);
        canvas.save();
        canvas.clipRect(Rect.fromLTRB(-w / 2, -h / 2, 0, h / 2));
        canvas.drawRRect(rr, Paint()..shader = _grad(rect, color));
        canvas.restore();
        canvas.save();
        canvas.clipRect(Rect.fromLTRB(0, -h / 2, w / 2, h / 2));
        canvas.drawRRect(rr, Paint()..shader = _grad(rect, const Color(0xFFF4F3F8)));
        canvas.restore();
        canvas.drawLine(
          Offset(0, -h / 2),
          Offset(0, h / 2),
          Paint()
            ..color = Colors.black.withValues(alpha: .12)
            ..strokeWidth = s * .02,
        );
        _gloss(canvas, Rect.fromLTWH(-w / 2 + h * .3 + shine * w * .2, -h / 2 + h * .14, w * .55, h * .22));
        canvas.restore();
      case MedForm.oval:
        final rect = Rect.fromCenter(center: Offset(s / 2, s / 2), width: s * .9, height: s * .6);
        canvas.drawOval(rect.shift(Offset(0, s * .05)), shadow);
        canvas.drawOval(rect, Paint()..shader = _grad(rect, color));
        _gloss(canvas, Rect.fromLTWH(rect.left + s * .15 + shine * s * .15, rect.top + s * .08, s * .45, s * .14));
      case MedForm.drops:
      case MedForm.liquid:
        final path = Path()
          ..moveTo(s / 2, s * .06)
          ..cubicTo(s * .2, s * .42, s * .14, s * .62, s * .14, s * .66)
          ..arcToPoint(Offset(s * .86, s * .66), radius: Radius.circular(s * .36), clockwise: false)
          ..cubicTo(s * .86, s * .62, s * .8, s * .42, s / 2, s * .06)
          ..close();
        canvas.drawPath(path.shift(Offset(0, s * .04)), shadow);
        canvas.drawPath(path, Paint()..shader = _grad(path.getBounds(), color));
        _gloss(canvas, Rect.fromLTWH(s * .3 + shine * s * .1, s * .5, s * .14, s * .2));
      default: // Tablette (rund, mit Bruchkerbe)
        final rect = Rect.fromCircle(center: Offset(s / 2, s / 2), radius: s * .42);
        canvas.drawOval(rect.shift(Offset(0, s * .05)), shadow);
        canvas.drawOval(rect, Paint()..shader = _grad(rect, color));
        canvas.drawOval(
          rect.deflate(s * .05),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * .02
            ..color = Colors.white.withValues(alpha: .25),
        );
        canvas.drawLine(
          Offset(s * .5, s * .2),
          Offset(s * .5, s * .8),
          Paint()
            ..color = Colors.black.withValues(alpha: .13)
            ..strokeWidth = s * .03
            ..strokeCap = StrokeCap.round,
        );
        _gloss(canvas, Rect.fromLTWH(s * .22 + shine * s * .15, s * .18, s * .32, s * .14));
    }
  }

  Shader _grad(Rect r, Color c) => LinearGradient(
    begin: Alignment(-0.6 + shine * .6, -1),
    end: const Alignment(0.6, 1),
    colors: [c.lighten(.14), c, c.darken(.16)],
    stops: const [0, .5, 1],
  ).createShader(r);

  void _gloss(Canvas canvas, Rect r) {
    canvas.drawOval(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: .7), Colors.white.withValues(alpha: 0)],
        ).createShader(r),
    );
  }

  @override
  bool shouldRepaint(covariant _PillPainter old) => old.color != color || old.form != form || old.shine != shine;
}

/// Pille, die sich langsam in 3D dreht und schwebt (für Vorschau/Details).
class Pill3D extends StatefulWidget {
  const Pill3D({super.key, required this.color, required this.form, this.size = 120});
  final Color color;
  final MedForm form;
  final double size;

  @override
  State<Pill3D> createState() => _Pill3DState();
}

class _Pill3DState extends State<Pill3D> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
  double _drag = 0;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragUpdate: (d) => setState(() => _drag += d.delta.dx / 60),
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value * 2 * math.pi;
          final angle = math.sin(t) * 0.7 + _drag;
          final bob = math.sin(t * 2) * widget.size * 0.04;
          return SizedBox(
            width: widget.size * 1.3,
            height: widget.size * 1.35,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  bottom: 0,
                  child: Container(
                    width: widget.size * (0.7 - bob / widget.size),
                    height: widget.size * 0.1,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(100),
                      gradient: RadialGradient(
                        colors: [widget.color.withValues(alpha: .35), widget.color.withValues(alpha: 0)],
                      ),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: Offset(0, bob - widget.size * .08),
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0015)
                      ..rotateY(angle)
                      ..rotateX(math.cos(t) * 0.25),
                    child: PillIcon(color: widget.color, form: widget.form, size: widget.size, shine: math.sin(angle)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
