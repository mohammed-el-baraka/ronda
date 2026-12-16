import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'services/online_service.dart';
import 'services/profile_service.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MoroccanRondaApp());
}

class MoroccanRondaApp extends StatefulWidget {
  const MoroccanRondaApp({super.key});

  @override
  State<MoroccanRondaApp> createState() => _MoroccanRondaAppState();
}

class _MoroccanRondaAppState extends State<MoroccanRondaApp> {
  final ProfileService _profileService = ProfileService();
  late final OnlineService _onlineService;

  @override
  void initState() {
    super.initState();
    _onlineService = OnlineService(_profileService);
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _profileService.init();
    _onlineService.connect();
  }

  @override
  void dispose() {
    _onlineService.dispose();
    _profileService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'الروندا المغربية',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: HomeScreen(
        profileService: _profileService,
        onlineService: _onlineService,
      ),
    );
  }
}
