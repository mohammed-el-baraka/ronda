import 'package:flutter/material.dart';
import '../services/online_service.dart';
import '../services/profile_service.dart';
import '../models/card_model.dart';
import '../theme/app_theme.dart';
import '../widgets/chunky_widgets.dart';
import '../widgets/playing_card.dart';
import '../widgets/sheets.dart';
import 'game_screen.dart';
import 'room_lobby_screen.dart';

class HomeScreen extends StatefulWidget {
  final ProfileService profileService;
  final OnlineService onlineService;

  const HomeScreen({
    super.key,
    required this.profileService,
    required this.onlineService,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _navigatedToRoom = false;

  @override
  void initState() {
    super.initState();
    widget.onlineService.addListener(_onOnlineChanged);
  }

  @override
  void dispose() {
    widget.onlineService.removeListener(_onOnlineChanged);
    super.dispose();
  }

  void _onOnlineChanged() {
    if (!mounted) return;
    final online = widget.onlineService;

    if (!_navigatedToRoom && online.roomStatus == 'PLAYING') {
      _navigatedToRoom = true;
      Navigator.of(context).popUntil((route) => route.isFirst);
      Navigator.of(context)
          .push(
            MaterialPageRoute(
              builder: (_) => GameScreen.online(
                profileService: widget.profileService,
                onlineService: online,
              ),
            ),
          )
          .then((_) => _navigatedToRoom = false);
    } else if (!_navigatedToRoom && online.roomStatus == 'LOBBY') {
      _navigatedToRoom = true;
      Navigator.of(context)
          .push(
            MaterialPageRoute(
              builder: (_) => RoomLobbyScreen(
                profileService: widget.profileService,
                onlineService: online,
              ),
            ),
          )
          .then((_) => _navigatedToRoom = false);
    }
  }

  void _startSolo() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GameScreen.solo(profileService: widget.profileService),
      ),
    );
  }

  void _startQuickMatch() {
    final online = widget.onlineService;
    if (!online.isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('السيرفر غير متصل — اضبط رابط السيرفر أو العب فردي'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      showServerSheet(context, widget.profileService, online);
      return;
    }

    online.startQuickMatch();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _MatchmakingDialog(onlineService: online),
    );
  }

  Future<void> _createPrivateRoom() async {
    final online = widget.onlineService;
    if (!online.isConnected) {
      showServerSheet(context, widget.profileService, online);
      return;
    }
    final err = await online.createPrivateRoom();
    if (err != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), behavior: SnackBarBehavior.floating),
      );
    }
  }

  void _openJoinRoom() {
    final online = widget.onlineService;
    if (!online.isConnected) {
      showServerSheet(context, widget.profileService, online);
      return;
    }
    showJoinRoomSheet(
      context,
      onJoin: (code) => online.joinPrivateRoom(code),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.profileService, widget.onlineService]),
      builder: (context, _) {
        final profile = widget.profileService.profile;
        final online = widget.onlineService;

        return Scaffold(
          body: SkyBackdrop(
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. Sunny Tabletop Brand Header
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                gradient: AppGradients.goldPill,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.white, width: 2),
                                boxShadow: AppShadows.softLift(blur: 10, y: 4),
                              ),
                              child: const Icon(
                                Icons.auto_awesome_mosaic_rounded,
                                color: Color(0xFF2B1903),
                                size: 23,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'الروندا',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                      height: 1.05,
                                      shadows: [
                                        Shadow(
                                          color: const Color(0xFF0A395B).withValues(alpha: 0.45),
                                          offset: const Offset(0, 2.5),
                                          blurRadius: 4,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    'MOROCCAN RONDA',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.2,
                                      color: Colors.white.withValues(alpha: 0.90),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Online status pill
                            GestureDetector(
                              onTap: () => showServerSheet(
                                context,
                                widget.profileService,
                                online,
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(99),
                                  border: Border.all(color: Colors.white, width: 1.6),
                                  boxShadow: [
                                    const BoxShadow(
                                      color: AppColors.borderDepth,
                                      offset: Offset(0, 3),
                                    ),
                                    BoxShadow(
                                      color: const Color(0xFF0A395B).withValues(alpha: 0.22),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: online.isConnected
                                            ? AppColors.success
                                            : AppColors.inkMuted,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      online.isConnected ? '${online.onlinePlayers}' : 'أوفلاين',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ChunkyIconButton(
                              icon: Icons.help_outline_rounded,
                              tooltip: 'القواعد',
                              size: 40,
                              onPressed: () => showSimpleRulesSheet(context),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // 2. Hero Mini Tabletop Card Showcase
                        SizedBox(
                          height: 126,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Stylized floating mini tabletop disc underneath cards
                              Positioned(
                                bottom: 4,
                                child: Container(
                                  width: 214,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    gradient: AppGradients.oasisFelt,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: AppColors.rimTop, width: 4),
                                    boxShadow: [
                                      const BoxShadow(
                                        color: AppColors.rimDepth,
                                        offset: Offset(0, 5),
                                      ),
                                      BoxShadow(
                                        color: AppColors.rimShadow.withValues(alpha: 0.35),
                                        blurRadius: 14,
                                        offset: const Offset(0, 9),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Transform.translate(
                                offset: const Offset(48, 4),
                                child: Transform.rotate(
                                  angle: 0.24,
                                  child: const PlayingCardWidget(
                                    faceDown: true,
                                    width: 62,
                                    height: 92,
                                  ),
                                ),
                              ),
                              Transform.translate(
                                offset: const Offset(-48, 4),
                                child: Transform.rotate(
                                  angle: -0.24,
                                  child: const PlayingCardWidget(
                                    card: RondaCard(id: 'copas_7', suit: 'copas', rank: 7),
                                    width: 62,
                                    height: 92,
                                  ),
                                ),
                              ),
                              const Positioned(
                                top: 2,
                                child: PlayingCardWidget(
                                  card: RondaCard(id: 'oros_12', suit: 'oros', rank: 12),
                                  width: 68,
                                  height: 100,
                                  isHighlighted: true,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 14),

                        // 3. Tactile Player Profile Card (tap to edit avatar & name)
                        GestureDetector(
                          onTap: () => showProfileSheet(context, widget.profileService),
                          child: ChunkySurface(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                            radius: 20,
                            depth: 4,
                            color: AppColors.bgCream,
                            child: Row(
                              children: [
                                MoroccanAvatarBadge(
                                  avatarKey: profile.avatar,
                                  size: 44,
                                  isAlly: true,
                                  showNameTag: false,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        profile.name,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.ink,
                                        ),
                                      ),
                                      Text(
                                        '${profile.rankTitle} · ${profile.wins} فوز',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.inkSoft,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                                  decoration: BoxDecoration(
                                    gradient: AppGradients.goldPill,
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(color: Colors.white, width: 1.5),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.emoji_events_rounded,
                                        size: 16,
                                        color: Color(0xFF332004),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${profile.trophies}',
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF332004),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 14),

                        // 4. Primary Card: Solo Offline Tabletop Play
                        ChunkySurface(
                          padding: const EdgeInsets.all(18),
                          radius: 24,
                          depth: 5.5,
                          color: AppColors.emerald,
                          depthColor: AppColors.emeraldDepth,
                          borderColor: const Color(0xFF5DE39C),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.20),
                                      borderRadius: BorderRadius.circular(99),
                                      border: Border.all(
                                        color: AppColors.goldBright.withValues(alpha: 0.5),
                                      ),
                                    ),
                                    child: const Text(
                                      'أوفلاين · فوري',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.goldBright,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 9),
                              const Text(
                                'لعب فردي ضد البوتات',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'ماتش سريع 2 ضد 2 حتى 41 نقطة — بلا أنترنت وبقواعد مبسّطة.',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.88),
                                ),
                              ),
                              const SizedBox(height: 14),
                              ChunkyButton(
                                label: 'ابدأ اللعب الآن',
                                icon: Icons.play_arrow_rounded,
                                style: ChunkyButtonStyle.gold,
                                onPressed: _startSolo,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 13),

                        // 5. Online Random Matchmaking
                        ChunkySurface(
                          padding: const EdgeInsets.all(17),
                          radius: 22,
                          depth: 4.5,
                          color: AppColors.bgCream,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'لعب أونلاين عشوائي',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 17.5,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppColors.goldSoft,
                                      borderRadius: BorderRadius.circular(99),
                                      border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
                                    ),
                                    child: const Text(
                                      '+30 كأس',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.goldDepth,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'تلاقى مع لاعبين عشوائيين عبر الأنترنت واجمع الكؤوس.',
                                style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 13),
                              ChunkyButton(
                                label: 'ابحث عن ماتش أونلاين',
                                icon: Icons.public_rounded,
                                style: ChunkyButtonStyle.azure,
                                height: 48,
                                onPressed: _startQuickMatch,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 13),

                        // 6. Play With Friends (Create / Join Private Room)
                        ChunkySurface(
                          padding: const EdgeInsets.all(17),
                          radius: 22,
                          depth: 4.5,
                          color: AppColors.bgCream,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'طابلة مع صحابك',
                                style: TextStyle(
                                  fontSize: 17.5,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 3),
                              const Text(
                                'افتح طابلة برمز وشاركو مع صحابك ف أي مدينة.',
                                style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 13),
                              Row(
                                children: [
                                  Expanded(
                                    child: ChunkyButton(
                                      label: 'إنشاء طابلة',
                                      icon: Icons.add_rounded,
                                      style: ChunkyButtonStyle.emerald,
                                      height: 46,
                                      fontSize: 14,
                                      onPressed: _createPrivateRoom,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: ChunkyButton(
                                      label: 'دخول برمز',
                                      icon: Icons.key_rounded,
                                      style: ChunkyButtonStyle.cream,
                                      height: 46,
                                      fontSize: 14,
                                      onPressed: _openJoinRoom,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MatchmakingDialog extends StatelessWidget {
  final OnlineService onlineService;
  const _MatchmakingDialog({required this.onlineService});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: onlineService,
      builder: (context, _) {
        final found = onlineService.mmPlayersFound;
        return Dialog(
          backgroundColor: Colors.transparent,
          child: ChunkySurface(
            padding: const EdgeInsets.all(22),
            radius: 26,
            depth: 6,
            color: AppColors.bgCream,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: CircularProgressIndicator(
                      strokeWidth: 4,
                      color: AppColors.emerald,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'جاري البحث عن لاعبين...',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.ink),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    final filled = i < found;
                    return Container(
                      width: 40,
                      height: 40,
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        gradient: filled
                            ? const LinearGradient(colors: [AppColors.emeraldLight, AppColors.emerald])
                            : null,
                        color: filled ? null : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: filled ? AppColors.emeraldDepth : AppColors.borderDepth,
                          width: 1.6,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: filled ? Colors.white : AppColors.inkMuted,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 10),
                Text(
                  '$found / 4 لاعبين · ${onlineService.mmElapsedSec} ثانية',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.inkSoft),
                ),
                const SizedBox(height: 16),
                ChunkyButton(
                  label: 'لعب دابا (كمّل بالبوتات)',
                  style: ChunkyButtonStyle.gold,
                  height: 46,
                  onPressed: () => onlineService.fillMatchmakingWithBots(),
                ),
                const SizedBox(height: 8),
                ChunkyButton(
                  label: 'إلغاء البحث',
                  style: ChunkyButtonStyle.cream,
                  height: 44,
                  onPressed: () {
                    onlineService.cancelQuickMatch();
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
