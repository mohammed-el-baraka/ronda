import 'package:flutter/material.dart';
import '../models/card_model.dart';
import '../theme/app_theme.dart';

class PlayingCardWidget extends StatelessWidget {
  final RondaCard? card;
  final bool faceDown;
  final double width;
  final double height;
  final bool isHighlighted;
  final bool isPlayable;
  final VoidCallback? onTap;

  const PlayingCardWidget({
    super.key,
    this.card,
    this.faceDown = false,
    this.width = 74,
    this.height = 114,
    this.isHighlighted = false,
    this.isPlayable = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(width * 0.12);

    final cardBox = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      width: width,
      height: height,
      transform: Matrix4.translationValues(0, isHighlighted ? -8 : 0, 0),
      decoration: BoxDecoration(
        color: faceDown ? const Color(0xFF0E1F3D) : Colors.white,
        borderRadius: radius,
        border: Border.all(
          color: isHighlighted
              ? AppColors.goldBright
              : faceDown
                  ? AppColors.goldBright.withValues(alpha: 0.45)
                  : Colors.white.withValues(alpha: 0.85),
          width: isHighlighted ? 2.6 : 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: isHighlighted
                ? AppColors.goldBright.withValues(alpha: 0.45)
                : Colors.black.withValues(alpha: 0.32),
            blurRadius: isHighlighted ? 16 : 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(width * 0.11),
        child: Image.asset(
          faceDown || card == null ? 'assets/cards/card_back.png' : card!.assetPath,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );

    if (!isPlayable || onTap == null) return cardBox;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: cardBox,
      ),
    );
  }
}
