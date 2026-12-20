import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

/// Karte, die beim Drücken leicht einfedert.
class Bouncy extends StatefulWidget {
  const Bouncy({super.key, required this.child, this.onTap, this.onLongPress});
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  State<Bouncy> createState() => _BouncyState();
}

class _BouncyState extends State<Bouncy> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              widget.onTap!();
            },
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Animierter Fortschrittsring mit Farbverlauf.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    this.size = 120,
    this.stroke = 12,
    this.colors,
    this.track,
    this.child,
  });
  final double value;
  final double size;
  final double stroke;
  final List<Color>? colors;
  final Color? track;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 1)),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(v, stroke, colors ?? [cs.primary, cs.primary], track ?? context.mc.surface2),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v, this.stroke, this.colors, this.track);
  final double v;
  final double stroke;
  final List<Color> colors;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    canvas.drawArc(
      r,
      0,
      2 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    if (v <= 0) return;
    canvas.drawArc(
      r,
      -math.pi / 2,
      2 * math.pi * v,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke
        ..shader = SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: 3 * math.pi / 2,
          colors: colors,
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.v != v || old.colors != colors;
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing, this.padding = const EdgeInsets.fromLTRB(20, 24, 20, 10)});
  final String text;
  final Widget? trailing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: displayFont(Theme.of(context).textTheme.titleMedium)
                .copyWith(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.text, this.action});
  final IconData icon;
  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(color: cs.primaryContainer, shape: BoxShape.circle),
            child: Icon(icon, size: 40, color: cs.onPrimaryContainer),
          ),
          const SizedBox(height: 16),
          Text(title, style: t.titleLarge, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(
            text,
            style: t.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}

/// Kleines farbiges Etikett.
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, required this.color, this.icon});
  final String text;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? color.lighten(.16) : color.darken(.12);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: dark ? .22 : .14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 13, color: fg), const SizedBox(width: 4)],
          Text(
            text,
            style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Fläche im Stil „Lagune“: weiße Karte mit weichem Schatten (hell) bzw. Kontur (dunkel).
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.radius = 28,
    this.color,
    this.border,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double radius;
  final Color? color;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    final mc = context.mc;
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? mc.surface,
        borderRadius: BorderRadius.circular(radius),
        border: border ?? Border.all(color: mc.cardBorder),
        boxShadow: mc.cardShadow,
      ),
      child: child,
    );
  }
}

/// Erweiterter FAB mit mittig liegendem, weichem Schatten.
class MedzFab extends StatelessWidget {
  const MedzFab({
    super.key,
    required this.heroTag,
    required this.label,
    required this.onPressed,
    this.icon = Icons.add_rounded,
  });
  final Object heroTag;
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), boxShadow: context.mc.fabShadow),
    child: FloatingActionButton.extended(heroTag: heroTag, onPressed: onPressed, icon: Icon(icon), label: Text(label)),
  );
}

/// Markenzeichen: geteilte Kapsel (Apricot / Weiß), schräg.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 48, this.left, this.right});
  final double size;
  final Color? left;
  final Color? right;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _CapsulePainter(left ?? apricot, right ?? Colors.white)),
  );
}

class _CapsulePainter extends CustomPainter {
  _CapsulePainter(this.left, this.right);
  final Color left;
  final Color right;

  @override
  void paint(Canvas canvas, Size size) {
    // Geometrie wie im Launcher-Icon (Viewport 108, Kapsel 64 × 36, Lücke 6).
    final k = size.width / 72;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-math.pi / 4);
    canvas.scale(k);
    final l = Path()
      ..moveTo(-3, -18)
      ..lineTo(-14, -18)
      ..arcToPoint(const Offset(-14, 18), radius: const Radius.circular(18), clockwise: false)
      ..lineTo(-3, 18)
      ..close();
    final r = Path()
      ..moveTo(3, -18)
      ..lineTo(14, -18)
      ..arcToPoint(const Offset(14, 18), radius: const Radius.circular(18))
      ..lineTo(3, 18)
      ..close();
    canvas.drawPath(l, Paint()..color = left);
    canvas.drawPath(r, Paint()..color = right);
  }

  @override
  bool shouldRepaint(covariant _CapsulePainter old) => old.left != left || old.right != right;
}

/// Wortmarke „mymedz“: „my“ in Textfarbe, „medz“ in Akzentfarbe.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 22, this.color, this.accent});
  final double size;
  final Color? color;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final style = displayFont(
      TextStyle(fontSize: size, fontWeight: FontWeight.w800, letterSpacing: -size * .035, height: 1),
    );
    return Text.rich(
      TextSpan(
        style: style.copyWith(color: color ?? cs.onSurface),
        children: [
          const TextSpan(text: 'my'),
          TextSpan(
            text: 'medz',
            style: TextStyle(color: accent ?? cs.primary),
          ),
        ],
      ),
    );
  }
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String text,
  String ok = 'OK',
  bool danger = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(text),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Abbrechen')),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: c.mc.bad, foregroundColor: c.mc.onStatus) : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(ok),
        ),
      ],
    ),
  );
  return r ?? false;
}

void toast(BuildContext context, String text, {IconData icon = Icons.check_circle_rounded}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.onInverseSurface),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );
}
