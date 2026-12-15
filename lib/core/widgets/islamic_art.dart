import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Programmatic Islamic art for the app identity (owner design rule
/// 2026-12-15: simple UX must not mean plain design). Geometric
/// eight-point-star lattice, arches, a mosque silhouette and a
/// crescent, drawn in code so the app owns the assets outright.
/// No depiction of prophets or companions, and no Quranic text used
/// as decoration. Decoration never sits under ads or buttons, and
/// text always keeps its contrast on a solid surface.
const emerald = Color(0xFF084638);
const deepEmerald = Color(0xFF06382C);
const gold = Color(0xFFE6C57F);
const paper = Color(0xFFFAF7EE);

/// Faint eight-point-star lattice behind a page. [child] renders on
/// top; the pattern stays at low opacity so text contrast is kept.
class PatternBackground extends StatelessWidget {
  const PatternBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: CustomPaint(painter: _StarLatticePainter()),
      ),
      child,
    ],
  );
}

class _StarLatticePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = emerald.withValues(alpha: 0.055)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    const step = 56.0;
    for (var x = step / 2; x < size.width + step; x += step) {
      for (var y = step / 2; y < size.height + step; y += step) {
        _star(canvas, Offset(x, y), 17, paint);
      }
    }
  }

  void _star(Canvas canvas, Offset c, double r, Paint paint) {
    // Two squares, one rotated 45 degrees: the classic khatam star.
    for (final turn in [0.0, math.pi / 4]) {
      final path = Path();
      for (var i = 0; i < 4; i++) {
        final a = turn + i * math.pi / 2 + math.pi / 4;
        final p = c + Offset(math.cos(a) * r, math.sin(a) * r);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      path.close();
      canvas.drawPath(path, paint);
    }
    canvas.drawCircle(c, 2.2, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The home/paywall header: deep emerald arch panel with a gold
/// crescent, stars and a mosque silhouette along the bottom edge.
/// [title] and [subtitle] sit on the solid panel, never on the art.
class MosqueArchHeader extends StatelessWidget {
  const MosqueArchHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.height = 158,
  });

  final String title;
  final String? subtitle;
  final double height;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - t)),
          child: child,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: Stack(
            children: [
              const Positioned.fill(
                child: CustomPaint(painter: _MosquePainter()),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 56),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          color: Color(0xFFF3E9CF),
                          fontSize: 16,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MosquePainter extends CustomPainter {
  const _MosquePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0B5A45), deepEmerald],
        ).createShader(rect),
    );
    // Star lattice, slightly stronger than the page background.
    final lattice = Paint()
      ..color = gold.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    const step = 48.0;
    for (var x = step / 2; x < size.width + step; x += step) {
      for (var y = step / 2; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 11, lattice);
        canvas.drawCircle(Offset(x, y), 2, lattice);
      }
    }
    // Crescent, top corner (direction-agnostic: drawn top-right in
    // canvas space; the header text keeps the opposite side clear
    // through its padding in both directions).
    final crescent = Path()
      ..addOval(
        Rect.fromCircle(center: Offset(size.width - 52, 44), radius: 24),
      );
    final bite = Path()
      ..addOval(
        Rect.fromCircle(center: Offset(size.width - 42, 38), radius: 20),
      );
    canvas.drawPath(
      Path.combine(PathOperation.difference, crescent, bite),
      Paint()..color = gold,
    );
    _sparkle(canvas, Offset(size.width - 96, 30), 6);
    _sparkle(canvas, Offset(size.width - 30, 86), 4.5);

    // Mosque silhouette: dome, two minarets, arched windows.
    final ink = Paint()..color = const Color(0xFF04281E);
    final base = size.height;
    final cx = size.width / 2;
    final dome = Path()
      ..moveTo(cx - 74, base)
      ..lineTo(cx - 74, base - 34)
      ..quadraticBezierTo(cx - 74, base - 78, cx, base - 92)
      ..quadraticBezierTo(cx + 74, base - 78, cx + 74, base - 34)
      ..lineTo(cx + 74, base)
      ..close();
    canvas.drawPath(dome, ink);
    canvas.drawRect(Rect.fromLTWH(cx - 2, base - 116, 4, 26), ink);
    canvas.drawCircle(Offset(cx, base - 120), 5, Paint()..color = gold);
    for (final side in [-1, 1]) {
      final mx = cx + side * 118;
      canvas.drawRect(Rect.fromLTWH(mx - 9, base - 96, 18, 96), ink);
      final cap = Path()
        ..moveTo(mx - 15, base - 96)
        ..quadraticBezierTo(mx, base - 138, mx + 15, base - 96)
        ..close();
      canvas.drawPath(cap, ink);
      canvas.drawCircle(Offset(mx, base - 140), 4, Paint()..color = gold);
      canvas.drawRect(
        Rect.fromLTWH(mx - 30, base - 30, 60, 30),
        ink,
      );
    }
    // Lit arched windows.
    final window = Paint()..color = gold.withValues(alpha: 0.9);
    for (final dx in [-42.0, 0.0, 42.0]) {
      final w = Path()
        ..moveTo(cx + dx - 7, base)
        ..lineTo(cx + dx - 7, base - 20)
        ..quadraticBezierTo(cx + dx, base - 34, cx + dx + 7, base - 20)
        ..lineTo(cx + dx + 7, base)
        ..close();
      canvas.drawPath(w, window);
    }
    // Gold baseline.
    canvas.drawRect(
      Rect.fromLTWH(0, base - 3, size.width, 3),
      Paint()..color = gold,
    );
  }

  void _sparkle(Canvas canvas, Offset c, double r) {
    final p = Paint()..color = gold.withValues(alpha: 0.9);
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Category identity: an icon in a gold-ringed emerald medallion.
class CategoryMedallion extends StatelessWidget {
  const CategoryMedallion({super.key, required this.cat});

  final String cat;

  static const _icons = {
    'anbiya': Icons.auto_stories_outlined,
    'quran': Icons.menu_book_outlined,
    'sira': Icons.route_outlined,
    'fiqh': Icons.balance_outlined,
    'aqida': Icons.favorite_outline,
    'akhlaq': Icons.handshake_outlined,
  };

  @override
  Widget build(BuildContext context) => Container(
    width: 52,
    height: 52,
    decoration: BoxDecoration(
      color: emerald,
      shape: BoxShape.circle,
      border: Border.all(color: gold, width: 2),
    ),
    child: Icon(_icons[cat] ?? Icons.quiz_outlined, color: gold, size: 26),
  );
}
