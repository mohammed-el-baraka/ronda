import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// Vibrant Mediterranean / Atlantic coastal sky backdrop with soft stylized
/// sunbeams, clouds, and subtle Moroccan mosaic shimmer.
class SkyBackdrop extends StatelessWidget {
  final Widget child;
  final bool showHorizonClouds;

  const SkyBackdrop({
    super.key,
    required this.child,
    this.showHorizonClouds = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppGradients.sunnySky),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: CustomPaint(
              painter: _SunnySkyPainter(showClouds: showHorizonClouds),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _SunnySkyPainter extends CustomPainter {
  final bool showClouds;
  const _SunnySkyPainter({required this.showClouds});

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Soft radial warm sunlight bloom from upper-right
    final sunCenter = Offset(size.width * 0.84, size.height * 0.08);
    final sunPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.sunGlow.withValues(alpha: 0.42),
          AppColors.sunGlow.withValues(alpha: 0.12),
          Colors.transparent,
        ],
        stops: const [0.0, 0.42, 1.0],
      ).createShader(Rect.fromCircle(center: sunCenter, radius: size.width * 0.72));
    canvas.drawCircle(sunCenter, size.width * 0.72, sunPaint);

    // 2. Subtle rotating sunbeams
    final rayPaint = Paint()..color = Colors.white.withValues(alpha: 0.065);
    const rayCount = 8;
    for (int i = 0; i < rayCount; i++) {
      final a1 = (i * math.pi * 2) / rayCount + 0.15;
      final a2 = a1 + 0.18;
      final r = size.longestSide * 1.1;
      final path = Path()
        ..moveTo(sunCenter.dx, sunCenter.dy)
        ..lineTo(sunCenter.dx + math.cos(a1) * r, sunCenter.dy + math.sin(a1) * r)
        ..lineTo(sunCenter.dx + math.cos(a2) * r, sunCenter.dy + math.sin(a2) * r)
        ..close();
      canvas.drawPath(path, rayPaint);
    }

    // 3. Soft stylized casual clouds
    if (showClouds) {
      final cloudPaint = Paint()..color = Colors.white.withValues(alpha: 0.24);
      _drawCloud(canvas, Offset(size.width * 0.14, size.height * 0.13), size.width * 0.15, cloudPaint);
      _drawCloud(canvas, Offset(size.width * 0.86, size.height * 0.22), size.width * 0.13, cloudPaint);
      _drawCloud(canvas, Offset(size.width * 0.10, size.height * 0.76), size.width * 0.18, cloudPaint);
      _drawCloud(canvas, Offset(size.width * 0.90, size.height * 0.82), size.width * 0.16, cloudPaint);
    }

    // 4. Delicate 8-point Moroccan star sparkles floating softly in sky corners
    final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.22);
    _drawMiniStar(canvas, Offset(size.width * 0.12, size.height * 0.27), 7, starPaint);
    _drawMiniStar(canvas, Offset(size.width * 0.89, size.height * 0.34), 6, starPaint);
    _drawMiniStar(canvas, Offset(size.width * 0.78, size.height * 0.11), 9, starPaint);
    _drawMiniStar(canvas, Offset(size.width * 0.22, size.height * 0.88), 5.5, starPaint);
  }

  void _drawCloud(Canvas canvas, Offset c, double w, Paint p) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: w * 1.45, height: w * 0.46),
        Radius.circular(w * 0.25),
      ),
      p,
    );
    canvas.drawCircle(Offset(c.dx - w * 0.26, c.dy - w * 0.14), w * 0.28, p);
    canvas.drawCircle(Offset(c.dx + w * 0.16, c.dy - w * 0.20), w * 0.34, p);
  }

  void _drawMiniStar(Canvas canvas, Offset center, double r, Paint paint) {
    final path = Path();
    for (int i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final radius = i.isEven ? r : r * 0.36;
      final pt = Offset(center.dx + math.cos(angle) * radius, center.dy + math.sin(angle) * radius);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SunnySkyPainter oldDelegate) =>
      oldDelegate.showClouds != showClouds;
}

/// Chunky rounded card/container with subtle 3D bottom lip, soft bevel,
/// and crisp tabletop drop shadow.
class ChunkySurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color depthColor;
  final Color borderColor;
  final double radius;
  final double depth;

  const ChunkySurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.surface,
    this.depthColor = AppColors.borderDepth,
    this.borderColor = AppColors.border,
    this.radius = AppRadii.lg,
    this.depth = 4.5,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: depthColor,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: AppShadows.softLift(blur: 18, y: 8),
      ),
      padding: EdgeInsets.only(bottom: depth),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius - 1),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: child,
      ),
    );
  }
}

enum ChunkyButtonStyle { gold, emerald, azure, cream, danger }

/// Tactile 3D beveled button with physical press-down depth and top gloss bar.
class ChunkyButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final ChunkyButtonStyle style;
  final double height;
  final double radius;
  final double fontSize;

  const ChunkyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.style = ChunkyButtonStyle.emerald,
    this.height = 52,
    this.radius = 16,
    this.fontSize = 15.5,
  });

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  bool _pressed = false;

  ({Color top, Color bottom, Color depth, Color border, Color fg}) _palette() {
    switch (widget.style) {
      case ChunkyButtonStyle.gold:
        return (
          top: const Color(0xFFFFE16B),
          bottom: const Color(0xFFF3AF1E),
          depth: AppColors.goldDepth,
          border: const Color(0xFFFFF4B8),
          fg: const Color(0xFF2B1B04),
        );
      case ChunkyButtonStyle.emerald:
        return (
          top: AppColors.emeraldLight,
          bottom: AppColors.emerald,
          depth: AppColors.emeraldDepth,
          border: const Color(0xFF7BEAB0),
          fg: Colors.white,
        );
      case ChunkyButtonStyle.azure:
        return (
          top: AppColors.azureLight,
          bottom: AppColors.azure,
          depth: AppColors.azureDepth,
          border: const Color(0xFF9AD0FF),
          fg: Colors.white,
        );
      case ChunkyButtonStyle.danger:
        return (
          top: const Color(0xFFFF665E),
          bottom: AppColors.danger,
          depth: AppColors.dangerDepth,
          border: const Color(0xFFFFACA6),
          fg: Colors.white,
        );
      case ChunkyButtonStyle.cream:
        return (
          top: Colors.white,
          bottom: AppColors.bgCream,
          depth: AppColors.borderDepth,
          border: Colors.white,
          fg: AppColors.ink,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final p = _palette();
    const lip = 4.5;
    final offset = _pressed && enabled ? 3.5 : 0.0;

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _pressed = false);
              HapticFeedback.lightImpact();
              widget.onPressed?.call();
            }
          : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.52,
        child: SizedBox(
          height: widget.height + lip,
          child: Stack(
            children: [
              // 3D Extruded Bottom Lip
              Positioned.fill(
                top: lip,
                child: Container(
                  decoration: BoxDecoration(
                    color: p.depth,
                    borderRadius: BorderRadius.circular(widget.radius),
                    boxShadow: [
                      BoxShadow(
                        color: p.depth.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),
              // Interactive Beveled Top Cap
              AnimatedPositioned(
                duration: const Duration(milliseconds: 80),
                curve: Curves.easeOut,
                top: offset,
                left: 0,
                right: 0,
                height: widget.height,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [p.top, p.bottom],
                    ),
                    borderRadius: BorderRadius.circular(widget.radius),
                    border: Border.all(
                      color: p.border.withValues(alpha: 0.65),
                      width: 1.5,
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Soft glossy highlight along top edge
                      Positioned(
                        top: 3,
                        left: 10,
                        right: 10,
                        height: widget.height * 0.34,
                        child: IgnorePointer(
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(widget.radius - 4),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withValues(alpha: 0.36),
                                  Colors.white.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (widget.icon != null) ...[
                                Icon(widget.icon, color: p.fg, size: widget.fontSize + 4),
                                const SizedBox(width: 7),
                              ],
                              Flexible(
                                child: Text(
                                  widget.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: p.fg,
                                    fontSize: widget.fontSize,
                                    fontWeight: FontWeight.w900,
                                    height: 1.1,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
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

/// Chunky 3D squircle icon button for minimal HUD chrome (Settings gear, Emotes, Rules).
class ChunkyIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final double size;
  final Color topColor;
  final Color bottomColor;
  final Color depthColor;
  final Color iconColor;
  final String? tooltip;

  const ChunkyIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.size = 46,
    this.topColor = Colors.white,
    this.bottomColor = const Color(0xFFF3E9D4),
    this.depthColor = const Color(0xFFC5B18C),
    this.iconColor = AppColors.ink,
    this.tooltip,
  });

  @override
  State<ChunkyIconButton> createState() => _ChunkyIconButtonState();
}

class _ChunkyIconButtonState extends State<ChunkyIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final r = widget.size * 0.32;
    const lip = 4.0;
    final btn = GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.lightImpact();
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: SizedBox(
        width: widget.size,
        height: widget.size + lip,
        child: Stack(
          children: [
            Positioned.fill(
              top: lip,
              child: Container(
                decoration: BoxDecoration(
                  color: widget.depthColor,
                  borderRadius: BorderRadius.circular(r),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0A324D).withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 75),
              top: _pressed ? 3.0 : 0.0,
              left: 0,
              right: 0,
              height: widget.size,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [widget.topColor, widget.bottomColor],
                  ),
                  borderRadius: BorderRadius.circular(r),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.85),
                    width: 1.8,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      top: 3,
                      left: 6,
                      right: 6,
                      height: widget.size * 0.32,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(r * 0.65),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white.withValues(alpha: 0.65),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Icon(widget.icon, color: widget.iconColor, size: widget.size * 0.50),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: btn);
    }
    return btn;
  }
}

/// Tactile rounded-square Moroccan avatar badge with illustrated cultural motif,
/// clean double border, animated active-turn golden glow ring, and optional name tag.
class MoroccanAvatarBadge extends StatefulWidget {
  final String avatarKey;
  final String? name;
  final double size;
  final bool isTurn;
  final bool isAlly;
  final bool showNameTag;
  final double maxNameWidth;

  const MoroccanAvatarBadge({
    super.key,
    required this.avatarKey,
    this.name,
    this.size = 52,
    this.isTurn = false,
    this.isAlly = true,
    this.showNameTag = true,
    this.maxNameWidth = 84,
  });

  @override
  State<MoroccanAvatarBadge> createState() => _MoroccanAvatarBadgeState();
}

class _MoroccanAvatarBadgeState extends State<MoroccanAvatarBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    if (widget.isTurn) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant MoroccanAvatarBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isTurn && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!widget.isTurn && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.size * 0.28;
    final teamRingColor = widget.isAlly ? AppColors.emeraldLight : AppColors.azureLight;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            final glowT = widget.isTurn ? _pulse.value : 0.0;
            final scale = widget.isTurn ? 1.0 + glowT * 0.045 : 1.0;

            return Transform.scale(
              scale: scale,
              child: Container(
                width: widget.size + 8,
                height: widget.size + 8,
                padding: const EdgeInsets.all(3.2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius + 4),
                  gradient: widget.isTurn
                      ? const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFFFFF3A1),
                            AppColors.goldBright,
                            AppColors.amberGlow,
                          ],
                        )
                      : LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white,
                            teamRingColor.withValues(alpha: 0.72),
                          ],
                        ),
                  boxShadow: widget.isTurn
                      ? [
                          BoxShadow(
                            color: AppColors.goldBright.withValues(alpha: 0.62 + glowT * 0.28),
                            blurRadius: 14 + glowT * 8,
                            spreadRadius: 1.5 + glowT * 1.5,
                          ),
                          BoxShadow(
                            color: const Color(0xFF0A2E20).withValues(alpha: 0.35),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : [
                          BoxShadow(
                            color: const Color(0xFF0B354D).withValues(alpha: 0.32),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                ),
                child: child,
              ),
            );
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: CustomPaint(
              size: Size.square(widget.size),
              painter: _MoroccanAvatarArtPainter(avatarKey: widget.avatarKey),
            ),
          ),
        ),
        if (widget.showNameTag && widget.name != null) ...[
          const SizedBox(height: 4),
          Container(
            constraints: BoxConstraints(maxWidth: widget.maxNameWidth),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
            decoration: BoxDecoration(
              gradient: widget.isTurn
                  ? const LinearGradient(
                      colors: [Color(0xFFFFE57F), AppColors.goldBright],
                    )
                  : LinearGradient(
                      colors: [
                        const Color(0xFF0D2E45).withValues(alpha: 0.86),
                        const Color(0xFF103E59).withValues(alpha: 0.86),
                      ],
                    ),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                color: widget.isTurn
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.32),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.isTurn
                        ? AppColors.emerald
                        : (widget.isAlly ? AppColors.goldBright : AppColors.azureLight),
                  ),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    widget.name!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: widget.isTurn ? const Color(0xFF281803) : Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Custom-painted vibrant Moroccan cultural emblems for the 6 avatar presets.
class _MoroccanAvatarArtPainter extends CustomPainter {
  final String avatarKey;
  const _MoroccanAvatarArtPainter({required this.avatarKey});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;
    final c = Offset(w / 2, h / 2);

    // Rich sunlit Moroccan craft background per avatar
    final List<Color> bgColors;
    switch (avatarKey) {
      case 'tarboosh':
        bgColors = const [Color(0xFFFFD86F), Color(0xFFE58C26)];
      case 'fez':
        bgColors = const [Color(0xFF39A0FF), Color(0xFF1749B8)];
      case 'djellaba':
        bgColors = const [Color(0xFF34C98C), Color(0xFF0E744B)];
      case 'tea':
        bgColors = const [Color(0xFF2ED3C6), Color(0xFF0D7B82)];
      case 'sheikh':
        bgColors = const [Color(0xFFA86BF7), Color(0xFF5D2BB2)];
      case 'mustache':
      default:
        bgColors = const [Color(0xFFFF8866), Color(0xFFC83F2B)];
    }

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: bgColors,
        ).createShader(rect),
    );

    // Soft radial inner glow
    canvas.drawCircle(
      Offset(w * 0.35, h * 0.28),
      w * 0.55,
      Paint()..color = Colors.white.withValues(alpha: 0.18),
    );

    // Subtle geometric corner arcs
    final ringPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.035;
    canvas.drawCircle(c, w * 0.42, ringPaint);

    // Paint the specific authentic Moroccan motif
    switch (avatarKey) {
      case 'tarboosh':
        _paintTarboosh(canvas, w, h);
      case 'fez':
        _paintZelligeStar(canvas, c, w * 0.34);
      case 'djellaba':
        _paintArchShield(canvas, w, h);
      case 'tea':
        _paintMoroccanTeapot(canvas, w, h);
      case 'sheikh':
        _paintAtlasCrown(canvas, w, h);
      case 'mustache':
      default:
        _paintCrescentLantern(canvas, w, h);
    }

    // Top glossy highlight band for 3D toy sheen
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.1, h * 0.06, w * 0.8, h * 0.24),
        Radius.circular(w * 0.16),
      ),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.38),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.3)),
    );
  }

  void _paintTarboosh(Canvas canvas, double w, double h) {
    // Classic Moroccan red Fez / Tarboush with dark crimson shade & gold tassel
    final shadow = Path()
      ..moveTo(w * 0.26, h * 0.74)
      ..lineTo(w * 0.34, h * 0.30)
      ..quadraticBezierTo(w * 0.5, h * 0.24, w * 0.66, h * 0.30)
      ..lineTo(w * 0.74, h * 0.74)
      ..quadraticBezierTo(w * 0.5, h * 0.83, w * 0.26, h * 0.74)
      ..close();
    canvas.drawPath(shadow, Paint()..color = const Color(0xFFB31926));

    final cap = Path()
      ..moveTo(w * 0.28, h * 0.71)
      ..lineTo(w * 0.35, h * 0.30)
      ..quadraticBezierTo(w * 0.5, h * 0.25, w * 0.65, h * 0.30)
      ..lineTo(w * 0.71, h * 0.71)
      ..quadraticBezierTo(w * 0.5, h * 0.78, w * 0.28, h * 0.71)
      ..close();
    canvas.drawPath(cap, Paint()..color = const Color(0xFFE02438));

    // Gold band along bottom rim
    canvas.drawArc(
      Rect.fromLTWH(w * 0.27, h * 0.64, w * 0.46, h * 0.14),
      0.15,
      math.pi - 0.3,
      false,
      Paint()
        ..color = AppColors.goldBright
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.055
        ..strokeCap = StrokeCap.round,
    );

    // Tassel cord & tuft
    final cord = Path()
      ..moveTo(w * 0.5, h * 0.27)
      ..quadraticBezierTo(w * 0.70, h * 0.24, w * 0.76, h * 0.48);
    canvas.drawPath(
      cord,
      Paint()
        ..color = const Color(0xFF1A1D29)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.045
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.76, h * 0.54), width: w * 0.12, height: h * 0.17),
      Paint()..color = const Color(0xFF1A1D29),
    );
    canvas.drawCircle(Offset(w * 0.5, h * 0.27), w * 0.055, Paint()..color = AppColors.goldBright);
  }

  void _paintZelligeStar(Canvas canvas, Offset c, double r) {
    // 8-pointed Moroccan Khatam star (two overlapping rotated squares)
    final goldPaint = Paint()..color = AppColors.goldBright;
    final tealPaint = Paint()..color = const Color(0xFF56F0EA);
    for (final angle in [0.0, math.pi / 4]) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(angle);
      final side = r * 1.38;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: side, height: side),
          Radius.circular(r * 0.12),
        ),
        goldPaint,
      );
      canvas.restore();
    }
    canvas.drawCircle(c, r * 0.55, Paint()..color = AppColors.zelligeCobaltDeep);
    canvas.drawCircle(c, r * 0.34, tealPaint);
    canvas.drawCircle(c, r * 0.15, Paint()..color = Colors.white);
  }

  void _paintArchShield(Canvas canvas, double w, double h) {
    // Moroccan Horseshoe / Moorish Arch Emblem
    final arch = Path()
      ..moveTo(w * 0.25, h * 0.78)
      ..lineTo(w * 0.25, h * 0.46)
      ..quadraticBezierTo(w * 0.25, h * 0.20, w * 0.5, h * 0.18)
      ..quadraticBezierTo(w * 0.75, h * 0.20, w * 0.75, h * 0.46)
      ..lineTo(w * 0.75, h * 0.78)
      ..close();
    canvas.drawPath(arch, Paint()..color = AppColors.goldBright);

    final inner = Path()
      ..moveTo(w * 0.33, h * 0.74)
      ..lineTo(w * 0.33, h * 0.48)
      ..quadraticBezierTo(w * 0.33, h * 0.30, w * 0.5, h * 0.27)
      ..quadraticBezierTo(w * 0.67, h * 0.30, w * 0.67, h * 0.48)
      ..lineTo(w * 0.67, h * 0.74)
      ..close();
    canvas.drawPath(inner, Paint()..color = const Color(0xFF0A4D33));

    // Glowing lantern dot inside arch
    canvas.drawCircle(Offset(w * 0.5, h * 0.52), w * 0.10, Paint()..color = const Color(0xFFFFF1A8));
  }

  void _paintMoroccanTeapot(Canvas canvas, double w, double h) {
    // Iconic Moroccan Berrad (silver-gold tea pot)
    final potPaint = Paint()..color = const Color(0xFFFFF7E2);
    final trimPaint = Paint()..color = AppColors.goldBright;

    // Base pedestal
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.33, h * 0.72, w * 0.34, h * 0.08),
        Radius.circular(w * 0.04),
      ),
      trimPaint,
    );
    // Body
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.57), width: w * 0.44, height: h * 0.34),
      potPaint,
    );
    // Pointed conical lid
    final lid = Path()
      ..moveTo(w * 0.34, h * 0.43)
      ..lineTo(w * 0.5, h * 0.22)
      ..lineTo(w * 0.66, h * 0.43)
      ..close();
    canvas.drawPath(lid, trimPaint);
    canvas.drawCircle(Offset(w * 0.5, h * 0.21), w * 0.05, potPaint);

    // Curved spout (left) & handle (right)
    final spout = Path()
      ..moveTo(w * 0.30, h * 0.60)
      ..quadraticBezierTo(w * 0.15, h * 0.50, w * 0.19, h * 0.33);
    canvas.drawPath(
      spout,
      Paint()
        ..color = const Color(0xFFFFF7E2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.065
        ..strokeCap = StrokeCap.round,
    );
    final handle = Path()
      ..moveTo(w * 0.70, h * 0.46)
      ..quadraticBezierTo(w * 0.87, h * 0.54, w * 0.70, h * 0.67);
    canvas.drawPath(
      handle,
      Paint()
        ..color = AppColors.goldBright
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.06
        ..strokeCap = StrokeCap.round,
    );
  }

  void _paintAtlasCrown(Canvas canvas, double w, double h) {
    final crown = Path()
      ..moveTo(w * 0.20, h * 0.70)
      ..lineTo(w * 0.18, h * 0.36)
      ..lineTo(w * 0.36, h * 0.50)
      ..lineTo(w * 0.50, h * 0.24)
      ..lineTo(w * 0.64, h * 0.50)
      ..lineTo(w * 0.82, h * 0.36)
      ..lineTo(w * 0.80, h * 0.70)
      ..close();
    canvas.drawPath(crown, Paint()..color = AppColors.goldBright);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.20, h * 0.68, w * 0.60, h * 0.10),
        Radius.circular(w * 0.05),
      ),
      Paint()..color = const Color(0xFFFFF3B0),
    );
    canvas.drawCircle(Offset(w * 0.50, h * 0.55), w * 0.075, Paint()..color = const Color(0xFF28C375));
  }

  void _paintCrescentLantern(Canvas canvas, double w, double h) {
    // Glowing Crescent & Star (Hilal)
    final c = Offset(w * 0.52, h * 0.52);
    final outer = Path()..addOval(Rect.fromCircle(center: c, radius: w * 0.30));
    final cutout = Path()
      ..addOval(Rect.fromCircle(center: Offset(c.dx + w * 0.12, c.dy - h * 0.05), radius: w * 0.25));
    final crescent = Path.combine(PathOperation.difference, outer, cutout);
    canvas.drawPath(crescent, Paint()..color = AppColors.goldBright);

    // Bright star nestled inside crescent
    final starCenter = Offset(w * 0.64, h * 0.44);
    final star = Path();
    for (int i = 0; i < 10; i++) {
      final a = i * math.pi / 5 - math.pi / 2;
      final r = i.isEven ? w * 0.13 : w * 0.055;
      final pt = Offset(starCenter.dx + math.cos(a) * r, starCenter.dy + math.sin(a) * r);
      if (i == 0) {
        star.moveTo(pt.dx, pt.dy);
      } else {
        star.lineTo(pt.dx, pt.dy);
      }
    }
    star.close();
    canvas.drawPath(star, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _MoroccanAvatarArtPainter oldDelegate) =>
      oldDelegate.avatarKey != avatarKey;
}
