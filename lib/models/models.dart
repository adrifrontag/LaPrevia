enum AvatarId {
  dice('dice', 'Dado'),
  mug('mug', 'Jarra'),
  spade('spade', 'Carta'),
  lemon('lemon', 'Limón'),
  crown('crown', 'Corona'),
  goblet('goblet', 'Copa');

  const AvatarId(this.id, this.label);
  final String id;
  final String label;

  static AvatarId fromId(String? value) {
    return AvatarId.values.firstWhere(
      (e) => e.id == value,
      orElse: () => AvatarId.dice,
    );
  }
}

enum GameId {
  cacho('cacho', 'CACHO ALALAY', '5 dados, cubilete y libreta boliviana'),
  cultura('cultura', 'CULTURA CHUPÍSTICA', 'Responde antes de que acabe el reloj'),
  toddys('toddys', 'TODDYS', '1 dado: todos, obligas, lados o te salvas'),
  chupiolimpiadas('chupiolimpiadas', 'CHUPIOLIMPIADAS', '2 dados: retos, preguntas, leyes y shots'),
  impostor('impostor', 'IMPOSTOR', 'Palabra secreta y rondas de acusación'),
  miradas('miradas', 'MIRADAS', 'Mira a alguien: si quieren saber, toman'),
  yoNunca('yo_nunca', 'YO NUNCA', 'Confesiones por rondas con tu mesa'),
  quienSoy('quien_soy', '¿QUIÉN SOY?', 'Celular en la frente · 1 minuto'),
  ruleta('ruleta', 'LA RULETA', 'Gajos personalizables con física real');

  const GameId(this.id, this.title, this.subtitle);
  final String id;
  final String title;
  final String subtitle;

  static GameId? fromId(String? value) {
    for (final g in GameId.values) {
      if (g.id == value) return g;
    }
    return null;
  }
}

enum TableIntensity {
  soft('soft', 'SUAVE'),
  normal('normal', 'NORMAL'),
  spicy('spicy', 'PICANTE');

  const TableIntensity(this.id, this.label);
  final String id;
  final String label;

  static TableIntensity fromId(String? value) {
    return TableIntensity.values.firstWhere(
      (e) => e.id == value,
      orElse: () => TableIntensity.normal,
    );
  }
}

enum TableMode {
  local('local', 'PRESENCIAL'),
  online('online', 'EN LÍNEA');

  const TableMode(this.id, this.label);
  final String id;
  final String label;

  static TableMode fromId(String? value) {
    return TableMode.values.firstWhere(
      (e) => e.id == value,
      orElse: () => TableMode.local,
    );
  }
}

enum TableStatus {
  lobby('lobby'),
  playing('playing'),
  closed('closed');

  const TableStatus(this.id);
  final String id;

  static TableStatus fromId(String? value) {
    return TableStatus.values.firstWhere(
      (e) => e.id == value,
      orElse: () => TableStatus.lobby,
    );
  }
}

enum AppTab { juegos, mesa, reglas, perfil }

enum AuthView { welcome, login, register, forgot }

class UserStats {
  const UserStats({
    this.games = 0,
    this.tables = 0,
    this.bestScore = 0,
  });

  final int games;
  final int tables;
  final int bestScore;

  UserStats copyWith({int? games, int? tables, int? bestScore}) {
    return UserStats(
      games: games ?? this.games,
      tables: tables ?? this.tables,
      bestScore: bestScore ?? this.bestScore,
    );
  }

  Map<String, dynamic> toJson() => {
        'games': games,
        'tables': tables,
        'bestScore': bestScore,
      };

  factory UserStats.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const UserStats();
    return UserStats(
      games: (json['games'] as num?)?.toInt() ?? 0,
      tables: (json['tables'] as num?)?.toInt() ?? 0,
      bestScore: (json['bestScore'] as num?)?.toInt() ?? 0,
    );
  }
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.nickname,
    this.email = '',
    required this.avatarId,
    this.isGuest = false,
    this.stats = const UserStats(),
  });

  final String id;
  final String nickname;
  final String email;
  final AvatarId avatarId;
  final bool isGuest;
  final UserStats stats;

  UserProfile copyWith({
    String? id,
    String? nickname,
    String? email,
    AvatarId? avatarId,
    bool? isGuest,
    UserStats? stats,
  }) {
    return UserProfile(
      id: id ?? this.id,
      nickname: nickname ?? this.nickname,
      email: email ?? this.email,
      avatarId: avatarId ?? this.avatarId,
      isGuest: isGuest ?? this.isGuest,
      stats: stats ?? this.stats,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nickname': nickname,
        'email': email,
        'avatarId': avatarId.id,
        'isGuest': isGuest,
        'stats': stats.toJson(),
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: (json['id'] ?? '').toString(),
      nickname: (json['nickname'] ?? 'Jugador').toString(),
      email: (json['email'] ?? '').toString(),
      avatarId: AvatarId.fromId(json['avatarId']?.toString()),
      isGuest: json['isGuest'] == true,
      stats: UserStats.fromJson(json['stats'] as Map<String, dynamic>?),
    );
  }
}

class Player {
  const Player({
    required this.id,
    required this.nickname,
    required this.avatarId,
    this.ready = true,
    this.score = 0,
    this.drinks = 0,
    this.isHost = false,
    this.cameraOn = false,
    this.micOn = true,
  });

  final String id;
  final String nickname;
  final AvatarId avatarId;
  final bool ready;
  final int score;
  final int drinks;
  final bool isHost;
  final bool cameraOn;
  final bool micOn;

  Player copyWith({
    String? id,
    String? nickname,
    AvatarId? avatarId,
    bool? ready,
    int? score,
    int? drinks,
    bool? isHost,
    bool? cameraOn,
    bool? micOn,
  }) {
    return Player(
      id: id ?? this.id,
      nickname: nickname ?? this.nickname,
      avatarId: avatarId ?? this.avatarId,
      ready: ready ?? this.ready,
      score: score ?? this.score,
      drinks: drinks ?? this.drinks,
      isHost: isHost ?? this.isHost,
      cameraOn: cameraOn ?? this.cameraOn,
      micOn: micOn ?? this.micOn,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nickname': nickname,
        'avatarId': avatarId.id,
        'ready': ready,
        'score': score,
        'drinks': drinks,
        'isHost': isHost,
        'cameraOn': cameraOn,
        'micOn': micOn,
      };

  factory Player.fromJson(Map<String, dynamic> json) {
    return Player(
      id: (json['id'] ?? '').toString(),
      nickname: (json['nickname'] ?? 'Amigo').toString(),
      avatarId: AvatarId.fromId(json['avatarId']?.toString()),
      ready: json['ready'] != false,
      score: (json['score'] as num?)?.toInt() ?? 0,
      drinks: (json['drinks'] as num?)?.toInt() ?? 0,
      isHost: json['isHost'] == true,
      cameraOn: json['cameraOn'] == true,
      micOn: json['micOn'] != false,
    );
  }
}

class GameTable {
  const GameTable({
    required this.id,
    required this.code,
    required this.name,
    required this.hostId,
    required this.mode,
    required this.intensity,
    required this.trackDrinks,
    required this.status,
    this.currentGame,
    this.activeTurnPlayerId,
    required this.players,
    this.gameState = const {},
    required this.createdAt,
  });

  final String id;
  final String code;
  final String name;
  final String hostId;
  final TableMode mode;
  final TableIntensity intensity;
  final bool trackDrinks;
  final TableStatus status;
  final GameId? currentGame;
  final String? activeTurnPlayerId;
  final List<Player> players;
  final Map<String, dynamic> gameState;
  final DateTime createdAt;

  /// Enlace de videollamada privada para mesas en línea (cualquier país).
  String get videoRoomUrl => 'https://meet.jit.si/LaPrevia-${code.toUpperCase()}';

  Player get activePlayer {
    if (players.isEmpty) {
      return const Player(
        id: 'empty',
        nickname: 'Mesa',
        avatarId: AvatarId.dice,
      );
    }
    return players.firstWhere(
      (p) => p.id == activeTurnPlayerId,
      orElse: () => players.first,
    );
  }

  GameTable copyWith({
    String? id,
    String? code,
    String? name,
    String? hostId,
    TableMode? mode,
    TableIntensity? intensity,
    bool? trackDrinks,
    TableStatus? status,
    GameId? currentGame,
    bool clearCurrentGame = false,
    String? activeTurnPlayerId,
    List<Player>? players,
    Map<String, dynamic>? gameState,
    DateTime? createdAt,
  }) {
    return GameTable(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      hostId: hostId ?? this.hostId,
      mode: mode ?? this.mode,
      intensity: intensity ?? this.intensity,
      trackDrinks: trackDrinks ?? this.trackDrinks,
      status: status ?? this.status,
      currentGame: clearCurrentGame ? null : (currentGame ?? this.currentGame),
      activeTurnPlayerId: activeTurnPlayerId ?? this.activeTurnPlayerId,
      players: players ?? this.players,
      gameState: gameState ?? this.gameState,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'hostId': hostId,
        'mode': mode.id,
        'intensity': intensity.id,
        'trackDrinks': trackDrinks,
        'status': status.id,
        'currentGame': currentGame?.id,
        'activeTurnPlayerId': activeTurnPlayerId,
        'players': players.map((p) => p.toJson()).toList(),
        'gameState': gameState,
        'createdAt': createdAt.toIso8601String(),
      };

  factory GameTable.fromJson(Map<String, dynamic> json) {
    final rawPlayers = (json['players'] as List?) ?? [];
    final rawGameState = json['gameState'];
    return GameTable(
      id: (json['id'] ?? '').toString(),
      code: (json['code'] ?? 'K7M2').toString(),
      name: (json['name'] ?? 'Sábado de previa').toString(),
      hostId: (json['hostId'] ?? '').toString(),
      mode: TableMode.fromId(json['mode']?.toString()),
      intensity: TableIntensity.fromId(json['intensity']?.toString()),
      trackDrinks: json['trackDrinks'] != false,
      status: TableStatus.fromId(json['status']?.toString()),
      currentGame: GameId.fromId(json['currentGame']?.toString()),
      activeTurnPlayerId: json['activeTurnPlayerId']?.toString(),
      players: rawPlayers
          .whereType<Map<String, dynamic>>()
          .map(Player.fromJson)
          .toList(),
      gameState: rawGameState is Map
          ? Map<String, dynamic>.from(rawGameState)
          : const {},
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class DeckPrompt {
  const DeckPrompt({
    required this.id,
    required this.text,
    required this.intensity,
    this.isCustom = false,
  });

  final String id;
  final String text;
  final TableIntensity intensity;
  final bool isCustom;

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'intensity': intensity.id,
        'isCustom': isCustom,
      };

  factory DeckPrompt.fromJson(Map<String, dynamic> json) {
    return DeckPrompt(
      id: (json['id'] ?? '').toString(),
      text: (json['text'] ?? '').toString(),
      intensity: TableIntensity.fromId(json['intensity']?.toString()),
      isCustom: json['isCustom'] == true,
    );
  }
}

class RouletteSlice {
  const RouletteSlice({
    required this.id,
    required this.label,
    required this.detail,
    required this.intensity,
    required this.colorKey,
    this.drinkDelta = 0,
  });

  final String id;
  final String label;
  final String detail;
  final TableIntensity intensity;
  final String colorKey; // 'mustard' | 'cream' | 'crimson' | 'slate' | 'green'
  final int drinkDelta;

  RouletteSlice copyWith({
    String? id,
    String? label,
    String? detail,
    TableIntensity? intensity,
    String? colorKey,
    int? drinkDelta,
  }) {
    return RouletteSlice(
      id: id ?? this.id,
      label: label ?? this.label,
      detail: detail ?? this.detail,
      intensity: intensity ?? this.intensity,
      colorKey: colorKey ?? this.colorKey,
      drinkDelta: drinkDelta ?? this.drinkDelta,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'detail': detail,
        'intensity': intensity.id,
        'colorKey': colorKey,
        'drinkDelta': drinkDelta,
      };

  factory RouletteSlice.fromJson(Map<String, dynamic> json) {
    return RouletteSlice(
      id: (json['id'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      detail: (json['detail'] ?? '').toString(),
      intensity: TableIntensity.fromId(json['intensity']?.toString()),
      colorKey: (json['colorKey'] ?? 'mustard').toString(),
      drinkDelta: (json['drinkDelta'] as num?)?.toInt() ?? 0,
    );
  }
}

class CustomDecks {
  const CustomDecks({
    required this.culturaTopics,
    required this.yoNuncaPrompts,
    required this.toddysRules,
    required this.rouletteSlices,
  });

  final List<DeckPrompt> culturaTopics;
  final List<DeckPrompt> yoNuncaPrompts;
  final Map<String, String> toddysRules; // Rank 'A','2'..'K' -> rule text
  final List<RouletteSlice> rouletteSlices;

  CustomDecks copyWith({
    List<DeckPrompt>? culturaTopics,
    List<DeckPrompt>? yoNuncaPrompts,
    Map<String, String>? toddysRules,
    List<RouletteSlice>? rouletteSlices,
  }) {
    return CustomDecks(
      culturaTopics: culturaTopics ?? this.culturaTopics,
      yoNuncaPrompts: yoNuncaPrompts ?? this.yoNuncaPrompts,
      toddysRules: toddysRules ?? this.toddysRules,
      rouletteSlices: rouletteSlices ?? this.rouletteSlices,
    );
  }

  Map<String, dynamic> toJson() => {
        'culturaTopics': culturaTopics.map((e) => e.toJson()).toList(),
        'yoNuncaPrompts': yoNuncaPrompts.map((e) => e.toJson()).toList(),
        'toddysRules': toddysRules,
        'rouletteSlices': rouletteSlices.map((e) => e.toJson()).toList(),
      };

  factory CustomDecks.fromJson(
    Map<String, dynamic> json,
    CustomDecks fallback,
  ) {
    final rawCultura = json['culturaTopics'] as List?;
    final rawYoNunca = json['yoNuncaPrompts'] as List?;
    final rawToddys = json['toddysRules'] as Map?;
    final parsedToddys = rawToddys != null && rawToddys.isNotEmpty
        ? rawToddys.map((k, v) => MapEntry(k.toString(), v.toString()))
        : null;
    // Migrate legacy A-K card rules to 1-6 dice rules automatically
    final isDiceToddys = parsedToddys != null &&
        parsedToddys.containsKey('1') &&
        !parsedToddys.containsKey('A') &&
        !parsedToddys.containsKey('K');
    final rawRoulette = json['rouletteSlices'] as List?;

    final parsedSlices = rawRoulette != null && rawRoulette.isNotEmpty
        ? rawRoulette
            .whereType<Map<String, dynamic>>()
            .map(RouletteSlice.fromJson)
            .toList()
        : null;
    final isLegacyDefaultRoulette = parsedSlices != null &&
        parsedSlices.length == 6 &&
        parsedSlices.every(
          (s) => const {'r1', 'r2', 'r3', 'r4', 'r5', 'r6'}.contains(s.id),
        );

    return CustomDecks(
      culturaTopics: rawCultura != null && rawCultura.isNotEmpty
          ? rawCultura
              .whereType<Map<String, dynamic>>()
              .map(DeckPrompt.fromJson)
              .toList()
          : fallback.culturaTopics,
      yoNuncaPrompts: rawYoNunca != null && rawYoNunca.isNotEmpty
          ? rawYoNunca
              .whereType<Map<String, dynamic>>()
              .map(DeckPrompt.fromJson)
              .toList()
          : fallback.yoNuncaPrompts,
      toddysRules: isDiceToddys
          ? parsedToddys
          : Map<String, String>.from(fallback.toddysRules),
      rouletteSlices: (parsedSlices == null || isLegacyDefaultRoulette)
          ? List<RouletteSlice>.from(fallback.rouletteSlices)
          : parsedSlices,
    );
  }
}

class MatchHistoryEntry {
  const MatchHistoryEntry({
    required this.tableId,
    required this.name,
    required this.date,
    required this.winnerId,
    required this.scoreboard,
  });

  final String tableId;
  final String name;
  final DateTime date;
  final String winnerId;
  final List<Player> scoreboard;

  Map<String, dynamic> toJson() => {
        'tableId': tableId,
        'name': name,
        'date': date.toIso8601String(),
        'winnerId': winnerId,
        'scoreboard': scoreboard.map((p) => p.toJson()).toList(),
      };

  factory MatchHistoryEntry.fromJson(Map<String, dynamic> json) {
    final rawBoard = (json['scoreboard'] as List?) ?? [];
    return MatchHistoryEntry(
      tableId: (json['tableId'] ?? '').toString(),
      name: (json['name'] ?? 'Mesa').toString(),
      date: DateTime.tryParse((json['date'] ?? '').toString()) ?? DateTime.now(),
      winnerId: (json['winnerId'] ?? '').toString(),
      scoreboard: rawBoard
          .whereType<Map<String, dynamic>>()
          .map(Player.fromJson)
          .toList(),
    );
  }
}

class AppSettings {
  const AppSettings({
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.cachoTapadoDefault = false,
    this.waterReminderEnabled = true,
  });

  final bool soundEnabled;
  final bool vibrationEnabled;
  final bool cachoTapadoDefault;
  final bool waterReminderEnabled;

  AppSettings copyWith({
    bool? soundEnabled,
    bool? vibrationEnabled,
    bool? cachoTapadoDefault,
    bool? waterReminderEnabled,
  }) {
    return AppSettings(
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      cachoTapadoDefault: cachoTapadoDefault ?? this.cachoTapadoDefault,
      waterReminderEnabled: waterReminderEnabled ?? this.waterReminderEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'soundEnabled': soundEnabled,
        'vibrationEnabled': vibrationEnabled,
        'cachoTapadoDefault': cachoTapadoDefault,
        'waterReminderEnabled': waterReminderEnabled,
      };

  factory AppSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const AppSettings();
    return AppSettings(
      soundEnabled: json['soundEnabled'] != false,
      vibrationEnabled: json['vibrationEnabled'] != false,
      cachoTapadoDefault: json['cachoTapadoDefault'] == true,
      waterReminderEnabled: json['waterReminderEnabled'] != false,
    );
  }
}

enum CardSuit {
  spades('♠', 'Picas', false),
  hearts('♥', 'Corazones', true),
  diamonds('♦', 'Diamantes', true),
  clubs('♣', 'Tréboles', false);

  const CardSuit(this.symbol, this.nameEs, this.isRed);
  final String symbol;
  final String nameEs;
  final bool isRed;
}

class PlayingCard {
  const PlayingCard({
    required this.rank,
    required this.suit,
  });

  final String rank; // A,2..10,J,Q,K
  final CardSuit suit;

  int get numericValue {
    switch (rank) {
      case 'A':
        return 1;
      case 'J':
        return 11;
      case 'Q':
        return 12;
      case 'K':
        return 13;
      default:
        return int.tryParse(rank) ?? 2;
    }
  }

  String get shortLabel => '$rank${suit.symbol}';
}

enum CachoCategory {
  balas('balas', 'BALAS', '1'),
  tontos('tontos', 'TONTOS', '2'),
  trenes('trenes', 'TRENES', '3'),
  cuadras('cuadras', 'CUADRAS', '4'),
  quinas('quinas', 'QUINAS', '5'),
  senas('senas', 'SENAS', '6'),
  escalera('escalera', 'ESCALERA', '20/25'),
  full('full', 'FULL', '30/35'),
  poker('poker', 'POKER', '40/45'),
  grande('grande', 'GRANDE', '50'),
  grande2('grande2', 'GRANDE 2', '100');

  const CachoCategory(this.id, this.label, this.hint);
  final String id;
  final String label;
  final String hint;
}
