import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../models/card_model.dart';
import 'profile_service.dart';

class OnlineEmoteEvent {
  final int seat;
  final String text;
  final int id;
  OnlineEmoteEvent({required this.seat, required this.text, required this.id});
}

class OnlineService extends ChangeNotifier {
  final ProfileService profileService;

  io.Socket? _socket;
  bool isConnected = false;
  int onlinePlayers = 0;

  // Matchmaking state
  bool isSearching = false;
  int mmPlayersFound = 1;
  int mmElapsedSec = 0;

  // Active Room & Game State
  String? roomCode;
  String roomStatus = 'NONE'; // NONE, LOBBY, PLAYING
  bool isOnlineMatch = false;
  bool isHost = false;
  int mySeat = 0;
  List<Map<String, dynamic>> lobbySeats = [];

  // Online Game snapshot
  List<RondaPlayer> gamePlayers = [];
  List<RondaCard> tableCards = [];
  List<int> scores = [0, 0];
  List<int> collectedCount = [0, 0];
  int deckCount = 0;
  int handNumber = 1;
  int dealRound = 1;
  int currentTurn = 0;
  int dealerIndex = 0;
  bool isHandOver = false;
  bool isMatchOver = false;
  int? winnerTeam;
  int? rewardDelta;

  GameBannerEvent? banner;
  OnlineEmoteEvent? lastEmote;
  int _emoteSeq = 0;
  Timer? _bannerTimer;

  OnlineService(this.profileService);

  void connect() {
    disconnect();
    final url = profileService.activeServerUrl;
    if (url.isEmpty) {
      isConnected = false;
      notifyListeners();
      return;
    }

    final socket = io.io(
      url,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .enableAutoConnect()
          .setReconnectionAttempts(5)
          .build(),
    );

    socket.onConnect((_) {
      isConnected = true;
      socket.emit('register_profile', {
        'playerId': profileService.profile.playerId,
        'name': profileService.profile.name,
        'avatar': profileService.profile.avatar,
        'trophies': profileService.profile.trophies,
      });
      notifyListeners();
    });

    socket.onDisconnect((_) {
      isConnected = false;
      isSearching = false;
      notifyListeners();
    });

    socket.onConnectError((_) {
      isConnected = false;
      notifyListeners();
    });

    socket.on('online_stats', (data) {
      if (data is Map) {
        onlinePlayers = (data['onlinePlayers'] as num?)?.toInt() ?? 1;
        notifyListeners();
      }
    });

    socket.on('matchmaking_status', (data) {
      if (data is Map) {
        mmPlayersFound = (data['playersFound'] as num?)?.toInt() ?? 1;
        mmElapsedSec = (data['elapsedSec'] as num?)?.toInt() ?? 0;
        notifyListeners();
      }
    });

    socket.on('match_found', (data) {
      isSearching = false;
      isOnlineMatch = true;
      rewardDelta = null;
      if (data is Map && data['roomCode'] != null) {
        roomCode = data['roomCode'].toString();
      }
      _showBanner('لقينا الطابلة!', 'بدات اللعبة أونلاين');
      notifyListeners();
    });

    socket.on('room_state', (data) {
      if (data is Map) {
        _applyRoomState(Map<String, dynamic>.from(data));
      }
    });

    socket.on('card_played_action', (data) {
      if (data is Map) {
        final result = data['result'];
        if (result is Map && result['captured'] == true) {
          final hitType = result['hitType']?.toString();
          final isMissa = result['isMissa'] == true;
          if (hitType == 'DARB') {
            _showBanner('ضربة! (+1)', 'كارطة على كارطة');
          } else if (hitType == 'KHLIS' || hitType == 'ZID_KHLIS' || hitType == 'BASTA') {
            _showBanner('خلاص! (+5)', 'رد الضربة بنجاح');
          } else if (isMissa) {
            _showBanner('ميسة! (+1)', 'مسح الطابلة كاملة');
          }
        }
      }
    });

    socket.on('player_emote', (data) {
      if (data is Map) {
        final seat = (data['seat'] as num?)?.toInt() ?? 0;
        final text = data['text']?.toString() ?? 'روندا!';
        lastEmote = OnlineEmoteEvent(seat: seat, text: text, id: ++_emoteSeq);
        notifyListeners();
      }
    });

    socket.on('match_rewards', (data) {
      if (data is Map) {
        rewardDelta = (data['delta'] as num?)?.toInt();
        final trophies = (data['trophies'] as num?)?.toInt() ?? profileService.profile.trophies;
        final wins = (data['wins'] as num?)?.toInt() ?? profileService.profile.wins;
        profileService.applyOnlineReward(trophies: trophies, wins: wins);
        notifyListeners();
      }
    });

    _socket = socket;
  }

  void _applyRoomState(Map<String, dynamic> state) {
    roomCode = state['code']?.toString();
    roomStatus = state['status']?.toString() ?? 'LOBBY';
    isOnlineMatch = state['isOnlineMatch'] == true;

    final viewer = state['viewer'];
    if (viewer is Map) {
      mySeat = (viewer['seat'] as num?)?.toInt() ?? 0;
      if (mySeat < 0) mySeat = 0;
      isHost = viewer['isHost'] == true;
    }

    final rawSeats = state['seats'];
    if (rawSeats is List) {
      lobbySeats = rawSeats.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }

    final gs = state['gameState'];
    if (gs is Map) {
      final rawScores = gs['scores'];
      if (rawScores is List && rawScores.length >= 2) {
        scores = [
          (rawScores[0] as num).toInt(),
          (rawScores[1] as num).toInt(),
        ];
      }
      final rawCollected = gs['collectedCardsCount'];
      if (rawCollected is List && rawCollected.length >= 2) {
        collectedCount = [
          (rawCollected[0] as num).toInt(),
          (rawCollected[1] as num).toInt(),
        ];
      }
      deckCount = (gs['deckCount'] as num?)?.toInt() ?? 0;
      handNumber = (gs['handNumber'] as num?)?.toInt() ?? 1;
      dealRound = (gs['handDealRound'] as num?)?.toInt() ?? 1;
      currentTurn = (gs['currentTurn'] as num?)?.toInt() ?? 0;
      dealerIndex = (gs['dealerIndex'] as num?)?.toInt() ?? 0;

      final gsState = gs['state']?.toString() ?? 'PLAYING';
      isMatchOver = gs['isMatchOver'] == true;
      isHandOver = gsState == 'ROUND_OVER' && !isMatchOver;
      winnerTeam = (gs['winnerTeam'] as num?)?.toInt();

      final rawTable = gs['table'];
      if (rawTable is List) {
        tableCards = rawTable
            .map((c) => RondaCard.fromJson(Map<String, dynamic>.from(c as Map)))
            .toList();
      }

      final rawPlayers = gs['players'];
      if (rawPlayers is List) {
        gamePlayers = rawPlayers.map((p) {
          final m = Map<String, dynamic>.from(p as Map);
          final handList = (m['hand'] is List)
              ? (m['hand'] as List)
                  .map((c) => RondaCard.fromJson(Map<String, dynamic>.from(c as Map)))
                  .toList()
              : <RondaCard>[];
          return RondaPlayer(
            seat: (m['seat'] as num?)?.toInt() ?? 0,
            team: (m['team'] as num?)?.toInt() ?? 0,
            name: m['name']?.toString() ?? 'لاعب',
            avatar: m['avatar']?.toString() ?? 'tarboosh',
            isBot: m['isBot'] == true,
            trophies: (m['trophies'] as num?)?.toInt() ?? 0,
            cardCount: (m['cardsInHandCount'] as num?)?.toInt() ?? handList.length,
            hand: handList,
          );
        }).toList();
      }
    }

    notifyListeners();
  }

  void startQuickMatch() {
    if (_socket == null || !isConnected) return;
    isSearching = true;
    mmPlayersFound = 1;
    mmElapsedSec = 0;
    rewardDelta = null;
    notifyListeners();

    _socket!.emit('join_matchmaking', {
      'playerId': profileService.profile.playerId,
      'playerName': profileService.profile.name,
      'playerAvatar': profileService.profile.avatar,
      'trophies': profileService.profile.trophies,
    });
  }

  void cancelQuickMatch() {
    isSearching = false;
    _socket?.emit('cancel_matchmaking');
    notifyListeners();
  }

  void fillMatchmakingWithBots() {
    _socket?.emit('matchmaking_fill_bots');
  }

  Future<String?> createPrivateRoom() async {
    if (_socket == null || !isConnected) return 'السيرفر غير متصل';
    final completer = Completer<String?>();
    _socket!.emitWithAck('create_room', {
      'playerId': profileService.profile.playerId,
      'playerName': profileService.profile.name,
      'playerAvatar': profileService.profile.avatar,
      'trophies': profileService.profile.trophies,
      'targetScore': 41,
      'mode': '2v2',
    }, ack: (res) {
      if (res is Map && res['success'] == true) {
        completer.complete(null);
      } else {
        completer.complete(res is Map ? (res['error']?.toString() ?? 'خطأ') : 'تعذر إنشاء الطابلة');
      }
    });
    return completer.future.timeout(const Duration(seconds: 6), onTimeout: () => 'انتهت مهلة الاتصال');
  }

  Future<String?> joinPrivateRoom(String code) async {
    if (_socket == null || !isConnected) return 'السيرفر غير متصل';
    final completer = Completer<String?>();
    _socket!.emitWithAck('join_room', {
      'roomCode': code.trim().toUpperCase(),
      'playerId': profileService.profile.playerId,
      'playerName': profileService.profile.name,
      'playerAvatar': profileService.profile.avatar,
      'trophies': profileService.profile.trophies,
    }, ack: (res) {
      if (res is Map && res['success'] == true) {
        completer.complete(null);
      } else {
        completer.complete(res is Map ? (res['error']?.toString() ?? 'رمز غير صحيح') : 'تعذر الانضمام');
      }
    });
    return completer.future.timeout(const Duration(seconds: 6), onTimeout: () => 'انتهت مهلة الاتصال');
  }

  void fillRoomBots() => _socket?.emit('fill_bots');
  void switchSeat(int seat) => _socket?.emit('switch_seat', {'targetSeat': seat});
  void startRoomGame() => _socket?.emit('start_game');
  void playCard(String cardId) => _socket?.emit('play_card', {'cardId': cardId});
  void nextHand() => _socket?.emit('next_hand');
  void restartMatch() => _socket?.emit('restart_match');

  void sendEmote(String text) {
    _socket?.emit('send_emote', {'emoteId': 'quick', 'text': text});
  }

  void leaveRoom() {
    _socket?.emit('leave_game');
    roomCode = null;
    roomStatus = 'NONE';
    isOnlineMatch = false;
    isHandOver = false;
    isMatchOver = false;
    notifyListeners();
  }

  void _showBanner(String title, String subtitle) {
    banner = GameBannerEvent(title, subtitle);
    _bannerTimer?.cancel();
    _bannerTimer = Timer(const Duration(milliseconds: 2400), () {
      banner = null;
      notifyListeners();
    });
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
    isConnected = false;
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    disconnect();
    super.dispose();
  }
}
