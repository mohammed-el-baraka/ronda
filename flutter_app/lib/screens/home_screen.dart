import 'package:flutter/material.dart';
import '../models/card_model.dart';
import '../services/online_service.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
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
      // Close matchmaking dialog if open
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
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Minimal Top Bar
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: AppColors.emerald,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.auto_awesome_mosaic_rounded,
                              color: AppColors.goldBright,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'الروندا',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                  height: 1.1,
                                ),
                              ),
                              Text(
                                'MOROCCAN RONDA',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.2,
                                  color: AppColors.inkMuted,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          // Online status pill
                          InkWell(
                            borderRadius: BorderRadius.circular(99),
                            onTap: () => showServerSheet(
                              context,
                              widget.profileService,
                              online,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(color: AppColors.border),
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
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.inkSoft,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Simple 4-rule button
                          IconButton(
                            onPressed: () => showSimpleRulesSheet(context),
                            tooltip: 'القواعد',
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.surface,
                              side: const BorderSide(color: AppColors.border),
                            ),
                            icon: const Icon(Icons.help_outline_rounded, size: 20),
                          ),
                        ],
                      ),

                      const SizedBox(height: 22),

                      // 2. Clean Hero Card Artwork
                      SizedBox(
                        height: 110,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Transform.translate(
                              offset: const Offset(36, 8),
                              child: Transform.rotate(
                                angle: 0.22,
                                child: const PlayingCardWidget(
                                  card: RondaCard(id: 'espadas_1', suit: 'espadas', rank: 1),
                                  width: 60,
                                  height: 92,
                                ),
                              ),
                            ),
                            Transform.translate(
                              offset: const Offset(-36, 8),
                              child: Transform.rotate(
                                angle: -0.22,
                                child: const PlayingCardWidget(
                                  card: RondaCard(id: 'copas_7', suit: 'copas', rank: 7),
                                  width: 60,
                                  height: 92,
                                ),
                              ),
                            ),
                            const PlayingCardWidget(
                              card: RondaCard(id: 'oros_12', suit: 'oros', rank: 12),
                              width: 64,
                              height: 98,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // 3. Compact Player Profile Chip (tap to edit)
                      InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => showProfileSheet(context, widget.profileService),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: AppColors.emeraldSoft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  AvatarOption.iconFor(profile.avatar),
                                  color: AppColors.emerald,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      profile.name,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      '${profile.rankTitle} · ${profile.wins} فوز',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.inkSoft,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppColors.goldSoft,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.emoji_events_rounded,
                                      size: 15,
                                      color: AppColors.gold,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${profile.trophies}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.gold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // 4. Primary Card: Solo Offline Play
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.emerald,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.emerald.withValues(alpha: 0.22),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: const Text(
                                    'أوفلاين · فوري',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.goldBright,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'لعب فردي ضد البوتات',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'ماتش سريع 2 ضد 2 حتى 41 نقطة — بلا أنترنت وبقواعد مبسّطة.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.white.withValues(alpha: 0.78),
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _startSolo,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.goldBright,
                                foregroundColor: const Color(0xFF1A1408),
                              ),
                              child: const Text('ابدأ اللعب الآن'),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      // 5. Online Random Matchmaking (Clash Royale style)
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'لعب أونلاين عشوائي',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.goldSoft,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: const Text(
                                    '+30 كأس',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.gold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'تلاقى مع لاعبين عشوائيين عبر الأنترنت واجمع الكؤوس.',
                              style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
                            ),
                            const SizedBox(height: 14),
                            ElevatedButton.icon(
                              onPressed: _startQuickMatch,
                              icon: const Icon(Icons.public_rounded, size: 19),
                              label: const Text('ابحث عن ماتش أونلاين'),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      // 6. Play With Friends (Create / Join Private Room)
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'طابلة مع صحابك',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'افتح طابلة برمز وشاركو مع صحابك ف أي مدينة.',
                              style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _createPrivateRoom,
                                    icon: const Icon(Icons.add_rounded, size: 19),
                                    label: const Text('إنشاء طابلة'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _openJoinRoom,
                                    icon: const Icon(Icons.key_rounded, size: 18),
                                    label: const Text('دخول برمز'),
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
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 44,
                  height: 44,
                  child: CircularProgressIndicator(
                    strokeWidth: 3.5,
                    color: AppColors.emerald,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'جاري البحث عن لاعبين...',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    final filled = i < found;
                    return Container(
                      width: 38,
                      height: 38,
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        color: filled ? AppColors.emerald : AppColors.bgCream,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: filled ? AppColors.emerald : AppColors.border,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: filled ? Colors.white : AppColors.inkMuted,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 10),
                Text(
                  '$found / 4 لاعبين · ${onlineService.mmElapsedSec} ثانية',
                  style: const TextStyle(fontSize: 13, color: AppColors.inkSoft),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: () => onlineService.fillMatchmakingWithBots(),
                  child: const Text('لعب دابا (كمّل بالبوتات)'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    onlineService.cancelQuickMatch();
                    Navigator.pop(context);
                  },
                  child: const Text('إلغاء البحث'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
