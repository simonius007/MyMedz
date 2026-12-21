import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/haptics.dart';
import '../theme.dart';

/// Zustand eines Blister-Fachs.
enum CupState {
  /// Gewölbtes Näpfchen mit Tablette.
  open,

  /// Wie [open], mit rotem Fortschrittsring: jetzt einnehmen.
  due,

  /// Durchgedrückt: flache Folie mit aufgerissenem Loch.
  taken,

  /// Vergessen: Tablette noch drin, roter Rand.
  missed,

  /// Ausgelassen: Tablette blass.
  skipped,

  /// Kein Fach (z. B. Pillenbox-Slot ohne Einnahme).
  empty,
}

/// Ein Blister-Fach. Mit [onHold] kann man es gedrückt halten, bis sich der Ring
/// schließt und die Folie „reißt“ (dann wird [onHold] aufgerufen).
class BlisterCup extends StatefulWidget {
  const BlisterCup({
    super.key,
    required this.state,
    this.size = 64,
    this.pill,
    this.onTap,
    this.onHold,
    this.holdDuration = const Duration(milliseconds: 700),
  });

  final CupState state;
  final double size;

  /// Inhalt des Näpfchens (meist [PillIcon]).
  final Widget? pill;
  final VoidCallback? onTap;
  final VoidCallback? onHold;
  final Duration holdDuration;

  @override
  State<BlisterCup> createState() => _BlisterCupState();
}

class _BlisterCupState extends State<BlisterCup> with TickerProviderStateMixin {
  late final AnimationController _hold = AnimationController(vsync: this, duration: widget.holdDuration)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        _broke = true;
        Haptics.crack();
        _pop.forward(from: 0);
        widget.onHold?.call();
        _hold.value = 0;
      }
    });

  /// Kurzer „Plopp“ nach dem Durchdrücken (Fach federt nach).
  late final AnimationController _pop = AnimationController(vsync: this, duration: Haptics.finaleDuration);

  /// 0..1: wie stark das Fach gerade im Takt der zwei Finale-Ruckler einsackt.
  double _joltAt(double t) {
    final ms = t * Haptics.finaleDuration.inMilliseconds;
    for (final j in Haptics.finaleJolts) {
      if (ms >= j.start && ms <= j.end) {
        return j.strength * math.sin(math.pi * (ms - j.start) / (j.end - j.start));
      }
    }
    return 0;
  }

  /// Folie ist gerissen – Loslassen danach soll nicht mehr „zurückfedern“.
  bool _broke = false;

  bool get _canHold => widget.onHold != null && widget.state != CupState.taken && widget.state != CupState.empty;

  @override
  void dispose() {
    // Nur ein laufendes Drücken abbrechen – das Finale nach dem Reißen soll zu Ende rütteln.
    if (_hold.isAnimating && !_broke) Haptics.cancel();
    _hold.dispose();
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mc = context.mc;
    final s = widget.size;
    final ringW = (s * .05).clamp(2.0, 4.0);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              widget.onTap!();
            },
      onLongPressStart: _canHold
          ? (_) {
              _broke = false;
              Haptics.pressStart(widget.holdDuration);
              _hold.forward();
            }
          : null,
      onLongPressEnd: _canHold ? (_) => _letGo() : null,
      onLongPressCancel: _canHold ? _letGo : null,
      child: AnimatedBuilder(
        animation: Listenable.merge([_hold, _pop]),
        builder: (context, child) {
          final h = _hold.value;
          // Unter Druck zittert das Fach immer stärker; nach dem Reißen federt es kurz nach.
          final jitter = h * h * s * .035;
          final dx = math.sin(h * 95) * jitter;
          final dy = math.cos(h * 77) * jitter * .6;
          final jolt = _pop.isAnimating ? _joltAt(_pop.value) : 0.0;
          final popScale = 1 - .16 * jolt;
          final joltDx = math.sin(_pop.value * 140) * jolt * s * .05;
          final showRing = widget.state == CupState.due || h > 0;
          final ringValue = h > 0 ? h : .64;
          return SizedBox(
            width: s + ringW * 2 + 2,
            height: s + ringW * 2 + 2,
            child: CustomPaint(
              painter: showRing ? _RingPainter(ringValue, ringW, mc.acc, mc.ring) : null,
              child: Center(
                child: Transform.translate(
                  offset: Offset(dx + joltDx, dy + jolt * s * .03),
                  child: Transform.scale(scale: (1 - h * .08) * popScale, child: child),
                ),
              ),
            ),
          );
        },
        child: _cup(context, mc, s),
      ),
    );
  }

  void _letGo() {
    if (_broke) return;
    Haptics.cancel();
    if (_hold.value > .15) Haptics.release();
    _hold.reverse();
  }

  Widget _cup(BuildContext context, MedzColors mc, double s) {
    switch (widget.state) {
      case CupState.taken:
        return SizedBox(
          width: s,
          height: s,
          child: CustomPaint(
            painter: _TornPainter(mc),
            child: s >= 26
                ? Center(
                    child: Icon(Icons.check_rounded, size: s * .3, color: mc.check),
                  )
                : null,
          ),
        );
      case CupState.empty:
        return SizedBox(
          width: s,
          height: s,
          child: CustomPaint(painter: _DashedCirclePainter(mc.perf)),
        );
      default:
        final missed = widget.state == CupState.missed;
        return Container(
          width: s,
          height: s,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(center: const Alignment(-.32, -.44), radius: .9, colors: [mc.cupHi, mc.cupLo]),
            boxShadow: s >= 20 ? mc.cupShadow : null,
          ),
          foregroundDecoration: missed
              ? BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: mc.acc, width: s >= 30 ? 2 : 1.5),
                )
              : null,
          alignment: Alignment.center,
          child: Opacity(opacity: widget.state == CupState.skipped ? .3 : 1, child: widget.pill),
        );
    }
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v, this.w, this.color, this.track);
  final double v, w;
  final Color color, track;

  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & size).deflate(w / 2);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    canvas.drawArc(r, 0, math.pi * 2, false, p..color = track);
    canvas.drawArc(
      r,
      -math.pi / 2,
      math.pi * 2 * v,
      false,
      p
        ..color = color
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.v != v || old.color != color;
}

/// Durchgedrückte Folie: flach, fein geriffelt, mit gezacktem Loch.
class _TornPainter extends CustomPainter {
  _TornPainter(this.mc);
  final MedzColors mc;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final circle = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    canvas.save();
    canvas.clipPath(circle);
    canvas.drawPaint(Paint()..color = mc.flat);
    final stripe = Paint()
      ..color = mc.flat2
      ..strokeWidth = math.max(1, size.width / 40);
    for (var x = -size.width; x < size.width * 2; x += size.width / 14) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height * .18, size.height), stripe);
    }
    canvas.restore();
    // Gezacktes Loch
    final hole = Path();
    const n = 26;
    final rr = r * .91;
    for (var i = 0; i < n; i++) {
      final a = i / n * math.pi * 2;
      final k = i.isOdd ? .98 : .70 + ((i * 37) % 11) / 60;
      final p = c + Offset(math.cos(a), math.sin(a)) * rr * k;
      i == 0 ? hole.moveTo(p.dx, p.dy) : hole.lineTo(p.dx, p.dy);
    }
    hole.close();
    canvas.drawPath(
      hole,
      Paint()
        ..shader = RadialGradient(colors: [mc.holeA, mc.holeB]).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawPath(
      circle,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.black.withValues(alpha: .05),
    );
  }

  @override
  bool shouldRepaint(covariant _TornPainter old) => old.mc != mc;
}

class _DashedCirclePainter extends CustomPainter {
  _DashedCirclePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & size).deflate(1);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = color;
    const n = 18;
    for (var i = 0; i < n; i++) {
      canvas.drawArc(r, i / n * math.pi * 2, math.pi / n, false, p);
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCirclePainter old) => old.color != color;
}

/// Alufolie: gebürsteter Verlauf mit leichtem Schatten (hell) bzw. Kontur (dunkel).
class FoilPanel extends StatelessWidget {
  const FoilPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.margin = EdgeInsets.zero,
    this.radius = 24,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final mc = context.mc;
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: const Alignment(-1, -1),
          end: const Alignment(1, 1),
          colors: mc.foil,
          stops: const [0, .45, .7, 1],
        ),
        boxShadow: mc.foilShadow,
      ),
      child: child,
    );
  }
}

/// Raster aus Fächern mit gestrichelter Perforation dazwischen.
class BlisterGrid extends StatelessWidget {
  const BlisterGrid({super.key, required this.children, this.columns = 3});
  final List<Widget> children;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final perf = context.mc.perf;
    final rows = (children.length / columns).ceil();
    return Column(
      children: [
        for (var r = 0; r < rows; r++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = 0; c < columns; c++)
                  Expanded(
                    child: CustomPaint(
                      painter: _PerfPainter(perf, right: c < columns - 1, bottom: r < rows - 1),
                      child: r * columns + c < children.length ? children[r * columns + c] : const SizedBox(),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Zeichnet gestrichelte Perforationslinien rechts und/oder unten bzw. oben/links.
class PerfLines extends StatelessWidget {
  const PerfLines({
    super.key,
    required this.child,
    this.right = false,
    this.bottom = false,
    this.left = false,
    this.top = false,
  });
  final Widget child;
  final bool right, bottom, left, top;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _PerfPainter(context.mc.perf, right: right, bottom: bottom, left: left, top: top),
    child: child,
  );
}

class _PerfPainter extends CustomPainter {
  _PerfPainter(this.color, {this.right = false, this.bottom = false, this.left = false, this.top = false});
  final Color color;
  final bool right, bottom, left, top;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    void dashed(Offset a, Offset b) {
      final len = (b - a).distance;
      final dir = (b - a) / len;
      for (double d = 0; d < len; d += 7) {
        canvas.drawLine(a + dir * d, a + dir * math.min(d + 3.5, len), p);
      }
    }

    if (right) dashed(Offset(size.width - .75, 0), Offset(size.width - .75, size.height));
    if (left) dashed(const Offset(.75, 0), Offset(.75, size.height));
    if (bottom) dashed(Offset(0, size.height - .75), Offset(size.width, size.height - .75));
    if (top) dashed(const Offset(0, .75), Offset(size.width, .75));
  }

  @override
  bool shouldRepaint(covariant _PerfPainter old) => old.color != color;
}

/// Kleiner roter Punkt: „hier ist etwas zu tun“.
class ActionDot extends StatelessWidget {
  const ActionDot({super.key, this.size = 8});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: context.mc.acc, shape: BoxShape.circle),
  );
}
