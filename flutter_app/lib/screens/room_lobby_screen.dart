import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/card_model.dart';
import '../services/online_service.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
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
          appBar: AppBar(
            title: const Text('غرفة الانتظار', style: TextStyle(fontWeight: FontWeight.w800)),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () {
                online.leaveRoom();
                Navigator.pop(context);
              },
            ),
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Big tappable Room Code Card
                      InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: code));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('تم نسخ رمز الطابلة'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            children: [
                              const Text(
                                'رمز الطابلة (اضغط للنسخ)',
                                style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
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

                      const SizedBox(height: 18),

                      // 4 Seats
                      Expanded(
                        child: GridView.builder(
                          itemCount: seats.length,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 1.25,
                          ),
                          itemBuilder: (_, idx) {
                            final slot = seats[idx];
                            final player = slot['player'] as Map?;
                            final team = (slot['team'] as num?)?.toInt() ?? (idx % 2);
                            final isMe = online.mySeat == idx;

                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: team == 0
                                      ? AppColors.emerald.withValues(alpha: 0.45)
                                      : AppColors.gold.withValues(alpha: 0.5),
                                  width: 1.5,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    player != null
                                        ? AvatarOption.iconFor(player['avatar']?.toString() ?? 'tarboosh')
                                        : Icons.person_add_alt_1_rounded,
                                    color: team == 0 ? AppColors.emerald : AppColors.gold,
                                    size: 26,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    player != null
                                        ? '${player['name']}${isMe ? ' (أنت)' : ''}'
                                        : 'مقعد فارغ',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    team == 0 ? 'فرقة 1' : 'فرقة 2',
                                    style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),

                      if (online.isHost) ...[
                        OutlinedButton(
                          onPressed: () => online.fillRoomBots(),
                          child: const Text('تعمير المقاعد بالبوتات'),
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: allFilled ? () => online.startRoomGame() : null,
                          child: const Text('بدء اللعبة'),
                        ),
                      ] else
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Text(
                            'ف انتظار المضيف يبدأ اللعبة...',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.inkSoft, fontWeight: FontWeight.w700),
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
