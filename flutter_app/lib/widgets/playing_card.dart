import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/card_model.dart';
import '../theme/app_theme.dart';

/// Suit color & icon metadata tailored for Moroccan Carta readability.
class SuitVisual {
  final Color color;
  final Color lightBg;
  final IconData icon;
  final String label;

  const SuitVisual({
    required this.color,
    required this.lightBg,
    required this.icon,
    required this.label,
  });

  static SuitVisual of(String suit) {
    switch (suit) {
      case 'oros':
        return const SuitVisual(
          color: Color(0xFFD9820B),
          lightBg: Color(0xFFFFF3D1),
          icon: Icons.wb_sunny_rounded,
          label: 'ذهب',
        );
      case 'copas':
        return const SuitVisual(
          color: Color(0xFFD92B44),
          lightBg: Color(0xFFFFE5E9),
          icon: Icons.local_bar_rounded,
          label: 'كؤوس',
        );
      case 'espadas':
        return const SuitVisual(
          color: Color(0xFF1A5FD8),
          lightBg: Color(0xFFE4EEFF),
          icon: Icons.bolt_rounded,
          label: 'سيوف',
        );
      case 'bastos':
      default:
        return const SuitVisual(
          color: Color(0xFF138A50),
          lightBg: Color(0xFFE1F7EC),
          icon: Icons.park_rounded,
          label: 'عصي',
        );
    }
  }
}

/// Tactile 3D Moroccan playing card with custom geometric zellige card back,
/// bold high-contrast rank/suit corner indicator, 3D paper thickness lip,
/// and smooth lift/selection feedback.
class PlayingCardWidget extends StatelessWidget {
  final RondaCard? card;
  final bool faceDown;
  final double width;
  final double height;
  final bool isHighlighted;
  final bool isSelected;
  final bool isPlayable;
  final bool showRankBadge;
  final String? actionTag;
  final Color? actionTagColor;
  final VoidCallback? onTap;

  const PlayingCardWidget({
    super.key,
    this.card,
    this.faceDown = false,
    this.width = 74,
    this.height = 114,
    this.isHighlighted = false,
    this.isSelected = false,
    this.isPlayable = false,
    this.showRankBadge = true,
    this.actionTag,
    this.actionTagColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = width * 0.14;
    final lifted = isSelected || isHighlighted;
    final liftY = isSelected ? -14.0 : (isHighlighted ? -7.0 : 0.0);
    final paperLip = width >= 46 ? 3.0 : 1.5;

    final borderColor = isSelected
        ? AppColors.goldBright
        : isHighlighted
            ? const Color(0xFFFFE17D)
            : faceDown
                ? const Color(0xFFFFF8E8)
                : const Color(0xFFEADBC0);

    final cardVisual = AnimatedContainer(
      duration: const Duration(milliseconds: 210),
      curve: Curves.easeOutBack,
      width: width,
      height: height + paperLip,
      transform: Matrix4.translationValues(0, liftY, 0),
      decoration: BoxDecoration(
        color: faceDown ? const Color(0xFFBAC8DF) : const Color(0xFFD8CBB2),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          if (lifted)
            BoxShadow(
              color: AppColors.goldBright.withValues(alpha: isSelected ? 0.65 : 0.45),
              blurRadius: isSelected ? 20 : 14,
              spreadRadius: isSelected ? 1.5 : 0.5,
            ),
          BoxShadow(
            color: const Color(0xFF0A2A1E).withValues(alpha: lifted ? 0.36 : 0.28),
            blurRadius: lifted ? 16 : 8,
            offset: Offset(0, lifted ? 10 : 4),
          ),
        ],
      ),
      padding: EdgeInsets.only(bottom: paperLip),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: faceDown ? const Color(0xFFFFFCF4) : const Color(0xFFFFFDF8),
          borderRadius: BorderRadius.circular(radius - 0.5),
          border: Border.all(
            color: borderColor,
            width: lifted ? 2.6 : (width >= 46 ? 1.6 : 1.0),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(math.max(2, radius - 2)),
          child: faceDown || card == null
              ? CustomPaint(
                  size: Size(width, height),
                  painter: MoroccanCardBackPainter(compact: width < 42),
                )
              : _CardFaceContent(
                  card: card!,
                  width: width,
                  showRankBadge: showRankBadge && width >= 46,
                  actionTag: actionTag,
                  actionTagColor: actionTagColor,
                ),
        ),
      ),
    );

    if (!isPlayable || onTap == null) return cardVisual;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: cardVisual,
      ),
    );
  }
}

class _CardFaceContent extends StatelessWidget {
  final RondaCard card;
  final double width;
  final bool showRankBadge;
  final String? actionTag;
  final Color? actionTagColor;

  const _CardFaceContent({
    required this.card,
    required this.width,
    required this.showRankBadge,
    this.actionTag,
    this.actionTagColor,
  });

  @override
  Widget build(BuildContext context) {
    final visual = SuitVisual.of(card.suit);
    final badgeFontSize = (width * 0.175).clamp(9.5, 13.5);
    final badgeIconSize = (width * 0.145).clamp(8.5, 12.0);

    return Stack(
      fit: StackFit.expand,
      children: [
        // Warm sunlit ivory paper backing
        const ColoredBox(color: Color(0xFFFFFDF7)),

        // Authentic Moroccan/Spanish Carta face artwork
        Padding(
          padding: EdgeInsets.all(width * 0.03),
          child: Image.asset(
            card.assetPath,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
          ),
        ),

        // Subtle warm brass hairline inner frame
        IgnorePointer(
          child: Container(
            margin: EdgeInsets.all(width * 0.03),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(width * 0.08),
              border: Border.all(
                color: visual.color.withValues(alpha: 0.25),
                width: 1,
              ),
            ),
          ),
        ),

        // Crisp high-contrast rank + suit pill badge (Physical top-left)
        if (showRankBadge)
          Positioned(
            top: 3,
            left: 3,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 2),
                decoration: BoxDecoration(
                  color: visual.color,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: Colors.white, width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 3,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${card.rank}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: badgeFontSize,
                        fontWeight: FontWeight.w900,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(width: 2.5),
                    CustomPaint(
                      size: Size.square(badgeIconSize),
                      painter: _MoroccanSuitPipPainter(suit: card.suit),
                    ),
                  ],
                ),
              ),
            ),
          ),

        // Optional tactical action micro-pill at bottom (Darb / Missa / Capture)
        if (actionTag != null)
          Positioned(
            left: 3,
            right: 3,
            bottom: 3,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(
                color: actionTagColor ?? AppColors.emerald,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: Colors.white, width: 1.1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.24),
                    blurRadius: 4,
                    offset: const Offset(0, 1.5),
                  ),
                ],
              ),
              child: Text(
                actionTag!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: (width * 0.135).clamp(8.0, 10.5),
                  fontWeight: FontWeight.w900,
                  height: 1.05,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Crisp vector Moroccan Carta suit pip (Coin, Chalice, Sword, Club) for card corner badges.
class _MoroccanSuitPipPainter extends CustomPainter {
  final String suit;
  const _MoroccanSuitPipPainter({required this.suit});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fill = Paint()..color = Colors.white;

    switch (suit) {
      case 'oros': // Moroccan Sun Coin
        canvas.drawCircle(Offset(w / 2, h / 2), w * 0.42, fill);
        canvas.drawCircle(
          Offset(w / 2, h / 2),
          w * 0.22,
          Paint()
            ..color = const Color(0xFFD9820B)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      case 'copas': // Goblet / Chalice
        final cup = Path()
          ..moveTo(w * 0.16, h * 0.14)
          ..lineTo(w * 0.84, h * 0.14)
          ..quadraticBezierTo(w * 0.80, h * 0.60, w * 0.50, h * 0.64)
          ..quadraticBezierTo(w * 0.20, h * 0.60, w * 0.16, h * 0.14)
          ..close();
        canvas.drawPath(cup, fill);
        canvas.drawRect(Rect.fromLTWH(w * 0.43, h * 0.62, w * 0.14, h * 0.22), fill);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.24, h * 0.80, w * 0.52, h * 0.13),
            const Radius.circular(2),
          ),
          fill,
        );
      case 'espadas': // Crossed / Upright Blade
        final blade = Path()
          ..moveTo(w * 0.50, h * 0.06)
          ..lineTo(w * 0.65, h * 0.64)
          ..lineTo(w * 0.35, h * 0.64)
          ..close();
        canvas.drawPath(blade, fill);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.18, h * 0.62, w * 0.64, h * 0.13),
            const Radius.circular(2),
          ),
          fill,
        );
        canvas.drawRect(Rect.fromLTWH(w * 0.43, h * 0.72, w * 0.14, h * 0.22), fill);
      case 'bastos': // Club / Staff
      default:
        final club = Path()
          ..moveTo(w * 0.44, h * 0.10)
          ..lineTo(w * 0.68, h * 0.16)
          ..lineTo(w * 0.56, h * 0.90)
          ..lineTo(w * 0.34, h * 0.86)
          ..close();
        canvas.drawPath(club, fill);
        canvas.drawCircle(Offset(w * 0.30, h * 0.36), w * 0.11, fill);
        canvas.drawCircle(Offset(w * 0.72, h * 0.54), w * 0.11, fill);
    }
  }

  @override
  bool shouldRepaint(covariant _MoroccanSuitPipPainter oldDelegate) =>
      oldDelegate.suit != suit;
}

/// Custom-painted Moroccan geometric Zellige & 8-point Khatam star card back.
/// Crisp at every card size (from 20px opponent mini cards up to large hero cards).
class MoroccanCardBackPainter extends CustomPainter {
  final bool compact;
  const MoroccanCardBackPainter({this.compact = false});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final inset = compact ? 1.8 : math.max(3.2, w * 0.065);
    final inner = Rect.fromLTWH(inset, inset, w - inset * 2, h - inset * 2);
    final r = Radius.circular(math.max(2.5, w * 0.08));

    // 1. Crisp warm ivory card border
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFFFFBF0));

    // 2. Majorelle cobalt gradient interior
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF2064E8),
          AppColors.zelligeCobalt,
          AppColors.zelligeCobaltDeep,
        ],
      ).createShader(inner);
    canvas.drawRRect(RRect.fromRectAndRadius(inner, r), bgPaint);

    // 3. Geometric Moroccan diamond lattice inside clipped area
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(inner, r));

    final gridPaint = Paint()
      ..color = const Color(0xFF56E4DF).withValues(alpha: compact ? 0.24 : 0.20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = compact ? 0.7 : 1.0;

    final step = compact ? math.max(5.5, w * 0.28) : math.max(9.0, w * 0.20);
    for (double y = inner.top - step; y <= inner.bottom + step; y += step) {
      for (double x = inner.left - step; x <= inner.right + step; x += step) {
        final diamond = Path()
          ..moveTo(x, y - step * 0.5)
          ..lineTo(x + step * 0.5, y)
          ..lineTo(x, y + step * 0.5)
          ..lineTo(x - step * 0.5, y)
          ..close();
        canvas.drawPath(diamond, gridPaint);
      }
    }

    // Diagonal sunny sheen
    canvas.drawRect(
      inner,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.16),
            Colors.transparent,
            Colors.black.withValues(alpha: 0.16),
          ],
        ).createShader(inner),
    );
    canvas.restore();

    // 4. Warm golden brass inner frame
    final goldStroke = Paint()
      ..color = AppColors.goldBright
      ..style = PaintingStyle.stroke
      ..strokeWidth = compact ? 1.0 : 1.5;
    canvas.drawRRect(RRect.fromRectAndRadius(inner.deflate(compact ? 1.0 : 2.2), r), goldStroke);

    // 5. Centerpiece 8-pointed Moroccan Khatam star medallion
    final center = Offset(w / 2, h / 2);
    final starRadius = math.min(inner.width, inner.height) * (compact ? 0.34 : 0.36);

    // Outer turquoise halo circle
    canvas.drawCircle(
      center,
      starRadius * 1.12,
      Paint()..color = AppColors.zelligeTeal.withValues(alpha: 0.30),
    );

    // 8-point star (two overlapping rotated squares)
    final goldFill = Paint()..color = AppColors.goldBright;
    final side = starRadius * 1.38;
    for (final angle in [0.0, math.pi / 4]) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: side, height: side),
          Radius.circular(compact ? 1.0 : 2.0),
        ),
        goldFill,
      );
      canvas.restore();
    }

    // Center cobalt & turquoise jewel core
    canvas.drawCircle(center, starRadius * 0.56, Paint()..color = AppColors.zelligeCobaltDeep);
    canvas.drawCircle(center, starRadius * 0.36, Paint()..color = const Color(0xFF47F0E8));
    canvas.drawCircle(center, starRadius * 0.16, Paint()..color = Colors.white);

    // Top & bottom small Moroccan brass finials on non-compact cards
    if (!compact) {
      final dotPaint = Paint()..color = AppColors.goldBright;
      canvas.drawCircle(Offset(w / 2, inner.top + 6.5), 2.3, dotPaint);
      canvas.drawCircle(Offset(w / 2, inner.bottom - 6.5), 2.3, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant MoroccanCardBackPainter oldDelegate) =>
      oldDelegate.compact != compact;
}
