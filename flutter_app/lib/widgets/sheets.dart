import 'package:flutter/material.dart';
import '../models/card_model.dart';
import '../services/online_service.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import 'chunky_widgets.dart';

/// Ultra-simple 4-rule quick guide styled with chunky Moroccan tabletop panels.
void showSimpleRulesSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.bgCream,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => const _SimpleRulesSheet(),
  );
}

class _SimpleRulesSheet extends StatelessWidget {
  const _SimpleRulesSheet();

  @override
  Widget build(BuildContext context) {
    const items = [
      (
        icon: Icons.layers_rounded,
        color: AppColors.emerald,
        bg: AppColors.emeraldSoft,
        title: '1. كول الكارطة (Match & Sequence)',
        desc: 'حط ورقة بنفس الرقم لي ف الطابلة باش تاكلها، وتاكل حتى الأرقام لي تابعينها (مثلاً 5 تاكل 5 و 6 و 7).',
      ),
      (
        icon: Icons.auto_awesome_rounded,
        color: AppColors.gold,
        bg: AppColors.goldSoft,
        title: '2. روندا (+1) وترينغا (+5)',
        desc: 'جوج أوراق بحال بحال ف يدك = روندا (+1 نقطة). ثلاثة بحال بحال = ترينغا (+5 نقط) تلقائياً.',
      ),
      (
        icon: Icons.bolt_rounded,
        color: AppColors.terracotta,
        bg: Color(0xFFFFEAE4),
        title: '3. ضربة (+1) وميسة (+1)',
        desc: 'ضربتي الورقة لي عاد تحطات قبلك = +1. مسحتي الطابلة كاملة = ميسة (+1).',
      ),
      (
        icon: Icons.emoji_events_rounded,
        color: AppColors.azure,
        bg: AppColors.azureSoft,
        title: '4. الهدف 41 نقطة',
        desc: 'ف نهاية اليد، كل ورقة زايدة على 20 كتعطي نقطة. أول فرقة كتوصل لـ 41 نقطة كتربح!',
      ),
    ];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SheetHandle(),
            const SizedBox(height: 14),
            const Text(
              'القواعد ف 4 سطور',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: AppColors.ink),
            ),
            const SizedBox(height: 3),
            const Text(
              'بسيطة وسريعة — 40 ورقة، 2 ضد 2',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.inkSoft),
            ),
            const SizedBox(height: 14),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ChunkySurface(
                  padding: const EdgeInsets.all(13),
                  radius: 18,
                  depth: 3,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: item.bg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: item.color.withValues(alpha: 0.3)),
                        ),
                        child: Icon(item.icon, size: 21, color: item.color),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.desc,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.inkSoft,
                                height: 1.48,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            ChunkyButton(
              label: 'فهمت، يالله نلعبو',
              style: ChunkyButtonStyle.emerald,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// Clean In-Game Settings & Match Info Sheet opened from bottom-left gear button.
void showGameSettingsSheet(
  BuildContext context, {
  required ProfileService profileService,
  required int myScore,
  required int oppScore,
  required int myCollected,
  required int oppCollected,
  required VoidCallback onRules,
  required VoidCallback onLeave,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.bgCream,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => AnimatedBuilder(
      animation: profileService,
      builder: (ctx, _) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SheetHandle(),
              const SizedBox(height: 14),
              const Text(
                'إعدادات الطابلة',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.ink),
              ),
              const SizedBox(height: 12),
              // Live match summary cards
              Row(
                children: [
                  Expanded(
                    child: ChunkySurface(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      radius: 16,
                      depth: 3,
                      color: AppColors.emeraldSoft,
                      borderColor: AppColors.emerald.withValues(alpha: 0.35),
                      child: Column(
                        children: [
                          const Text(
                            'فرقتك',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.emerald),
                          ),
                          Text(
                            '$myScore / 41',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.ink),
                          ),
                          Text(
                            'أوراق مجمّعة: $myCollected',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.inkSoft),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ChunkySurface(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      radius: 16,
                      depth: 3,
                      color: AppColors.azureSoft,
                      borderColor: AppColors.azure.withValues(alpha: 0.35),
                      child: Column(
                        children: [
                          const Text(
                            'الخصم',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.azure),
                          ),
                          Text(
                            '$oppScore / 41',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.ink),
                          ),
                          Text(
                            'أوراق مجمّعة: $oppCollected',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.inkSoft),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Sound toggle tile
              ChunkySurface(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                radius: 16,
                depth: 3,
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.goldSoft,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        profileService.soundEnabled
                            ? Icons.volume_up_rounded
                            : Icons.volume_off_rounded,
                        color: AppColors.gold,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'الأصوات والاهتزاز',
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                    Switch.adaptive(
                      value: profileService.soundEnabled,
                      activeTrackColor: AppColors.emerald,
                      onChanged: (_) => profileService.toggleSound(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ChunkyButton(
                label: 'قواعد الروندا (4 سطور)',
                icon: Icons.menu_book_rounded,
                style: ChunkyButtonStyle.gold,
                onPressed: () {
                  Navigator.pop(ctx);
                  onRules();
                },
              ),
              const SizedBox(height: 10),
              ChunkyButton(
                label: 'مغادرة الطابلة',
                icon: Icons.exit_to_app_rounded,
                style: ChunkyButtonStyle.danger,
                onPressed: () {
                  Navigator.pop(ctx);
                  onLeave();
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Clean Profile Editor Sheet with illustrated Moroccan avatar previews.
void showProfileSheet(BuildContext context, ProfileService profileService) {
  final controller = TextEditingController(text: profileService.profile.name);
  String selectedAvatar = profileService.profile.avatar;

  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.bgCream,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SheetHandle(),
            const SizedBox(height: 14),
            const Text('ملف اللاعب', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              maxLength: 16,
              decoration: const InputDecoration(
                labelText: 'اسمك',
                counterText: '',
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'اختار الرمز المغربي',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.inkSoft),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: AvatarOption.all.map((opt) {
                final active = selectedAvatar == opt.key;
                return GestureDetector(
                  onTap: () => setState(() => selectedAvatar = opt.key),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MoroccanAvatarBadge(
                        avatarKey: opt.key,
                        size: 52,
                        isTurn: active,
                        isAlly: true,
                        showNameTag: false,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        opt.label,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: active ? FontWeight.w900 : FontWeight.w700,
                          color: active ? AppColors.emerald : AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            ChunkyButton(
              label: 'حفظ الملف',
              style: ChunkyButtonStyle.emerald,
              onPressed: () {
                profileService.updateProfile(
                  name: controller.text,
                  avatar: selectedAvatar,
                );
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    ),
  );
}

/// Join Private Room by 4-letter Code.
void showJoinRoomSheet(
  BuildContext context, {
  required Future<String?> Function(String code) onJoin,
}) {
  final controller = TextEditingController();
  String? errorText;
  bool loading = false;

  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.bgCream,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SheetHandle(),
            const SizedBox(height: 14),
            const Text('الدخول لطابلة برمز', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              textAlign: TextAlign.center,
              textCapitalization: TextCapitalization.characters,
              maxLength: 6,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 6),
              decoration: InputDecoration(
                hintText: 'ABCD',
                counterText: '',
                errorText: errorText,
              ),
            ),
            const SizedBox(height: 14),
            ChunkyButton(
              label: loading ? 'جاري الانضمام...' : 'انضمام للطابلة',
              style: ChunkyButtonStyle.azure,
              onPressed: loading
                  ? null
                  : () async {
                      final code = controller.text.trim().toUpperCase();
                      if (code.isEmpty) {
                        setState(() => errorText = 'أدخل رمز الغرفة');
                        return;
                      }
                      setState(() {
                        loading = true;
                        errorText = null;
                      });
                      final err = await onJoin(code);
                      if (!ctx.mounted) return;
                      if (err != null) {
                        setState(() {
                          loading = false;
                          errorText = err;
                        });
                      } else {
                        Navigator.pop(ctx);
                      }
                    },
            ),
          ],
        ),
      ),
    ),
  );
}

/// Server Connection Settings Sheet.
void showServerSheet(
  BuildContext context,
  ProfileService profileService,
  OnlineService onlineService,
) {
  final controller = TextEditingController(text: profileService.customServerUrl);

  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.bgCream,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetHandle(),
          const SizedBox(height: 14),
          const Text('حالة السيرفر أونلاين', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          ChunkySurface(
            padding: const EdgeInsets.all(14),
            radius: 16,
            depth: 3,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  onlineService.isConnected
                      ? 'متصل (${onlineService.onlinePlayers} لاعب)'
                      : 'غير متصل حالياً',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: onlineService.isConnected ? AppColors.success : AppColors.danger,
                  ),
                ),
                const Text('أونلاين', style: TextStyle(fontSize: 12, color: AppColors.inkSoft)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: controller,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
              labelText: 'رابط السيرفر (اختياري)',
              hintText: 'https://your-server.up.railway.app',
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: ChunkyButton(
                  label: 'حفظ واتصال',
                  style: ChunkyButtonStyle.emerald,
                  onPressed: () async {
                    await profileService.setCustomServer(controller.text);
                    if (controller.text.trim().isEmpty) {
                      await profileService.discoverRemoteServer();
                    }
                    onlineService.connect();
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ChunkyButton(
                  label: 'افتراضي',
                  style: ChunkyButtonStyle.cream,
                  onPressed: () async {
                    await profileService.setCustomServer('');
                    await profileService.discoverRemoteServer();
                    onlineService.connect();
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _SheetHandle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 44,
        height: 5,
        decoration: BoxDecoration(
          color: AppColors.borderDepth,
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    );
  }
}
