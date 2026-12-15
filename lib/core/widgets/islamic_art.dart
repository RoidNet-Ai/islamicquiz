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

/// The home/paywall header. Title and subtitle sit on a solid deep
/// emerald panel with nothing drawn behind the words; the mosque
/// silhouette lives only in its own strip along the bottom edge, so
/// no crescent or minaret can ever sit behind text (owner report
/// 2026-12-15: text over the mosque image was unreadable).
class MosqueArchHeader extends StatelessWidget {
  const MosqueArchHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.height = 176,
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Container(
                  // Solid panel: the words never compete with art.
                  color: deepEmerald,
                  padding: const EdgeInsets.fromLTRB(22, 16, 22, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: SizedBox(
                            width: 262,
                            child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              title,
                              maxLines: 2,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                height: 1.25,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (subtitle != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                subtitle!,
                                maxLines: 2,
                                style: const TextStyle(
                                  color: Color(0xFFF3E9CF),
                                  fontSize: 17,
                                  height: 1.45,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Crescent medallion beside the words, never behind.
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: gold, width: 2),
                          color: emerald,
                        ),
                        child: const Icon(
                          Icons.nightlight_round,
                          color: gold,
                          size: 30,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Silhouette strip: art only, no text over it.
              SizedBox(
                height: 46,
                child: CustomPaint(
                  painter: _SilhouettePainter(),
                  size: Size.infinite,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mosque silhouette for the header's bottom strip only.
class _SilhouettePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = deepEmerald);
    final ink = Paint()..color = const Color(0xFF04281E);
    final base = size.height;
    final cx = size.width / 2;
    final dome = Path()
      ..moveTo(cx - 64, base)
      ..lineTo(cx - 64, base - 16)
      ..quadraticBezierTo(cx - 64, base - 40, cx, base - 44)
      ..quadraticBezierTo(cx + 64, base - 40, cx + 64, base - 16)
      ..lineTo(cx + 64, base)
      ..close();
    canvas.drawPath(dome, ink);
    canvas.drawCircle(Offset(cx, base - 47), 3.5, Paint()..color = gold);
    for (final side in [-1, 1]) {
      final mx = cx + side * 104;
      canvas.drawRect(Rect.fromLTWH(mx - 8, base - 38, 16, 38), ink);
      final cap = Path()
        ..moveTo(mx - 13, base - 38)
        ..quadraticBezierTo(mx, base - 56, mx + 13, base - 38)
        ..close();
      canvas.drawPath(cap, ink);
      canvas.drawRect(Rect.fromLTWH(mx - 34, base - 14, 68, 14), ink);
    }
    final window = Paint()..color = gold.withValues(alpha: 0.9);
    for (final dx in [-36.0, 0.0, 36.0]) {
      final w = Path()
        ..moveTo(cx + dx - 6, base)
        ..lineTo(cx + dx - 6, base - 10)
        ..quadraticBezierTo(cx + dx, base - 20, cx + dx + 6, base - 10)
        ..lineTo(cx + dx + 6, base)
        ..close();
      canvas.drawPath(w, window);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, base - 3, size.width, 3),
      Paint()..color = gold,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Slim bottom navigation bar (~60dp plus the device safe area).
/// The banner, when one is shown, sits fully above this bar; the bar
/// itself is never a large reserved block (owner rule 2026-12-15).
class SlimBottomBar extends StatelessWidget {
  const SlimBottomBar({
    super.key,
    required this.labels,
    required this.selected,
    required this.onTap,
  });

  /// Four labels: home, categories, daily, settings.
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onTap;

  static const _icons = [
    Icons.home_rounded,
    Icons.grid_view_rounded,
    Icons.today_rounded,
    Icons.settings_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      height: 60 + bottom,
      padding: EdgeInsets.only(bottom: bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE3D9BE), width: 1)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: InkWell(
                key: Key('bottom_tab_$i'),
                onTap: () => onTap(i),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: i == selected
                            ? gold.withValues(alpha: 0.35)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Icon(
                        _icons[i],
                        size: 23,
                        color: i == selected
                            ? emerald
                            : const Color(0xFF6B7268),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.1,
                        fontWeight: i == selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: i == selected
                            ? emerald
                            : const Color(0xFF6B7268),
                      ),
                    ),
                  ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class CategoryMedallion extends StatelessWidget {
  const CategoryMedallion({super.key, required this.cat, this.size = 56});

  final String cat;
  final double size;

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
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: emerald,
      shape: BoxShape.circle,
      border: Border.all(color: gold, width: 2),
    ),
    child: Icon(_icons[cat] ?? Icons.quiz_outlined, color: gold, size: size * 0.5),
  );
}
