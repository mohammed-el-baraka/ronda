import 'package:flutter/material.dart';
import '../models/card_model.dart';
import '../services/online_service.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';

/// Ultra-simple 4-rule quick guide (readable in 5 seconds!)
void showSimpleRulesSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
        title: '1. كول الكارطة (Match & Sequence)',
        desc: 'حط ورقة بنفس الرقم لي ف الطابلة باش تاكلها، وتاكل حتى الأرقام لي تابعينها (مثلاً 5 تاكل 5 و 6 و 7).',
      ),
      (
        icon: Icons.auto_awesome_rounded,
        title: '2. روندا (+1) وترينغا (+5)',
        desc: 'جوج أوراق بحال بحال ف يدك = روندا (+1 نقطة). ثلاثة بحال بحال = ترينغا (+5 نقط) تلقائياً.',
      ),
      (
        icon: Icons.bolt_rounded,
        title: '3. ضربة (+1) وميسة (+1)',
        desc: 'ضربتي الورقة لي عاد تحطات قبلك = +1. مسحتي الطابلة كاملة = ميسة (+1).',
      ),
      (
        icon: Icons.emoji_events_rounded,
        title: '4. الهدف 41 نقطة',
        desc: 'ف نهاية اليد، كل ورقة زايدة على 20 كتعطي نقطة. أول فرقة كتوصل لـ 41 نقطة كتربح!',
      ),
    ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'القواعد ف 4 سطور',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              'بسيطة وسريعة — 40 ورقة، 2 ضد 2',
              style: TextStyle(fontSize: 13, color: AppColors.inkSoft),
            ),
            const SizedBox(height: 16),
            ...items.map(
              (item) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.bgCream,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.emeraldSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(item.icon, size: 19, color: AppColors.emerald),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.desc,
                            style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('فهمت، يالله نلعبو'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Clean Profile Editor Sheet
void showProfileSheet(BuildContext context, ProfileService profileService) {
  final controller = TextEditingController(text: profileService.profile.name);
  String selectedAvatar = profileService.profile.avatar;

  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('ملف اللاعب', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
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
            const Text('اختار الرمز', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.inkSoft)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: AvatarOption.all.map((opt) {
                final active = selectedAvatar == opt.key;
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => selectedAvatar = opt.key),
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: active ? AppColors.emerald : AppColors.bgCream,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: active ? AppColors.emerald : AppColors.border,
                      ),
                    ),
                    child: Icon(
                      opt.icon,
                      color: active ? Colors.white : AppColors.inkSoft,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                profileService.updateProfile(
                  name: controller.text,
                  avatar: selectedAvatar,
                );
                Navigator.pop(ctx);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Join Private Room by 4-letter Code
void showJoinRoomSheet(
  BuildContext context, {
  required Future<String?> Function(String code) onJoin,
}) {
  final controller = TextEditingController();
  String? errorText;
  bool loading = false;

  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('الدخول لطابلة برمز', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              textAlign: TextAlign.center,
              textCapitalization: TextCapitalization.characters,
              maxLength: 6,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 6),
              decoration: InputDecoration(
                hintText: 'ABCD',
                counterText: '',
                errorText: errorText,
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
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
              child: Text(loading ? 'جاري الانضمام...' : 'انضمام'),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Server Connection Settings Sheet
void showServerSheet(
  BuildContext context,
  ProfileService profileService,
  OnlineService onlineService,
) {
  final controller = TextEditingController(text: profileService.customServerUrl);

  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('حالة السيرفر أونلاين', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.bgCream,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  onlineService.isConnected
                      ? 'متصل (${onlineService.onlinePlayers} لاعب)'
                      : 'غير متصل حالياً',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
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
                child: ElevatedButton(
                  onPressed: () async {
                    await profileService.setCustomServer(controller.text);
                    if (controller.text.trim().isEmpty) {
                      await profileService.discoverRemoteServer();
                    }
                    onlineService.connect();
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('حفظ واتصال'),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: () async {
                  await profileService.setCustomServer('');
                  await profileService.discoverRemoteServer();
                  onlineService.connect();
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('افتراضي'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
