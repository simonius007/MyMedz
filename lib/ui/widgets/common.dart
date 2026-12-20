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
  const SectionTitle(this.text, {super.key, this.trailing, this.padding = const EdgeInsets.fromLTRB(22, 24, 22, 10)});
  final String text;
  final Widget? trailing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Row(
      children: [
        Expanded(child: Text(text.toUpperCase(), style: printLabel(context))),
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
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-.32, -.44),
                colors: [context.mc.cupHi, context.mc.cupLo],
              ),
              boxShadow: context.mc.cupShadow,
            ),
            child: Icon(icon, size: 38, color: cs.onSurface),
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

/// Fläche im Stil „Apotheke“: Karte mit feiner Kontur, ohne Schatten.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.radius = 22,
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

/// Markenzeichen: Alufolie mit vier Näpfchen, eines davon in Signalrot.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 48});
  final double size;

  @override
  Widget build(BuildContext context) {
    final mc = context.mc;
    final light = MedzColors.light;
    Widget cell(int i) => Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: i == 2 ? light.acc : (i == 1 ? light.holeA : null),
        gradient: i == 0 || i == 3
            ? RadialGradient(center: const Alignment(-.3, -.4), colors: [light.cupHi, light.cupLo])
            : null,
        boxShadow: i == 1
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .14),
                  blurRadius: size * .06,
                  offset: Offset(0, size * .03),
                ),
              ],
      ),
    );
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * .16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .26),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: light.foil),
        border: Theme.of(context).brightness == Brightness.dark ? Border.all(color: mc.line) : null,
      ),
      child: GridView.count(
        crossAxisCount: 2,
        mainAxisSpacing: size * .09,
        crossAxisSpacing: size * .09,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [for (var i = 0; i < 4; i++) cell(i)],
      ),
    );
  }
}

/// Wortmarke „mymedz.“: „my“ gedämpft, „medz“ kräftig, roter Punkt.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 22, this.color});
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final style = displayFont(TextStyle(fontSize: size, letterSpacing: -size * .04, height: 1));
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text.rich(
          TextSpan(
            style: style.copyWith(color: color ?? cs.onSurface),
            children: [
              TextSpan(
                text: 'my',
                style: TextStyle(fontWeight: FontWeight.w600, color: context.mc.muted),
              ),
              const TextSpan(text: 'medz'),
            ],
          ),
        ),
        Container(
          width: size * .28,
          height: size * .28,
          margin: EdgeInsets.only(left: size * .06, bottom: size * .08),
          decoration: BoxDecoration(color: context.mc.acc, shape: BoxShape.circle),
        ),
      ],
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
          style: danger ? FilledButton.styleFrom(backgroundColor: c.mc.acc, foregroundColor: c.mc.onAcc) : null,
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
