import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../data/default_decks.dart';
import '../models/models.dart';
import '../services/persistence_service.dart';
import '../services/sound_service.dart';
import '../services/supabase_service.dart';
import '../services/webrtc_service.dart';
import '../theme/previa_theme.dart';

class ToastMessage {
  const ToastMessage({
    required this.id,
    required this.text,
    this.isError = false,
  });

  final int id;
  final String text;
  final bool isError;
}

class AppState extends ChangeNotifier {
  AppState({PersistenceService? persistence})
      : _persistence = persistence ?? PersistenceService();

  final PersistenceService _persistence;
  final math.Random _rand = math.Random();

  bool _isLoading = true;
  PreviaThemeId _themeId = PreviaThemeId.pano;
  AppSettings _settings = const AppSettings();
  UserProfile? _currentUser;
  List<StoredAccount> _accounts = [];
  AuthView _authView = AuthView.welcome;
  AppTab _currentTab = AppTab.juegos;
  bool _showTableSummary = false;
  GameId? _activeGame;
  String? _pendingInviteCode;

  Map<String, GameTable> _tables = {};
  String? _activeTableCode;
  CustomDecks _decks = DefaultDecksData.createDefaultDecks();
  List<MatchHistoryEntry> _history = [];

  ToastMessage? _toast;
  int _toastSeq = 0;
  Timer? _toastTimer;

  Timer? _hydrationTimer;
  bool _showHydrationReminder = false;
  Timer? _onlinePollTimer;

  // Getters
  bool get isLoading => _isLoading;
  PreviaThemeId get themeId => _themeId;
  PreviaPalette get palette => PreviaPalette.ofId(_themeId);
  AppSettings get settings => _settings;
  UserProfile? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  AuthView get authView => _authView;
  AppTab get currentTab => _currentTab;
  bool get showTableSummary => _showTableSummary;
  GameId? get activeGame => _activeGame;
  String? get pendingInviteCode => _pendingInviteCode;
  CustomDecks get decks => _decks;
  bool get isActiveTableHost {
    final t = activeTable;
    if (t == null || _currentUser == null) return true;
    return t.hostId == _currentUser!.id;
  }

  bool get isMyTurn {
    final t = activeTable;
    if (t == null || t.mode != TableMode.online || _currentUser == null) {
      return true;
    }
    return t.activePlayer.id == _currentUser!.id;
  }
  List<MatchHistoryEntry> get history => List.unmodifiable(_history);
  ToastMessage? get toast => _toast;
  bool get showHydrationReminder => _showHydrationReminder;

  GameTable? get activeTable {
    if (_activeTableCode == null) return null;
    return _tables[_activeTableCode];
  }

  List<GameTable> get openTables {
    return _tables.values
        .where((t) => t.status != TableStatus.closed)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> init() async {
    SoundService.instance.init();
    await SupabaseService.instance.init();

    _themeId = await _persistence.loadTheme();
    _settings = await _persistence.loadSettings();
    _applySoundSettings();

    _accounts = await _persistence.loadAccounts();
    _currentUser = await _persistence.loadCurrentUser();
    _tables = await _persistence.loadTables();
    _activeTableCode = await _persistence.loadActiveTableCode();
    _decks = await _persistence.loadDecks();
    _history = await _persistence.loadHistory();

    // Parse ?mesa=CODE query parameter when opened via QR or link
    final mesaParam = Uri.base.queryParameters['mesa']?.trim().toUpperCase();
    if (mesaParam != null && mesaParam.length == 4) {
      _pendingInviteCode = mesaParam;
      if (_currentUser != null) {
        final joined = await joinTableByCode(mesaParam, silentIfMissing: true);
        if (joined != null) {
          _currentTab = AppTab.mesa;
        }
      }
    }

    _restartHydrationTimer();
    _isLoading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _hydrationTimer?.cancel();
    SupabaseService.instance.unsubscribeTable();
    super.dispose();
  }

  void _applySoundSettings() {
    SoundService.instance.soundEnabled = _settings.soundEnabled;
    SoundService.instance.vibrationEnabled = _settings.vibrationEnabled;
  }

  void _restartHydrationTimer() {
    _hydrationTimer?.cancel();
    if (!_settings.waterReminderEnabled) {
      _showHydrationReminder = false;
      return;
    }
    _hydrationTimer = Timer.periodic(const Duration(minutes: 30), (_) {
      if (_currentUser != null && _settings.waterReminderEnabled) {
        _showHydrationReminder = true;
        notifyListeners();
      }
    });
  }

  void triggerHydrationNoticeNow() {
    _showHydrationReminder = true;
    notifyListeners();
  }

  void dismissHydrationReminder() {
    _showHydrationReminder = false;
    notifyListeners();
  }

  void showToast(String text, {bool isError = false}) {
    _toastSeq++;
    final currentId = _toastSeq;
    _toast = ToastMessage(id: currentId, text: text, isError: isError);
    notifyListeners();
    _toastTimer?.cancel();
    _toastTimer = Timer(const Duration(milliseconds: 2800), () {
      if (_toast?.id == currentId) {
        _toast = null;
        notifyListeners();
      }
    });
  }

  void clearToast() {
    _toast = null;
    notifyListeners();
  }

  // Navigation
  void setAuthView(AuthView view) {
    _authView = view;
    notifyListeners();
  }

  void setTab(AppTab tab) {
    _currentTab = tab;
    _activeGame = null;
    _showTableSummary = false;
    notifyListeners();
  }

  void openSummary() {
    _activeGame = null;
    _showTableSummary = true;
    _currentTab = AppTab.mesa;
    notifyListeners();
  }

  void closeSummaryToLobby() {
    _showTableSummary = false;
    _currentTab = AppTab.mesa;
    notifyListeners();
  }

  Future<void> exitActiveGame() async {
    _activeGame = null;
    final table = activeTable;
    if (table != null &&
        table.mode == TableMode.online &&
        isActiveTableHost &&
        table.status == TableStatus.playing) {
      await _saveTable(
        table.copyWith(
          status: TableStatus.lobby,
          clearCurrentGame: true,
          gameState: const {},
        ),
      );
    }
    notifyListeners();
  }

  // Theme & Settings
  Future<void> setTheme(PreviaThemeId id) async {
    _themeId = id;
    SoundService.instance.play(PreviaSfx.tap);
    notifyListeners();
    await _persistence.saveTheme(id);
  }

  Future<void> cycleTheme() async {
    final nextIndex = (_themeId.index + 1) % PreviaThemeId.values.length;
    await setTheme(PreviaThemeId.values[nextIndex]);
  }

  Future<void> updateSettings(AppSettings next) async {
    _settings = next;
    _applySoundSettings();
    _restartHydrationTimer();
    notifyListeners();
    await _persistence.saveSettings(next);
  }

  static const List<String> _humanNicknames = [
    'Mateo',
    'Sofi',
    'Cami',
    'Lucas',
    'Valen',
    'Nico',
    'Tomi',
    'Mili',
    'Santi',
    'Fer',
    'Luli',
    'Gabi',
    'Pau',
    'Beto',
    'Tati',
    'Fede',
    'Dani',
    'Ale',
    'Javi',
    'Maru',
  ];

  String randomHumanNickname() =>
      _humanNicknames[_rand.nextInt(_humanNicknames.length)];

  // Auth
  Future<void> enterAsGuest([
    String? customName,
    AvatarId? avatarId,
    bool openJoinTab = false,
  ]) async {
    final guest = UserProfile(
      id: 'guest_${DateTime.now().millisecondsSinceEpoch}',
      nickname: (customName != null && customName.trim().isNotEmpty)
          ? customName.trim()
          : randomHumanNickname(),
      email: '',
      avatarId: avatarId ?? AvatarId.values[_rand.nextInt(AvatarId.values.length)],
      isGuest: true,
      stats: const UserStats(),
    );
    _currentUser = guest;
    _currentTab = openJoinTab || activeTable == null
        ? AppTab.mesa
        : AppTab.juegos;
    await _persistence.saveCurrentUser(guest);
    await _handlePendingInviteAfterAuth();
    showToast('Bienvenido a la mesa, ${guest.nickname}');
    notifyListeners();
  }

  Future<String?> registerAccount({
    required String nickname,
    required String email,
    required String password,
    required AvatarId avatarId,
    required bool isOver18,
  }) async {
    final cleanNick = nickname.trim();
    final cleanEmail = email.trim().toLowerCase();

    if (cleanNick.length < 2) {
      return 'Ingresa un apodo de al menos 2 caracteres.';
    }
    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      return 'Ingresa un correo electrónico válido.';
    }
    if (password.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres.';
    }
    if (!isOver18) {
      return 'Debes confirmar que eres mayor de 18 años.';
    }

    if (SupabaseService.instance.isReady) {
      try {
        final remoteUser = await SupabaseService.instance.signUp(
          nickname: cleanNick,
          email: cleanEmail,
          password: password,
          avatarId: avatarId,
        );
        if (remoteUser != null) {
          _currentUser = remoteUser;
          _currentTab = activeTable == null ? AppTab.mesa : AppTab.juegos;
          await _persistence.saveCurrentUser(remoteUser);
          await _handlePendingInviteAfterAuth();
          notifyListeners();
          return null;
        }
      } catch (e) {
        return 'No se pudo registrar en línea: $e';
      }
    }

    final exists = _accounts.any(
      (a) =>
          a.profile.email.toLowerCase() == cleanEmail ||
          a.profile.nickname.toLowerCase() == cleanNick.toLowerCase(),
    );
    if (exists) {
      return 'Ya existe una cuenta con ese correo o apodo.';
    }

    final profile = UserProfile(
      id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
      nickname: cleanNick,
      email: cleanEmail,
      avatarId: avatarId,
      isGuest: false,
      stats: const UserStats(),
    );

    _accounts = [..._accounts, StoredAccount(profile: profile, password: password)];
    _currentUser = profile;
    _currentTab = activeTable == null ? AppTab.mesa : AppTab.juegos;
    await _persistence.saveAccounts(_accounts);
    await _persistence.saveCurrentUser(profile);
    await _handlePendingInviteAfterAuth();
    showToast('Cuenta creada. ¡A jugar, ${profile.nickname}!');
    notifyListeners();
    return null;
  }

  Future<String?> loginAccount({
    required String identifier,
    required String password,
  }) async {
    final cleanId = identifier.trim().toLowerCase();
    if (cleanId.isEmpty) {
      return 'Ingresa tu correo o apodo.';
    }
    if (password.isEmpty) {
      return 'Ingresa tu contraseña.';
    }

    if (SupabaseService.instance.isReady && cleanId.contains('@')) {
      try {
        final remoteUser = await SupabaseService.instance.signIn(
          email: cleanId,
          password: password,
        );
        if (remoteUser != null) {
          _currentUser = remoteUser;
          _currentTab = activeTable == null ? AppTab.mesa : AppTab.juegos;
          await _persistence.saveCurrentUser(remoteUser);
          await _handlePendingInviteAfterAuth();
          notifyListeners();
          return null;
        }
      } catch (_) {
        // Check local accounts or return clear error below.
      }
    }

    final match = _accounts.where(
      (a) =>
          a.profile.email.toLowerCase() == cleanId ||
          a.profile.nickname.toLowerCase() == cleanId,
    );
    if (match.isEmpty) {
      return 'No encontramos una cuenta con "$identifier". Regístrate o entra como invitado.';
    }
    final account = match.first;
    if (account.password != password) {
      return 'Contraseña incorrecta. Verifica e intenta de nuevo.';
    }

    _currentUser = account.profile;
    _currentTab = activeTable == null ? AppTab.mesa : AppTab.juegos;
    await _persistence.saveCurrentUser(account.profile);
    await _handlePendingInviteAfterAuth();
    showToast('¡De vuelta en la mesa, ${account.profile.nickname}!');
    notifyListeners();
    return null;
  }

  Future<void> signInWithProvider(String providerName, {String? customName}) async {
    final cleanName = (customName != null && customName.trim().isNotEmpty)
        ? customName.trim()
        : (providerName == 'Google' ? 'Mateo' : 'Sofi');
    final email = '${cleanName.toLowerCase().replaceAll(' ', '')}@${providerName.toLowerCase()}.local';

    final existing = _accounts.where((a) => a.profile.email == email);
    UserProfile profile;
    if (existing.isNotEmpty) {
      profile = existing.first.profile;
    } else {
      profile = UserProfile(
        id: 'oauth_${providerName.toLowerCase()}_${DateTime.now().millisecondsSinceEpoch}',
        nickname: cleanName,
        email: email,
        avatarId: providerName == 'Google' ? AvatarId.dice : AvatarId.mug,
        isGuest: false,
      );
      _accounts = [..._accounts, StoredAccount(profile: profile, password: '')];
      await _persistence.saveAccounts(_accounts);
    }

    _currentUser = profile;
    _currentTab = activeTable == null ? AppTab.mesa : AppTab.juegos;
    await _persistence.saveCurrentUser(profile);
    await _handlePendingInviteAfterAuth();
    showToast('Conectado con $providerName como ${profile.nickname}');
    notifyListeners();
  }

  Future<String?> sendPasswordReset(String email) async {
    final clean = email.trim().toLowerCase();
    if (!clean.contains('@') || !clean.contains('.')) {
      return 'Ingresa un correo electrónico válido.';
    }
    if (SupabaseService.instance.isReady) {
      try {
        await SupabaseService.instance.resetPassword(clean);
      } catch (_) {}
    }
    return null;
  }

  Future<void> updateProfile({String? nickname, AvatarId? avatarId}) async {
    final user = _currentUser;
    if (user == null) return;
    final updated = user.copyWith(
      nickname: nickname?.trim().isNotEmpty == true ? nickname!.trim() : user.nickname,
      avatarId: avatarId ?? user.avatarId,
    );
    _currentUser = updated;
    await _syncUserEverywhere(updated);
    notifyListeners();
  }

  Future<void> _syncUserEverywhere(UserProfile updated) async {
    await _persistence.saveCurrentUser(updated);
    final idx = _accounts.indexWhere((a) => a.profile.id == updated.id);
    if (idx >= 0) {
      final list = [..._accounts];
      list[idx] = StoredAccount(profile: updated, password: list[idx].password);
      _accounts = list;
      await _persistence.saveAccounts(_accounts);
    }
    final table = activeTable;
    if (table != null) {
      final pIdx = table.players.indexWhere((p) => p.id == updated.id);
      if (pIdx >= 0) {
        final players = [...table.players];
        players[pIdx] = players[pIdx].copyWith(
          nickname: updated.nickname,
          avatarId: updated.avatarId,
        );
        await _saveTable(table.copyWith(players: players));
      }
    }
  }

  Future<void> logout() async {
    await SupabaseService.instance.signOut();
    _currentUser = null;
    _authView = AuthView.welcome;
    _activeGame = null;
    _showTableSummary = false;
    await _persistence.saveCurrentUser(null);
    notifyListeners();
  }

  Future<void> _handlePendingInviteAfterAuth() async {
    final code = _pendingInviteCode;
    if (code != null && code.length == 4) {
      _pendingInviteCode = null;
      final res = await joinTableByCode(code, silentIfMissing: true);
      if (res == null) {
        // Also let user know
        _currentTab = AppTab.mesa;
      }
    }
  }

  // Table Management
  String _generateTableCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    String code;
    do {
      code = List.generate(4, (_) => chars[_rand.nextInt(chars.length)]).join();
    } while (_tables.containsKey(code));
    return code;
  }

  Future<GameTable> createTable({
    required String name,
    required TableIntensity intensity,
    required TableMode mode,
    required bool trackDrinks,
  }) async {
    final user = _currentUser!;
    final code = _generateTableCode();
    final cleanName = name.trim().isEmpty ? 'Sábado de previa' : name.trim();
    final hostPlayer = Player(
      id: user.id,
      nickname: user.nickname,
      avatarId: user.avatarId,
      ready: true,
      score: 0,
      drinks: 0,
      isHost: true,
    );

    final table = GameTable(
      id: 'tbl_${DateTime.now().millisecondsSinceEpoch}',
      code: code,
      name: cleanName,
      hostId: user.id,
      mode: mode,
      intensity: intensity,
      trackDrinks: trackDrinks,
      status: TableStatus.lobby,
      activeTurnPlayerId: hostPlayer.id,
      players: [hostPlayer],
      createdAt: DateTime.now(),
    );

    await _saveTable(table);
    _activeTableCode = table.code;
    await _persistence.saveActiveTableCode(table.code);
    _showTableSummary = false;
    _activeGame = null;
    _currentTab = AppTab.mesa;

    if (mode == TableMode.online) {
      _startOnlineSync(table.code);
    }

    SoundService.instance.play(PreviaSfx.turnBell);
    showToast('Mesa $code creada');
    notifyListeners();
    return table;
  }

  Future<String?> joinTableByCode(String rawCode, {bool silentIfMissing = false}) async {
    final code = rawCode.trim().toUpperCase();
    if (code.length != 4) {
      return 'El código de mesa debe tener exactamente 4 caracteres.';
    }

    GameTable? found = _tables[code];
    if (found == null && SupabaseService.instance.isReady) {
      found = await SupabaseService.instance.fetchOnlineTableByCode(code);
    }

    if (found == null) {
      if (silentIfMissing) return 'Mesa $code no encontrada.';
      if (!SupabaseService.instance.isReady) {
        return 'No se encontró la mesa $code en este dispositivo. Para unirte entre iPhone y Android, la app debe compilarse con SUPABASE_URL y SUPABASE_ANON_KEY.';
      }
      return 'No existe una mesa activa en línea con el código $code. Verifica que el anfitrión haya elegido el modo EN LÍNEA.';
    }
    if (found.status == TableStatus.closed) {
      return 'La mesa $code ya fue cerrada.';
    }
    if (found.players.length >= 12) {
      return 'La mesa $code alcanzó el máximo de 12 jugadores.';
    }

    final user = _currentUser;
    if (user != null && !found.players.any((p) => p.id == user.id)) {
      final newPlayer = Player(
        id: user.id,
        nickname: user.nickname,
        avatarId: user.avatarId,
        ready: true,
        isHost: false,
      );
      found = found.copyWith(players: [...found.players, newPlayer]);
    }

    await _saveTable(found);
    _activeTableCode = found.code;
    await _persistence.saveActiveTableCode(found.code);
    _showTableSummary = false;
    _currentTab = AppTab.mesa;

    if (found.mode == TableMode.online) {
      _startOnlineSync(found.code);
      if (found.status == TableStatus.playing && found.currentGame != null) {
        _activeGame = found.currentGame;
        _currentTab = AppTab.juegos;
      }
    }

    SoundService.instance.play(PreviaSfx.turnBell);
    showToast('Te uniste a ${found.name} ($code)');
    notifyListeners();
    return null;
  }

  void _startOnlineSync(String code) {
    SupabaseService.instance.subscribeToTable(code, _onRemoteTableUpdate);
    final myId = _currentUser?.id;
    if (myId != null) {
      WebRtcRoomService.instance.joinRoom(roomCode: code, myId: myId);
    }
    _onlinePollTimer?.cancel();
    _onlinePollTimer = Timer.periodic(const Duration(milliseconds: 2500), (_) async {
      if (_activeTableCode != code || !SupabaseService.instance.isReady) return;
      final remote = await SupabaseService.instance.fetchOnlineTableByCode(code);
      if (remote != null && _activeTableCode == code) {
        _onRemoteTableUpdate(remote);
      }
    });
  }

  Future<void> _stopOnlineSync() async {
    _onlinePollTimer?.cancel();
    _onlinePollTimer = null;
    await WebRtcRoomService.instance.leaveRoom();
    await SupabaseService.instance.unsubscribeTable();
  }

  void _onRemoteTableUpdate(GameTable updated) {
    _tables = {..._tables, updated.code: updated};
    _persistence.saveTables(_tables);

    if (updated.code == _activeTableCode && updated.mode == TableMode.online) {
      if (updated.status == TableStatus.playing && updated.currentGame != null) {
        if (_activeGame != updated.currentGame) {
          _activeGame = updated.currentGame;
          _showTableSummary = false;
          _currentTab = AppTab.juegos;
        }
      } else if (updated.status == TableStatus.lobby) {
        if (_activeGame != null) {
          _activeGame = null;
        }
      }
    }

    notifyListeners();
  }

  Future<void> leaveActiveTableView() async {
    _activeTableCode = null;
    _showTableSummary = false;
    _activeGame = null;
    await _persistence.saveActiveTableCode(null);
    await _stopOnlineSync();
    notifyListeners();
  }

  Future<String?> addLocalPlayer({
    required String nickname,
    required AvatarId avatarId,
  }) async {
    final table = activeTable;
    if (table == null) return 'No hay mesa activa.';
    final clean = nickname.trim();
    if (clean.length < 2) return 'Escribe un nombre de al menos 2 letras.';
    if (table.players.length >= 12) return 'Máximo 12 jugadores por mesa.';
    if (table.players.any((p) => p.nickname.toLowerCase() == clean.toLowerCase())) {
      return 'Ya hay un jugador llamado $clean en la mesa.';
    }

    final player = Player(
      id: 'p_${DateTime.now().millisecondsSinceEpoch}_${_rand.nextInt(999)}',
      nickname: clean,
      avatarId: avatarId,
      ready: true,
      isHost: false,
    );
    await _saveTable(table.copyWith(players: [...table.players, player]));
    SoundService.instance.play(PreviaSfx.tap);
    notifyListeners();
    return null;
  }

  Future<void> togglePlayerReady(String playerId) async {
    final table = activeTable;
    if (table == null) return;
    final players = table.players
        .map((p) => p.id == playerId ? p.copyWith(ready: !p.ready) : p)
        .toList();
    SoundService.instance.play(PreviaSfx.tap);
    await _saveTable(table.copyWith(players: players));
    notifyListeners();
  }

  Future<void> setTableMode(TableMode mode) async {
    final table = activeTable;
    if (table == null) {
      await createTable(
        name: mode == TableMode.online ? 'Mesa en línea' : 'Mesa presencial',
        intensity: TableIntensity.normal,
        mode: mode,
        trackDrinks: true,
      );
      return;
    }
    if (table.mode == mode) return;
    final updated = table.copyWith(mode: mode);
    await _saveTable(updated);
    if (mode == TableMode.online) {
      _startOnlineSync(table.code);
      showToast('Modo EN LÍNEA activo · ya puedes activar cámara y compartir el enlace');
    } else {
      await _stopOnlineSync();
      showToast('Modo LOCAL activo · juegan pasando 1 celular');
    }
    notifyListeners();
  }

  Future<void> togglePlayerCamera(String playerId) async {
    final table = activeTable;
    if (table == null) return;
    final players = table.players
        .map((p) => p.id == playerId ? p.copyWith(cameraOn: !p.cameraOn) : p)
        .toList();
    await _saveTable(table.copyWith(players: players));
    final toggled = players.firstWhere((p) => p.id == playerId);
    showToast(
      toggled.cameraOn
          ? 'Cámara activada para ${toggled.nickname}'
          : 'Cámara apagada para ${toggled.nickname}',
    );
    notifyListeners();
  }

  Future<void> togglePlayerMic(String playerId) async {
    final table = activeTable;
    if (table == null) return;
    final players = table.players
        .map((p) => p.id == playerId ? p.copyWith(micOn: !p.micOn) : p)
        .toList();
    await _saveTable(table.copyWith(players: players));
    final toggled = players.firstWhere((p) => p.id == playerId);
    showToast(
      toggled.micOn
          ? 'Micrófono encendido (${toggled.nickname})'
          : 'Micrófono silenciado (${toggled.nickname})',
    );
    notifyListeners();
  }

  Future<void> kickPlayer(String playerId) async {
    final table = activeTable;
    if (table == null) return;
    if (playerId == table.hostId) return;
    final remaining = table.players.where((p) => p.id != playerId).toList();
    String? nextTurn = table.activeTurnPlayerId;
    if (nextTurn == playerId && remaining.isNotEmpty) {
      nextTurn = remaining.first.id;
    }
    await _saveTable(table.copyWith(
      players: remaining,
      activeTurnPlayerId: nextTurn,
    ));
    showToast('Jugador retirado de la mesa');
    notifyListeners();
  }

  Future<void> setTurnPlayer(String playerId) async {
    final table = activeTable;
    if (table == null) return;
    await _saveTable(table.copyWith(activeTurnPlayerId: playerId));
    SoundService.instance.play(PreviaSfx.turnBell);
    notifyListeners();
  }

  Future<void> advanceTurn({bool reverse = false}) async {
    final table = activeTable;
    if (table == null || table.players.isEmpty) return;
    final idx = table.players.indexWhere((p) => p.id == table.activeTurnPlayerId);
    final currentIdx = idx < 0 ? 0 : idx;
    final step = reverse ? -1 : 1;
    final nextIdx = (currentIdx + step + table.players.length) % table.players.length;
    await _saveTable(
      table.copyWith(activeTurnPlayerId: table.players[nextIdx].id),
    );
    notifyListeners();
  }

  Future<void> addPlayerDrink(String playerId, int delta) async {
    final table = activeTable;
    if (table == null) return;
    final players = table.players.map((p) {
      if (p.id != playerId) return p;
      final next = math.max(0, p.drinks + delta);
      return p.copyWith(drinks: next);
    }).toList();
    await _saveTable(table.copyWith(players: players));
    notifyListeners();
  }

  Future<void> addPlayerScore(String playerId, int delta) async {
    final table = activeTable;
    if (table == null) return;
    final players = table.players.map((p) {
      if (p.id != playerId) return p;
      final next = math.max(0, p.score + delta);
      return p.copyWith(score: next);
    }).toList();
    await _saveTable(table.copyWith(players: players));

    // Update logged user's best score if applicable
    final user = _currentUser;
    if (user != null && playerId == user.id) {
      final updatedPlayer = players.firstWhere((p) => p.id == user.id);
      if (updatedPlayer.score > user.stats.bestScore) {
        final nextUser = user.copyWith(
          stats: user.stats.copyWith(bestScore: updatedPlayer.score),
        );
        _currentUser = nextUser;
        await _syncUserEverywhere(nextUser);
      }
    }
    notifyListeners();
  }

  Future<void> launchGame(GameId gameId) async {
    GameTable? table = activeTable;
    if (table != null && table.mode == TableMode.online && !isActiveTableHost) {
      showToast(
        'Solo el anfitrión puede elegir el juego en modo en línea.',
        isError: true,
      );
      return;
    }

    // Auto-create an instant local quick table so players never hit a wall
    table ??= await createTable(
      name: 'Mesa Rápida',
      intensity: TableIntensity.normal,
      mode: TableMode.local,
      trackDrinks: true,
    );

    final updated = table.copyWith(
      status: TableStatus.playing,
      currentGame: gameId,
      gameState: const {},
      activeTurnPlayerId: table.activeTurnPlayerId ??
          (table.players.isNotEmpty ? table.players.first.id : null),
    );
    await _saveTable(updated);
    _activeGame = gameId;
    _showTableSummary = false;
    _currentTab = AppTab.juegos;

    // Increment games stat
    final user = _currentUser;
    if (user != null) {
      final nextUser = user.copyWith(
        stats: user.stats.copyWith(games: user.stats.games + 1),
      );
      _currentUser = nextUser;
      await _syncUserEverywhere(nextUser);
    }

    SoundService.instance.play(PreviaSfx.turnBell);
    notifyListeners();
  }

  Future<void> rematchTable() async {
    final table = activeTable;
    if (table == null) return;
    final resetPlayers =
        table.players.map((p) => p.copyWith(score: 0, drinks: 0)).toList();
    await _saveTable(table.copyWith(
      players: resetPlayers,
      status: TableStatus.lobby,
      clearCurrentGame: true,
      activeTurnPlayerId: resetPlayers.isNotEmpty ? resetPlayers.first.id : null,
    ));
    _showTableSummary = false;
    SoundService.instance.play(PreviaSfx.turnBell);
    showToast('Marcadores reiniciados. ¡Revancha!');
    notifyListeners();
  }

  Future<void> closeTable() async {
    final table = activeTable;
    if (table == null) return;

    final sorted = [...table.players]..sort((a, b) => b.score.compareTo(a.score));
    final winnerId = sorted.isNotEmpty ? sorted.first.id : '';
    final topScore = sorted.isNotEmpty ? sorted.first.score : 0;

    final entry = MatchHistoryEntry(
      tableId: table.id,
      name: table.name,
      date: DateTime.now(),
      winnerId: winnerId,
      scoreboard: sorted,
    );

    _history = [entry, ..._history];
    await _persistence.saveHistory(_history);

    final closed = table.copyWith(status: TableStatus.closed, clearCurrentGame: true);
    await _saveTable(closed);

    _activeTableCode = null;
    _activeGame = null;
    _showTableSummary = false;
    _currentTab = AppTab.mesa;
    await _persistence.saveActiveTableCode(null);
    await _stopOnlineSync();

    final user = _currentUser;
    if (user != null) {
      final userRow = sorted.where((p) => p.id == user.id);
      final userScore = userRow.isNotEmpty ? userRow.first.score : 0;
      final best = math.max(user.stats.bestScore, math.max(userScore, topScore == userScore ? userScore : 0));
      final nextUser = user.copyWith(
        stats: user.stats.copyWith(
          tables: user.stats.tables + 1,
          bestScore: best,
        ),
      );
      _currentUser = nextUser;
      await _syncUserEverywhere(nextUser);
    }

    SoundService.instance.play(PreviaSfx.turnBell);
    showToast('Mesa guardada en el historial');
    notifyListeners();
  }

  Future<void> updateGameState(
    Map<String, dynamic> patch, {
    bool replace = false,
  }) async {
    final table = activeTable;
    if (table == null) return;
    final nextState = replace ? patch : {...table.gameState, ...patch};
    await _saveTable(table.copyWith(gameState: nextState));
    notifyListeners();
  }

  Future<void> _saveTable(GameTable table) async {
    _tables = {..._tables, table.code: table};
    await _persistence.saveTables(_tables);
    if (table.mode == TableMode.online) {
      final err = await SupabaseService.instance.upsertOnlineTable(table);
      if (err != null) {
        showToast('No se pudo sincronizar la sala en línea: $err', isError: true);
      }
    }
  }

  // Custom Decks Editors
  Future<void> updateToddysRule(String rank, String rule) async {
    final nextMap = Map<String, String>.from(_decks.toddysRules);
    nextMap[rank] = rule.trim();
    _decks = _decks.copyWith(toddysRules: nextMap);
    await _persistence.saveDecks(_decks);
    notifyListeners();
  }

  Future<void> resetToddysRules() async {
    _decks = _decks.copyWith(
      toddysRules: Map<String, String>.from(DefaultDecksData.toddysRules),
    );
    await _persistence.saveDecks(_decks);
    showToast('Reglas de Toddys restauradas');
    notifyListeners();
  }

  Future<void> addCulturaTopic(String text, TableIntensity intensity) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final prompt = DeckPrompt(
      id: 'c_cust_${DateTime.now().millisecondsSinceEpoch}',
      text: clean,
      intensity: intensity,
      isCustom: true,
    );
    _decks = _decks.copyWith(
      culturaTopics: [prompt, ..._decks.culturaTopics],
    );
    await _persistence.saveDecks(_decks);
    showToast('Tema agregado a Cultura Chupística');
    notifyListeners();
  }

  Future<void> removeCulturaTopic(String id) async {
    if (_decks.culturaTopics.length <= 1) {
      showToast('Debe quedar al menos 1 tema.', isError: true);
      return;
    }
    _decks = _decks.copyWith(
      culturaTopics: _decks.culturaTopics.where((e) => e.id != id).toList(),
    );
    await _persistence.saveDecks(_decks);
    notifyListeners();
  }

  Future<void> addYoNuncaPrompt(String text, TableIntensity intensity) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final formatted = clean.toLowerCase().startsWith('yo nunca')
        ? clean
        : 'Yo nunca $clean';
    final prompt = DeckPrompt(
      id: 'y_cust_${DateTime.now().millisecondsSinceEpoch}',
      text: formatted,
      intensity: intensity,
      isCustom: true,
    );
    _decks = _decks.copyWith(
      yoNuncaPrompts: [prompt, ..._decks.yoNuncaPrompts],
    );
    await _persistence.saveDecks(_decks);
    showToast('Frase agregada a Yo Nunca');
    notifyListeners();
  }

  Future<void> removeYoNuncaPrompt(String id) async {
    if (_decks.yoNuncaPrompts.length <= 1) {
      showToast('Debe quedar al menos 1 frase.', isError: true);
      return;
    }
    _decks = _decks.copyWith(
      yoNuncaPrompts: _decks.yoNuncaPrompts.where((e) => e.id != id).toList(),
    );
    await _persistence.saveDecks(_decks);
    notifyListeners();
  }

  Future<void> addRouletteSlice(RouletteSlice slice) async {
    _decks = _decks.copyWith(
      rouletteSlices: [..._decks.rouletteSlices, slice],
    );
    await _persistence.saveDecks(_decks);
    notifyListeners();
  }

  Future<void> updateRouletteSlice(RouletteSlice slice) async {
    _decks = _decks.copyWith(
      rouletteSlices: _decks.rouletteSlices
          .map((s) => s.id == slice.id ? slice : s)
          .toList(),
    );
    await _persistence.saveDecks(_decks);
    notifyListeners();
  }

  Future<void> removeRouletteSlice(String id) async {
    if (_decks.rouletteSlices.length <= 2) {
      showToast('La ruleta necesita al menos 2 gajos.', isError: true);
      return;
    }
    _decks = _decks.copyWith(
      rouletteSlices: _decks.rouletteSlices.where((s) => s.id != id).toList(),
    );
    await _persistence.saveDecks(_decks);
    notifyListeners();
  }

  Future<void> resetRouletteSlices() async {
    _decks = _decks.copyWith(
      rouletteSlices: List<RouletteSlice>.from(DefaultDecksData.rouletteSlices),
    );
    await _persistence.saveDecks(_decks);
    showToast('Gajos de ruleta restaurados');
    notifyListeners();
  }
}
