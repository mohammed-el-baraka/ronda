import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/online_service.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/chunky_widgets.dart';
import 'game_screen.dart';

class RoomLobbyScreen extends StatefulWidget {
  final ProfileService profileService;
  final OnlineService onlineService;

  const RoomLobbyScreen({
    super.key,
    required this.profileService,
    required this.onlineService,
  });

  @override
  State<RoomLobbyScreen> createState() => _RoomLobbyScreenState();
}

class _RoomLobbyScreenState extends State<RoomLobbyScreen> {
  bool _pushedGame = false;

  @override
  void initState() {
    super.initState();
    widget.onlineService.addListener(_onState);
  }

  @override
  void dispose() {
    widget.onlineService.removeListener(_onState);
    super.dispose();
  }

  void _onState() {
    if (!mounted) return;
    if (!_pushedGame && widget.onlineService.roomStatus == 'PLAYING') {
      _pushedGame = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => GameScreen.online(
            profileService: widget.profileService,
            onlineService: widget.onlineService,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.onlineService,
      builder: (context, _) {
        final online = widget.onlineService;
        final code = online.roomCode ?? '----';
        final seats = online.lobbySeats;
        final allFilled = seats.length == 4 && seats.every((s) => s['player'] != null);

        return Scaffold(
          body: SkyBackdrop(
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Header bar
                        Row(
                          children: [
                            ChunkyIconButton(
                              icon: Icons.arrow_back_rounded,
                              size: 42,
                              onPressed: () {
                                online.leaveRoom();
                                Navigator.pop(context);
                              },
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'غرفة الانتظار',
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                shadows: [
                                  Shadow(
                                    color: const Color(0xFF0A395B).withValues(alpha: 0.4),
                                    offset: const Offset(0, 2),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Big tappable Room Code Card
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: code));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('تم نسخ رمز الطابلة'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          child: ChunkySurface(
                            padding: const EdgeInsets.all(18),
                            radius: 22,
                            depth: 5,
                            color: AppColors.bgCream,
                            child: Column(
                              children: [
                                const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.copy_rounded, size: 15, color: AppColors.inkSoft),
                                    SizedBox(width: 5),
                                    Text(
                                      'رمز الطابلة (اضغط للنسخ)',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.inkSoft,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  code,
                                  style: const TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 8,
                                    color: AppColors.emerald,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // 4 Moroccan Tabletop Seats
                        Expanded(
                          child: GridView.builder(
                            itemCount: seats.length,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 1.08,
                            ),
                            itemBuilder: (_, idx) {
                              final slot = seats[idx];
                              final player = slot['player'] as Map?;
                              final team = (slot['team'] as num?)?.toInt() ?? (idx % 2);
                              final isMe = online.mySeat == idx;
                              final teamColor = team == 0 ? AppColors.emerald : AppColors.azure;

                              return ChunkySurface(
                                padding: const EdgeInsets.all(12),
                                radius: 20,
                                depth: 4,
                                color: AppColors.bgCream,
                                borderColor: teamColor.withValues(alpha: 0.45),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (player != null)
                                      MoroccanAvatarBadge(
                                        avatarKey: player['avatar']?.toString() ?? 'tarboosh',
                                        size: 46,
                                        isTurn: isMe,
                                        isAlly: team == 0,
                                        showNameTag: false,
                                      )
                                    else
                                      Container(
                                        width: 52,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(
                                            color: AppColors.borderDepth,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.person_add_alt_1_rounded,
                                          color: teamColor,
                                          size: 26,
                                        ),
                                      ),
                                    const SizedBox(height: 8),
                                    Text(
                                      player != null
                                          ? '${player['name']}${isMe ? ' (أنت)' : ''}'
                                          : 'مقعد فارغ',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13.5,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: team == 0 ? AppColors.emeraldSoft : AppColors.azureSoft,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Text(
                                        team == 0 ? 'فرقة 1' : 'فرقة 2',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w900,
                                          color: teamColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),

                        if (online.isHost) ...[
                          ChunkyButton(
                            label: 'تعمير المقاعد بالبوتات',
                            icon: Icons.smart_toy_rounded,
                            style: ChunkyButtonStyle.cream,
                            height: 48,
                            onPressed: () => online.fillRoomBots(),
                          ),
                          const SizedBox(height: 10),
                          ChunkyButton(
                            label: 'بدء اللعبة',
                            icon: Icons.play_arrow_rounded,
                            style: ChunkyButtonStyle.gold,
                            onPressed: allFilled ? () => online.startRoomGame() : null,
                          ),
                        ] else
                          ChunkySurface(
                            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                            radius: 18,
                            depth: 3,
                            color: AppColors.bgCream,
                            child: const Text(
                              'ف انتظار المضيف يبدأ اللعبة...',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.inkSoft,
                                fontWeight: FontWeight.w800,
                              ),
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
