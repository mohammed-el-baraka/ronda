import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/card_model.dart';
import '../theme/app_theme.dart';
import 'chunky_widgets.dart';
import 'playing_card.dart';

/// Floating 3D circular Moroccan tabletop island arena with sculpted sandstone
/// & brass rim, zellige tile trim notches, sunlit oasis emerald felt, and
/// inlaid geometric 8-point rosette centerpiece.
class FloatingTabletopArena extends StatelessWidget {
  final double width;
  final double height;
  final Widget? child;

  const FloatingTabletopArena({
    super.key,
    required this.width,
    required this.height,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _FloatingIslandTablePainter(),
            ),
          ),
          if (child != null) Positioned.fill(child: child!),
        ],
      ),
    );
  }
}

class _FloatingIslandTablePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const islandDepth = 15.0;

    final topOval = Rect.fromLTWH(4, 2, w - 8, h - islandDepth - 6);
    final bottomOval = topOval.shift(const Offset(0, islandDepth));

    // 1. Soft ambient floating drop shadow below island
    canvas.drawOval(
      bottomOval.inflate(5).shift(const Offset(0, 10)),
      Paint()
        ..color = AppColors.rimShadow.withValues(alpha: 0.34)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );

    // 2. Chunky 3D Extruded Sandstone / Cedar Pedestal Underside (silky-smooth oval side wall)
    final pedestalRect = Rect.fromLTRB(
      topOval.left,
      topOval.top,
      topOval.right,
      bottomOval.bottom,
    );
    final pedestalPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Color(0xFF774115),
          AppColors.rimDepth,
          Color(0xFFB56C2C),
          AppColors.rimDepth,
          Color(0xFF6E3A12),
        ],
        stops: [0.0, 0.22, 0.5, 0.78, 1.0],
      ).createShader(pedestalRect);

    final pedestalWall = Path()
      ..moveTo(topOval.left, topOval.center.dy)
      ..lineTo(bottomOval.left, bottomOval.center.dy)
      ..arcTo(bottomOval, math.pi, -math.pi, false)
      ..lineTo(topOval.right, topOval.center.dy)
      ..arcTo(topOval, 0, math.pi, false)
      ..close();
    canvas.drawPath(pedestalWall, pedestalPaint);

    // Subtle sunlit warm highlight band along lower front lip of pedestal
    canvas.drawArc(
      bottomOval.deflate(1.2),
      0.22,
      math.pi - 0.44,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = AppColors.rimTop.withValues(alpha: 0.34),
    );

    // 3. Top Beveled Rim (Sunlit Carved Moroccan Sandstone + Warm Brass)
    canvas.drawOval(
      topOval,
      Paint()..shader = AppGradients.brassRim.createShader(topOval),
    );

    // Specular sunlit highlight along upper rim edge
    canvas.drawOval(
      topOval.deflate(1.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.72),
            Colors.white.withValues(alpha: 0.10),
            Colors.transparent,
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(topOval),
    );

    // 4. Moroccan Zellige Turquoise & Gold Stud Inlays Around Rim
    final rx = topOval.width / 2 - 7.5;
    final ry = topOval.height / 2 - 7.5;
    final center = topOval.center;
    const tileCount = 24;
    for (int i = 0; i < tileCount; i++) {
      final a = (i * math.pi * 2) / tileCount;
      final px = center.dx + math.cos(a) * rx;
      final py = center.dy + math.sin(a) * ry;
      final isCardinal = i % 6 == 0;
      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(a + math.pi / 4);
      final s = isCardinal ? 5.2 : 3.4;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: s, height: s),
          const Radius.circular(1.0),
        ),
        Paint()
          ..color = isCardinal
              ? AppColors.goldBright
              : (i.isEven ? AppColors.zelligeTeal : AppColors.zelligeCobalt)
                  .withValues(alpha: 0.72),
      );
      canvas.restore();
    }

    // 5. Recessed Inner Rim Lip (creates crisp 3D sunken tabletop dish)
    final feltOval = topOval.deflate(14.5);
    canvas.drawOval(
      feltOval.inflate(2.2),
      Paint()..color = const Color(0xFF0A5330),
    );

    // 6. Sunlit Oasis Emerald Felt Surface
    canvas.drawOval(
      feltOval,
      Paint()..shader = AppGradients.oasisFelt.createShader(feltOval),
    );

    // Subtle recessed top inner shadow inside the felt
    canvas.save();
    canvas.clipPath(Path()..addOval(feltOval));
    canvas.drawOval(
      feltOval.shift(const Offset(0, 6)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..color = const Color(0xFF0A4B2B).withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    // 7. Inlaid Subtle Moroccan Zellige Rosette & Gold Ring on Felt
    final feltCenter = feltOval.center;
    final rosetteR = math.min(feltOval.width, feltOval.height) * 0.34;
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = AppColors.goldBright.withValues(alpha: 0.24);
    canvas.drawOval(feltOval.deflate(12), ringPaint);

    final rosetteStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = Colors.white.withValues(alpha: 0.14);
    canvas.drawCircle(feltCenter, rosetteR, rosetteStroke);
    canvas.drawCircle(feltCenter, rosetteR * 0.72, rosetteStroke);

    // 8-point Khatam geometric watermark
    final side = rosetteR * 1.12;
    for (final angle in [0.0, math.pi / 4]) {
      canvas.save();
      canvas.translate(feltCenter.dx, feltCenter.dy);
      canvas.rotate(angle);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: side, height: side),
          const Radius.circular(6),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xFFFFF3C2).withValues(alpha: 0.14),
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 3D-style glossy curved directional arrows orbiting the center play zone
/// to clearly show Moroccan Ronda's counter-clockwise turn flow
/// (Bottom -> Right -> Top -> Left -> Bottom).
class CurvedTurnArrows extends StatefulWidget {
  final double size;
  final bool isMyTurn;
  final int activeRelativeSeat; // 0=South, 1=Right, 2=Top, 3=Left

  const CurvedTurnArrows({
    super.key,
    required this.size,
    required this.isMyTurn,
    required this.activeRelativeSeat,
  });

  @override
  State<CurvedTurnArrows> createState() => _CurvedTurnArrowsState();
}

class _CurvedTurnArrowsState extends State<CurvedTurnArrows>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    )..repeat();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _spin,
          builder: (context, _) {
            // Smooth counter-clockwise rotation matching actual Ronda turn order
            final phase = -_spin.value * math.pi * 2;
            return CustomPaint(
              painter: _Curved3DArrowsPainter(
                rotation: phase,
                isMyTurn: widget.isMyTurn,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Curved3DArrowsPainter extends CustomPainter {
  final double rotation;
  final bool isMyTurn;

  const _Curved3DArrowsPainter({
    required this.rotation,
    required this.isMyTurn,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.44;
    final strokeW = (size.width * 0.044).clamp(6.0, 10.5);

    // Draw 2 opposite chunky 3D curved arrows orbiting counter-clockwise
    const sweep = -1.22; // negative sweep = counter-clockwise in Flutter canvas
    for (int i = 0; i < 2; i++) {
      final startAngle = rotation + i * math.pi + 0.55;
      _drawSingle3DArrow(canvas, center, radius, startAngle, sweep, strokeW);
    }
  }

  void _drawSingle3DArrow(
    Canvas canvas,
    Offset center,
    double radius,
    double startAngle,
    double sweep,
    double strokeW,
  ) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    final endAngle = startAngle + sweep;

    // Colors shift from vibrant sunlit turquoise/white to radiant gold on your turn
    final bodyTop = isMyTurn ? const Color(0xFFFFEE8A) : const Color(0xFFA7F7F0);
    final bodyMain = isMyTurn ? AppColors.goldBright : const Color(0xFF42DFD3);
    final extrudeColor = isMyTurn ? const Color(0xFF9C5D06) : const Color(0xFF0A695E);

    // 1. Soft shadow on felt
    final shadowCenter = center.translate(0, 6);
    final shadowRect = Rect.fromCircle(center: shadowCenter, radius: radius);
    canvas.drawArc(
      shadowRect,
      startAngle,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW + 2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF083A22).withValues(alpha: 0.30)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // 2. Chunky 3D Extruded Underside Lip (shifted +3.2px Y)
    final extrudeCenter = center.translate(0, 3.2);
    final extrudeRect = Rect.fromCircle(center: extrudeCenter, radius: radius);
    canvas.drawArc(
      extrudeRect,
      startAngle,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round
        ..color = extrudeColor,
    );
    _drawArrowHead(canvas, extrudeCenter, radius, endAngle, strokeW, extrudeColor);

    // 3. Main Glossy Curved Arrow Body
    canvas.drawArc(
      rect,
      startAngle,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [bodyTop, bodyMain],
        ).createShader(rect),
    );
    _drawArrowHead(canvas, center, radius, endAngle, strokeW, bodyMain);

    // 4. Crisp White Specular Gloss Line along center of arc
    canvas.drawArc(
      Rect.fromCircle(center: center.translate(0, -1.0), radius: radius),
      startAngle - 0.08,
      sweep + 0.16,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW * 0.28
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.65),
    );
  }

  void _drawArrowHead(
    Canvas canvas,
    Offset center,
    double radius,
    double endAngle,
    double strokeW,
    Color color,
  ) {
    final tipBase = Offset(
      center.dx + math.cos(endAngle) * radius,
      center.dy + math.sin(endAngle) * radius,
    );
    // Tangent for counter-clockwise motion is (sin(theta), -cos(theta))
    final tangentAngle = endAngle - math.pi / 2;
    final headLen = strokeW * 1.95;
    final headHalfW = strokeW * 1.18;

    canvas.save();
    canvas.translate(tipBase.dx, tipBase.dy);
    canvas.rotate(tangentAngle);
    final head = Path()
      ..moveTo(headLen * 0.72, 0)
      ..lineTo(-headLen * 0.45, -headHalfW)
      ..quadraticBezierTo(-headLen * 0.15, 0, -headLen * 0.45, headHalfW)
      ..close();
    canvas.drawPath(head, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Curved3DArrowsPainter oldDelegate) =>
      oldDelegate.rotation != rotation || oldDelegate.isMyTurn != isMyTurn;
}

/// Thick 3D stacked draw deck on the upper-left table area with custom Moroccan
/// zellige card backs, layered paper thickness, card counter pill, and a
/// floating glowing amber/gold faceted gem beacon when action is needed.
class DrawDeckStack extends StatefulWidget {
  final int deckCount;
  final bool showBeacon;
  final double cardWidth;

  const DrawDeckStack({
    super.key,
    required this.deckCount,
    required this.showBeacon,
    this.cardWidth = 44,
  });

  @override
  State<DrawDeckStack> createState() => _DrawDeckStackState();
}

class _DrawDeckStackState extends State<DrawDeckStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bob;

  @override
  void initState() {
    super.initState();
    _bob = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.cardWidth;
    final h = w * 1.48;
    final layers = widget.deckCount == 0
        ? 0
        : (widget.deckCount / 6).ceil().clamp(1, 5);
    final stackThickness = layers * 2.6;

    return SizedBox(
      width: w + 24,
      height: h + 46,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          // 1. Thick 3D Deck Stack (or brass empty slot)
          Positioned(
            bottom: 16,
            child: Transform.rotate(
              angle: -0.09,
              child: widget.deckCount == 0
                  ? Container(
                      width: w,
                      height: h,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0E5E38).withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(w * 0.15),
                        border: Border.all(
                          color: AppColors.goldBright.withValues(alpha: 0.42),
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        Icons.style_rounded,
                        size: w * 0.44,
                        color: AppColors.goldBright.withValues(alpha: 0.4),
                      ),
                    )
                  : SizedBox(
                      width: w + 4,
                      height: h + stackThickness + 4,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // Ground shadow under thick deck
                          Positioned(
                            left: 2,
                            right: -2,
                            bottom: -2,
                            height: h,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(w * 0.15),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF072B1C).withValues(alpha: 0.46),
                                    blurRadius: 12,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // Stacked cream paper layers creating real 3D thickness
                          for (int i = 0; i < layers; i++)
                            Positioned(
                              left: 0,
                              bottom: i * 2.6,
                              child: Container(
                                width: w,
                                height: h,
                                decoration: BoxDecoration(
                                  color: i.isEven
                                      ? const Color(0xFFEDE2CC)
                                      : const Color(0xFFD8C6A3),
                                  borderRadius: BorderRadius.circular(w * 0.14),
                                  border: Border.all(
                                    color: const Color(0xFFBBA37B),
                                    width: 0.9,
                                  ),
                                ),
                              ),
                            ),
                          // Top Moroccan Zellige Card Back
                          Positioned(
                            left: 0,
                            bottom: layers * 2.6,
                            child: PlayingCardWidget(
                              faceDown: true,
                              width: w,
                              height: h,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),

          // 2. Compact Deck Card Count Pill
          Positioned(
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF0F354C).withValues(alpha: 0.90),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(
                  color: AppColors.goldBright.withValues(alpha: 0.72),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.layers_rounded, size: 11, color: AppColors.goldBright),
                  const SizedBox(width: 3),
                  Text(
                    '${widget.deckCount}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Floating Glowing Golden / Amber Faceted Gem Beacon
          if (widget.showBeacon)
            AnimatedBuilder(
              animation: _bob,
              builder: (context, child) {
                final t = Curves.easeInOutSine.transform(_bob.value);
                return Positioned(
                  top: 2 - t * 6.5,
                  child: Transform.scale(
                    scale: 0.94 + t * 0.10,
                    child: child,
                  ),
                );
              },
              child: SizedBox(
                width: 28,
                height: 30,
                child: CustomPaint(painter: _AmberGemBeaconPainter()),
              ),
            ),
        ],
      ),
    );
  }
}

class _AmberGemBeaconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Radiant amber aura glow
    canvas.drawCircle(
      Offset(cx, cy),
      size.width * 0.62,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.goldBright.withValues(alpha: 0.80),
            AppColors.amberGlow.withValues(alpha: 0.28),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: size.width * 0.62)),
    );

    // Diamond / Moroccan Lantern Gem Silhouette
    final gem = Path()
      ..moveTo(cx, 1.5)
      ..lineTo(size.width - 4.5, cy)
      ..lineTo(cx, size.height - 1.5)
      ..lineTo(4.5, cy)
      ..close();

    // Rich golden gradient body
    canvas.drawPath(
      gem,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFF8BA),
            AppColors.goldBright,
            AppColors.gold,
          ],
        ).createShader(Offset.zero & size),
    );

    // Top-left bright facet
    final facet = Path()
      ..moveTo(cx, 2.5)
      ..lineTo(cx, cy)
      ..lineTo(5.5, cy)
      ..close();
    canvas.drawPath(facet, Paint()..color = Colors.white.withValues(alpha: 0.58));

    // Bottom-right warm amber facet
    final darkFacet = Path()
      ..moveTo(cx, cy)
      ..lineTo(size.width - 5.5, cy)
      ..lineTo(cx, size.height - 2.5)
      ..close();
    canvas.drawPath(darkFacet, Paint()..color = const Color(0xFFC26A04).withValues(alpha: 0.45));

    // Crisp white rim
    canvas.drawPath(
      gem,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Opponent seat positioned on Top, Left, or Right of the floating island:
/// rounded-square Moroccan avatar badge + glowing active ring + name tag +
/// fanned/overlapping row of custom Moroccan card backs with readable count.
enum OpponentPosition { top, left, right }

class OpponentSeatCluster extends StatelessWidget {
  final RondaPlayer player;
  final bool isTurn;
  final bool isAlly;
  final OpponentPosition position;
  final String? emoteText;
  final double avatarSize;

  const OpponentSeatCluster({
    super.key,
    required this.player,
    required this.isTurn,
    required this.isAlly,
    required this.position,
    this.emoteText,
    this.avatarSize = 46,
  });

  @override
  Widget build(BuildContext context) {
    final badge = MoroccanAvatarBadge(
      avatarKey: player.avatar,
      name: player.name,
      size: avatarSize,
      isTurn: isTurn,
      isAlly: isAlly,
      maxNameWidth: position == OpponentPosition.top ? 112 : 76,
    );

    final fan = _OpponentCardFan(
      cardCount: player.cardCount,
      compact: position != OpponentPosition.top,
    );

    final content = position == OpponentPosition.top
        ? Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              badge,
              const SizedBox(width: 8),
              fan,
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              badge,
              const SizedBox(height: 5),
              fan,
            ],
          );

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          content,
          if (emoteText != null)
            Positioned(
              top: position == OpponentPosition.top ? null : -28,
              bottom: position == OpponentPosition.top ? -24 : null,
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: TabletopEmoteBubble(text: emoteText!),
              ),
            ),
        ],
      ),
    );
  }
}

class _OpponentCardFan extends StatelessWidget {
  final int cardCount;
  final bool compact;

  const _OpponentCardFan({
    required this.cardCount,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final cardW = compact ? 20.0 : 23.0;
    final cardH = cardW * 1.48;
    final visible = cardCount.clamp(0, 4);
    final step = compact ? 11.5 : 13.5;
    final fanWidth = visible == 0 ? 28.0 : cardW + (visible - 1) * step + 6;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: fanWidth,
          height: cardH + 6,
          child: visible == 0
              ? const SizedBox.shrink()
              : Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: List.generate(visible, (i) {
                    final mid = (visible - 1) / 2.0;
                    final dx = (i - mid) * step;
                    final angle = (i - mid) * 0.11;
                    final dy = (i - mid).abs() * 1.6;
                    return Transform.translate(
                      offset: Offset(dx, dy),
                      child: Transform.rotate(
                        angle: angle,
                        child: PlayingCardWidget(
                          faceDown: true,
                          width: cardW,
                          height: cardH,
                        ),
                      ),
                    );
                  }),
                ),
        ),
        if (cardCount > 0)
          Container(
            margin: const EdgeInsets.only(top: 1),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: AppColors.borderDepth, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 3,
                  offset: const Offset(0, 1.5),
                ),
              ],
            ),
            child: Text(
              '$cardCount',
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 9.5,
                fontWeight: FontWeight.w900,
                height: 1.1,
              ),
            ),
          ),
      ],
    );
  }
}

/// Center Play Zone rendering active Ronda table cards with slight organic
/// rotation, smooth entrance pop, Darb glint on the last dropped card,
/// and bright golden capture-preview highlights.
class CenterPlayZone extends StatelessWidget {
  final List<RondaCard> tableCards;
  final Set<String> captureHighlightIds;
  final String? darbTargetCardId;
  final double maxWidth;
  final double maxHeight;

  const CenterPlayZone({
    super.key,
    required this.tableCards,
    required this.captureHighlightIds,
    required this.maxWidth,
    required this.maxHeight,
    this.darbTargetCardId,
  });

  double _organicAngle(String id) {
    int hash = 0;
    for (final code in id.codeUnits) {
      hash = (hash * 31 + code) & 0x7FFFFFFF;
    }
    final norm = (hash % 100) / 100.0; // 0..1
    return (norm - 0.5) * 0.16; // -0.08 .. +0.08 rad
  }

  double _organicOffsetY(String id) {
    int hash = 17;
    for (final code in id.codeUnits) {
      hash = (hash * 19 + code) & 0x7FFFFFFF;
    }
    return ((hash % 7) - 3).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    if (tableCards.isEmpty) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF0E683B).withValues(alpha: 0.42),
              border: Border.all(
                color: AppColors.goldBright.withValues(alpha: 0.45),
                width: 1.6,
              ),
            ),
            child: Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.goldBright.withValues(alpha: 0.72),
              size: 24,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF0A4D2B).withValues(alpha: 0.52),
              borderRadius: BorderRadius.circular(99),
            ),
            child: const Text(
              'الطابلة خاوية',
              style: TextStyle(
                color: Color(0xFFE9FFF2),
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      );
    }

    // Dynamically scale card size so 1..8+ table cards stay crisp & never overflow
    final count = tableCards.length;
    double cardW;
    if (count <= 3) {
      cardW = (maxWidth * 0.29).clamp(48.0, 62.0);
    } else if (count <= 6) {
      cardW = (maxWidth * 0.25).clamp(44.0, 56.0);
    } else {
      cardW = (maxWidth * 0.21).clamp(38.0, 49.0);
    }
    // Also constrain by vertical room (up to 2 rows)
    final maxCardH = (maxHeight - 16) / (count > 4 ? 2.08 : 1.15);
    cardW = math.min(cardW, maxCardH / 1.50).clamp(38.0, 62.0);
    final cardH = cardW * 1.48;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
      child: Center(
        child: Wrap(
          alignment: WrapAlignment.center,
          runAlignment: WrapAlignment.center,
          spacing: count > 5 ? 5 : 8,
          runSpacing: count > 5 ? 5 : 8,
          children: tableCards.map((c) {
            final isCapture = captureHighlightIds.contains(c.id);
            final isDarbTarget = darbTargetCardId == c.id;
            return _OrganicTableCard(
              key: ValueKey('table_${c.id}'),
              card: c,
              width: cardW,
              height: cardH,
              angle: _organicAngle(c.id),
              jitterY: _organicOffsetY(c.id),
              isCaptureHighlighted: isCapture,
              isDarbTarget: isDarbTarget,
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _OrganicTableCard extends StatelessWidget {
  final RondaCard card;
  final double width;
  final double height;
  final double angle;
  final double jitterY;
  final bool isCaptureHighlighted;
  final bool isDarbTarget;

  const _OrganicTableCard({
    super.key,
    required this.card,
    required this.width,
    required this.height,
    required this.angle,
    required this.jitterY,
    required this.isCaptureHighlighted,
    required this.isDarbTarget,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutBack,
      builder: (context, t, child) {
        return Transform.translate(
          offset: Offset(0, jitterY + (1 - t) * -14),
          child: Transform.scale(
            scale: 0.72 + t * 0.28,
            child: Transform.rotate(
              angle: isCaptureHighlighted ? 0 : angle,
              child: child,
            ),
          ),
        );
      },
      child: PlayingCardWidget(
        card: card,
        width: width,
        height: height,
        isHighlighted: isCaptureHighlighted,
        actionTag: isCaptureHighlighted
            ? 'أكل!'
            : (isDarbTarget ? 'ضربة' : null),
        actionTagColor: isCaptureHighlighted
            ? AppColors.emerald
            : AppColors.terracotta,
      ),
    );
  }
}

/// Tactile comic-style speech bubble for player quick emotes.
class TabletopEmoteBubble extends StatelessWidget {
  final String text;
  const TabletopEmoteBubble({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.65, end: 1.0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4.5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: AppColors.gold, width: 2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0A2E20).withValues(alpha: 0.28),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: AppColors.ink,
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

/// Snappy animated play-to-center arc overlay when any seat throws a card.
class FlyingCardArc extends StatefulWidget {
  final RondaCard card;
  final Alignment fromAlignment;
  final VoidCallback onDone;

  const FlyingCardArc({
    super.key,
    required this.card,
    required this.fromAlignment,
    required this.onDone,
  });

  @override
  State<FlyingCardArc> createState() => _FlyingCardArcState();
}

class _FlyingCardArcState extends State<FlyingCardArc>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    )..forward();
    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onDone();
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          final t = Curves.easeOutCubic.transform(_ctrl.value);
          final arcLift = math.sin(t * math.pi) * -0.14;
          final curAlign = Alignment.lerp(widget.fromAlignment, Alignment.center, t)!
              .add(Alignment(0, arcLift)) as Alignment;
          final scale = 1.08 - t * 0.26 + math.sin(t * math.pi) * 0.14;
          final spin = (1 - t) * (widget.fromAlignment.x >= 0 ? 0.35 : -0.35);
          final fade = t > 0.82 ? (1.0 - (t - 0.82) / 0.18).clamp(0.0, 1.0) : 1.0;

          return Align(
            alignment: curAlign,
            child: Opacity(
              opacity: fade,
              child: Transform.scale(
                scale: scale,
                child: Transform.rotate(angle: spin, child: child),
              ),
            ),
          );
        },
        child: PlayingCardWidget(
          card: widget.card,
          width: 60,
          height: 90,
          isHighlighted: true,
        ),
      ),
    );
  }
}
