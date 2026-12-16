import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/card_model.dart';

class ProfileService extends ChangeNotifier {
  static const String remoteConfigUrl =
      'https://mohammed-el-baraka.github.io/ronda/server-url.json';

  PlayerProfile profile = PlayerProfile(
    playerId: 'p_init',
    name: 'الرايس',
    avatar: 'tarboosh',
  );

  String customServerUrl = '';
  String discoveredServerUrl = '';
  bool soundEnabled = true;

  String get activeServerUrl {
    if (customServerUrl.trim().isNotEmpty) {
      return customServerUrl.trim().replaceAll(RegExp(r'/+$'), '');
    }
    return discoveredServerUrl.trim().replaceAll(RegExp(r'/+$'), '');
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString('ronda_player_id');
    if (id == null || id.isEmpty) {
      id = 'p_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(9999)}';
      await prefs.setString('ronda_player_id', id);
    }

    profile = PlayerProfile(
      playerId: id,
      name: prefs.getString('ronda_player_name') ?? 'الرايس',
      avatar: prefs.getString('ronda_player_avatar') ?? 'tarboosh',
      trophies: prefs.getInt('ronda_trophies') ?? 0,
      wins: prefs.getInt('ronda_wins') ?? 0,
    );

    customServerUrl = prefs.getString('ronda_custom_server') ?? '';
    soundEnabled = prefs.getBool('ronda_sound') ?? true;
    notifyListeners();

    await discoverRemoteServer();
  }

  Future<String> discoverRemoteServer() async {
    if (customServerUrl.trim().isNotEmpty) return activeServerUrl;
    try {
      final uri = Uri.parse('$remoteConfigUrl?t=${DateTime.now().millisecondsSinceEpoch}');
      final res = await http.get(uri).timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final url = (json['serverUrl'] ?? '').toString().trim();
        if (url.isNotEmpty) {
          discoveredServerUrl = url;
          notifyListeners();
          return activeServerUrl;
        }
      }
    } catch (_) {}
    return activeServerUrl;
  }

  Future<void> updateProfile({String? name, String? avatar}) async {
    if (name != null && name.trim().isNotEmpty) {
      profile.name = name.trim();
    }
    if (avatar != null && avatar.isNotEmpty) {
      profile.avatar = avatar;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ronda_player_name', profile.name);
    await prefs.setString('ronda_player_avatar', profile.avatar);
    notifyListeners();
  }

  Future<void> recordSoloWin() async {
    profile.wins += 1;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('ronda_wins', profile.wins);
    notifyListeners();
  }

  Future<void> applyOnlineReward({required int trophies, required int wins}) async {
    profile.trophies = trophies;
    profile.wins = wins;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('ronda_trophies', profile.trophies);
    await prefs.setInt('ronda_wins', profile.wins);
    notifyListeners();
  }

  Future<void> setCustomServer(String url) async {
    customServerUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
    final prefs = await SharedPreferences.getInstance();
    if (customServerUrl.isEmpty) {
      await prefs.remove('ronda_custom_server');
    } else {
      await prefs.setString('ronda_custom_server', customServerUrl);
    }
    notifyListeners();
  }

  Future<void> toggleSound() async {
    soundEnabled = !soundEnabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('ronda_sound', soundEnabled);
    notifyListeners();
  }
}
