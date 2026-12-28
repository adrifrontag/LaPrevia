import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../models/models.dart';
import '../../services/sound_service.dart';
import '../../state/app_state.dart';
import '../../theme/previa_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/ink_icons.dart';
import '../../widgets/printed_cards.dart';
import '../../widgets/printed_dialogs.dart';
import '../../widgets/tactile_controls.dart';

enum _CachoPlayMode { individual, parejasSobre, parejasObligados }

class _CachoTeam {
  const _CachoTeam({
    required this.id,
    required this.title,
    required this.members,
  });

  final String id;
  final String title;
  final List<Player> members;
}

class CachoAlalayScreen extends StatefulWidget {
  const CachoAlalayScreen({super.key});

  @override
  State<CachoAlalayScreen> createState() => _CachoAlalayScreenState();
}

class _CachoAlalayScreenState extends State<CachoAlalayScreen>
    with SingleTickerProviderStateMixin {
  final math.Random _rand = math.Random();
  late final AnimationController _rollCtrl;

  final List<int> _dice = [5, 5, 3, 2, 5];
  final List<int> _previewSpinDice = [1, 2, 3, 4, 5];
  final List<double> _dieSeeds = [0.0, 1.3, 2.7, 4.1, 5.4];
  List<bool> _inCup = [true, true, true, true, true];
  final TextEditingController _nameCtrl = TextEditingController();
  int _rollsLeft = 2;
  int _flipsLeft = 2;
  bool _flipMode = false;
  bool _crossOutMode = false;
  bool _sobreMode = false;
  bool _tapado = false;
  bool _peeking = false;
  bool _isShakingCup = false;
  bool _flippedThisTurn = false;
  bool _matchStarted = false;
  _CachoPlayMode _playMode = _CachoPlayMode.individual;
  int _activeTeamIdx = 0;
  int _activeMemberIdx = 0;
  bool _firstPartnerScoredDirect = false;
  ({CachoCategory cat, int score, String playerName})? _pendingSobre;
  final Set<String> _enabledPlayerIds = {};
  String? _dormidaWinnerId;

  // PlayerId or TeamId -> { CachoCategory: int } (0 = crossed out, >0 = score)
  final Map<String, Map<CachoCategory, int>> _sheets = {};
  String? _viewedSheetPlayerId;
  int _lastSyncedCachoSeq = 0;
  int _lastSyncedRollSeq = 0;

  Future<void> _syncCachoOnline({bool bumpRoll = false}) async {
    final state = context.read<AppState>();
    final table = state.activeTable;
    if (table == null || table.mode != TableMode.online) return;
    final nextSeq = ((table.gameState['cachoSeq'] as int?) ?? 0) + 1;
    final nextRoll = ((table.gameState['rollSeq'] as int?) ?? 0) + (bumpRoll ? 1 : 0);
    _lastSyncedCachoSeq = nextSeq;
    _lastSyncedRollSeq = nextRoll;

    final serializedSheets = <String, Map<String, int>>{};
    for (final entry in _sheets.entries) {
      serializedSheets[entry.key] = {
        for (final cell in entry.value.entries) cell.key.name: cell.value,
      };
    }

    await state.updateGameState({
      'cachoSeq': nextSeq,
      'rollSeq': nextRoll,
      'matchStarted': _matchStarted,
      'enabledIds': _enabledPlayerIds.toList(),
      'dice': List<int>.from(_dice),
      'rollsLeft': _rollsLeft,
      'flipsLeft': _flipsLeft,
      'flippedThisTurn': _flippedThisTurn,
      'playMode': _playMode.name,
      'activeTeamIdx': _activeTeamIdx,
      'activeMemberIdx': _activeMemberIdx,
      'dormidaWinnerId': _dormidaWinnerId,
      'viewedSheetPlayerId': _viewedSheetPlayerId,
      'sheets': serializedSheets,
    });
  }

  void _applyRemoteCachoState(GameTable table) {
    if (table.mode != TableMode.online) return;
    final gs = table.gameState;
    final seq = (gs['cachoSeq'] as int?) ?? 0;
    if (seq == 0 || seq == _lastSyncedCachoSeq) return;

    final rollSeq = (gs['rollSeq'] as int?) ?? 0;
    final shouldAnimateRoll = rollSeq > _lastSyncedRollSeq;
    _lastSyncedCachoSeq = seq;
    _lastSyncedRollSeq = rollSeq;

    final remoteDice = (gs['dice'] as List?)?.whereType<num>().map((e) => e.toInt()).toList();
    if (remoteDice != null && remoteDice.length == 5) {
      for (int i = 0; i < 5; i++) {
        _dice[i] = remoteDice[i];
      }
    }
    _matchStarted = (gs['matchStarted'] as bool?) ?? _matchStarted;
    final remoteEnabled = (gs['enabledIds'] as List?)?.map((e) => e.toString()).toList();
    if (remoteEnabled != null) {
      _enabledPlayerIds
        ..clear()
        ..addAll(remoteEnabled);
    }
    _rollsLeft = (gs['rollsLeft'] as int?) ?? _rollsLeft;
    _flipsLeft = (gs['flipsLeft'] as int?) ?? _flipsLeft;
    _flippedThisTurn = (gs['flippedThisTurn'] as bool?) ?? _flippedThisTurn;
    final modeName = gs['playMode'] as String?;
    if (modeName != null) {
      for (final m in _CachoPlayMode.values) {
        if (m.name == modeName) _playMode = m;
      }
    }
    _activeTeamIdx = (gs['activeTeamIdx'] as int?) ?? _activeTeamIdx;
    _activeMemberIdx = (gs['activeMemberIdx'] as int?) ?? _activeMemberIdx;
    _dormidaWinnerId = gs['dormidaWinnerId'] as String?;
    _viewedSheetPlayerId = gs['viewedSheetPlayerId'] as String?;

    final rawSheets = gs['sheets'];
    if (rawSheets is Map) {
      _sheets.clear();
      for (final entry in rawSheets.entries) {
        final playerMap = <CachoCategory, int>{};
        if (entry.value is Map) {
          for (final cell in (entry.value as Map).entries) {
            for (final cat in CachoCategory.values) {
              if (cat.name == cell.key.toString() && cell.value is num) {
                playerMap[cat] = (cell.value as num).toInt();
              }
            }
          }
        }
        _sheets[entry.key.toString()] = playerMap;
      }
      _ensurePlayerSheets();
    }

    if (shouldAnimateRoll) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_rollCtrl.isAnimating) {
          _rollCtrl.forward(from: 0);
        }
      });
    }
  }

  bool get _isPairsMode => _playMode != _CachoPlayMode.individual;
  bool get _isSobreMode => _playMode == _CachoPlayMode.parejasSobre;

  List<_CachoTeam> _buildTeams(List<Player> players) {
    if (players.isEmpty) return const [];
    final teams = <_CachoTeam>[];
    for (int i = 0; i < players.length; i += 2) {
      final members = players.sublist(i, math.min(i + 2, players.length));
      final names = members.map((m) => m.nickname).join(' & ');
      teams.add(_CachoTeam(
        id: 'team_${teams.length}',
        title: 'P${teams.length + 1}: $names',
        members: members,
      ));
    }
    return teams;
  }

  String _activeSheetId(GameTable? table) {
    if (table == null) return '';
    if (!_isPairsMode) return table.activePlayer.id;
    final teams = _buildTeams(table.players);
    if (teams.isEmpty) return table.activePlayer.id;
    return teams[_activeTeamIdx % teams.length].id;
  }

  Player? _currentThrower(GameTable? table) {
    if (table == null || table.players.isEmpty) return null;
    if (!_isPairsMode) return table.activePlayer;
    final teams = _buildTeams(table.players);
    if (teams.isEmpty) return table.activePlayer;
    final team = teams[_activeTeamIdx % teams.length];
    return team.members[_activeMemberIdx % team.members.length];
  }

  @override
  void initState() {
    super.initState();
    _rollCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1180),
    )..addListener(() {
        // Randomize tumbling faces while the dice scatter out of the cup
        if (_rollCtrl.value > 0.60 && _rollCtrl.value < 0.90) {
          for (int i = 0; i < 5; i++) {
            if (_inCup[i]) {
              _previewSpinDice[i] = _rand.nextInt(6) + 1;
            }
          }
        }
      });

    final state = context.read<AppState>();
    _tapado = state.settings.cachoTapadoDefault;
    _ensurePlayerSheets();
  }

  @override
  void dispose() {
    _rollCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  void _ensurePlayerSheets() {
    final table = context.read<AppState>().activeTable;
    if (table == null) return;
    if (_isPairsMode) {
      final teams = _buildTeams(table.players);
      for (final team in teams) {
        _sheets.putIfAbsent(team.id, () => {});
      }
      if (teams.isNotEmpty) {
        _viewedSheetPlayerId ??= teams.first.id;
      }
    } else {
      for (final player in table.players) {
        _sheets.putIfAbsent(player.id, () => {});
      }
      _viewedSheetPlayerId ??= table.activePlayer.id;
    }
  }

  bool get _hasRolledAtLeastOnce => _rollsLeft < 2;
  bool get _isDeMano => _rollsLeft == 1 && !_flippedThisTurn;
  bool get _canFlipThisThrow => _hasRolledAtLeastOnce && _rollsLeft == 0;

  bool _canActThisTurn(AppState state, GameTable? table, Player? activePlayer) {
    if (table == null || table.mode != TableMode.online || state.currentUser == null) {
      return true;
    }
    return activePlayer?.id == state.currentUser!.id;
  }

  Future<void> _addQuickPlayer() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    final state = context.read<AppState>();
    final nextAvatar = AvatarId.values[
      (state.activeTable?.players.length ?? 0) % AvatarId.values.length
    ];
    final err = await state.addLocalPlayer(nickname: name, avatarId: nextAvatar);
    if (err != null) {
      state.showToast(err, isError: true);
    } else {
      _nameCtrl.clear();
      SoundService.instance.play(PreviaSfx.tap);
    }
  }

  Future<void> _rollDice() async {
    final state = context.read<AppState>();
    final table = state.activeTable;
    final activePlayer = _currentThrower(table) ?? table?.activePlayer;
    if (!_canActThisTurn(state, table, activePlayer)) {
      state.showToast(
        'Es el turno de ${activePlayer?.nickname ?? 'otro jugador'}.',
        isError: true,
      );
      return;
    }
    if (!_matchStarted) {
      context.read<AppState>().showToast(
        'Primero habilítense tomando un sorbo del vaso.',
        isError: true,
      );
      return;
    }
    if (_rollsLeft <= 0 || _dormidaWinnerId != null || _rollCtrl.isAnimating) {
      return;
    }

    if (_hasRolledAtLeastOnce && !_inCup.any((e) => e)) {
      context.read<AppState>().showToast(
        'Toca los dados que quieres meter al cubilete (o anota directo).',
        isError: true,
      );
      return;
    }

    setState(() {
      _flipMode = false;
      _crossOutMode = false;
      _isShakingCup = true;
      if (!_hasRolledAtLeastOnce) {
        _inCup = [true, true, true, true, true];
      }
      _rollsLeft--;
      for (int i = 0; i < 5; i++) {
        if (_inCup[i]) {
          _dice[i] = _rand.nextInt(6) + 1;
          _dieSeeds[i] = _rand.nextDouble() * 6.28;
        }
      }
    });

    SoundService.instance.play(PreviaSfx.diceShake);

    // Phase 0 (0..210ms): dados seleccionados entran al cubilete
    // Phase 1 (210..520ms): agita boca arriba
    // Phase 2 (520..710ms): gira boca abajo y golpea la mesa
    Future.delayed(const Duration(milliseconds: 560), () {
      if (!mounted) return;
      SoundService.instance.play(PreviaSfx.cupSlam);
    });

    // Phase 3 (710..1180ms): levanta / caen los dados
    Future.delayed(const Duration(milliseconds: 710), () {
      if (!mounted) return;
      setState(() => _isShakingCup = false);
      SoundService.instance.play(PreviaSfx.diceLand);
    });

    await _rollCtrl.forward(from: 0);
    if (!mounted) return;
    setState(() {
      _inCup = [false, false, false, false, false];
    });
    await _syncCachoOnline(bumpRoll: true);
  }

  void _onTapDie(int index) {
    final state = context.read<AppState>();
    final table = state.activeTable;
    final activePlayer = _currentThrower(table) ?? table?.activePlayer;
    if (!_canActThisTurn(state, table, activePlayer)) {
      state.showToast(
        'Solo ${activePlayer?.nickname ?? 'el jugador del turno'} puede tocar los dados.',
        isError: true,
      );
      return;
    }
    if (!_hasRolledAtLeastOnce || _dormidaWinnerId != null || _rollCtrl.isAnimating) {
      return;
    }
    if (_tapado && !_peeking) return;

    if (_flipMode) {
      if (!_canFlipThisThrow) {
        setState(() => _flipMode = false);
        context.read<AppState>().showToast(
          'Recién puedes voltear dados en el segundo tiro.',
          isError: true,
        );
        return;
      }
      if (_flipsLeft <= 0) {
        context.read<AppState>().showToast('Ya usaste tus 2 volteos del turno.', isError: true);
        return;
      }
      setState(() {
        _dice[index] = 7 - _dice[index];
        _inCup[index] = false;
        _flipsLeft--;
        _flippedThisTurn = true;
        if (_flipsLeft == 0) _flipMode = false;
      });
      SoundService.instance.play(PreviaSfx.diceLand);
      _syncCachoOnline();
    } else {
      if (_rollsLeft <= 0) {
        context.read<AppState>().showToast(
          'Ya no quedan tiros. Usa VOLTEAR o anota tu jugada.',
          isError: true,
        );
        return;
      }
      setState(() {
        _inCup[index] = !_inCup[index];
      });
      SoundService.instance.play(PreviaSfx.tap);
    }
  }

  static bool _matchesFigure(CachoCategory cat, List<int> dice) {
    final counts = <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0};
    for (final d in dice) {
      counts[d] = (counts[d] ?? 0) + 1;
    }
    switch (cat) {
      case CachoCategory.escalera:
        final sorted = [...dice]..sort();
        final s = sorted.join();
        return s == '12345' || s == '23456' || s == '13456';
      case CachoCategory.full:
        final vals = counts.values.where((v) => v > 0).toList()..sort();
        return vals.length == 2 && vals[0] == 2 && vals[1] == 3;
      case CachoCategory.poker:
        return counts.values.any((v) => v >= 4);
      case CachoCategory.grande:
      case CachoCategory.grande2:
        return counts.values.any((v) => v == 5);
      default:
        return false;
    }
  }

  ({int score, int flipsUsed}) _figureWithAutoFlip(CachoCategory cat) {
    int basePts(int flips) {
      final deMano = _isDeMano && flips == 0;
      switch (cat) {
        case CachoCategory.escalera:
          return deMano ? 25 : 20;
        case CachoCategory.full:
          return deMano ? 35 : 30;
        case CachoCategory.poker:
          return deMano ? 45 : 40;
        case CachoCategory.grande:
          return deMano ? 100 : 50;
        case CachoCategory.grande2:
          return 100;
        default:
          return 0;
      }
    }

    final effectiveFlips = _canFlipThisThrow ? _flipsLeft : 0;

    // 0 flips first (preserves De Mano / Dormida bonus)
    if (_matchesFigure(cat, _dice)) {
      return (score: basePts(0), flipsUsed: 0);
    }

    // 1 flip (only on 2nd throw)
    if (effectiveFlips >= 1) {
      for (int i = 0; i < 5; i++) {
        final copy = [..._dice];
        copy[i] = 7 - copy[i];
        if (_matchesFigure(cat, copy)) {
          return (score: basePts(1), flipsUsed: 1);
        }
      }
    }

    // 2 flips (only on 2nd throw)
    if (effectiveFlips >= 2) {
      for (int i = 0; i < 5; i++) {
        for (int j = i + 1; j < 5; j++) {
          final copy = [..._dice];
          copy[i] = 7 - copy[i];
          copy[j] = 7 - copy[j];
          if (_matchesFigure(cat, copy)) {
            return (score: basePts(2), flipsUsed: 2);
          }
        }
      }
    }

    return (score: 0, flipsUsed: 0);
  }

  ({int score, int flipsUsed}) _calculateScoreDetail(CachoCategory cat) {
    if (!_hasRolledAtLeastOnce) return (score: 0, flipsUsed: 0);
    final counts = <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0};
    for (final d in _dice) {
      counts[d] = (counts[d] ?? 0) + 1;
    }
    final effectiveFlips = _canFlipThisThrow ? _flipsLeft : 0;

    int scoreNumberWithAutoFlip(int targetFace) {
      final oppositeFace = 7 - targetFace;
      final base = counts[targetFace]!;
      final canFlip = math.min(effectiveFlips, counts[oppositeFace]!);
      return (base + canFlip) * targetFace;
    }

    int flipsUsedForNumber(int targetFace) {
      final oppositeFace = 7 - targetFace;
      return math.min(effectiveFlips, counts[oppositeFace]!);
    }

    switch (cat) {
      case CachoCategory.balas:
        return (score: scoreNumberWithAutoFlip(1), flipsUsed: flipsUsedForNumber(1));
      case CachoCategory.tontos:
        return (score: scoreNumberWithAutoFlip(2), flipsUsed: flipsUsedForNumber(2));
      case CachoCategory.trenes:
        return (score: scoreNumberWithAutoFlip(3), flipsUsed: flipsUsedForNumber(3));
      case CachoCategory.cuadras:
        return (score: scoreNumberWithAutoFlip(4), flipsUsed: flipsUsedForNumber(4));
      case CachoCategory.quinas:
        return (score: scoreNumberWithAutoFlip(5), flipsUsed: flipsUsedForNumber(5));
      case CachoCategory.senas:
        return (score: scoreNumberWithAutoFlip(6), flipsUsed: flipsUsedForNumber(6));
      case CachoCategory.escalera:
      case CachoCategory.full:
      case CachoCategory.poker:
      case CachoCategory.grande:
      case CachoCategory.grande2:
        return _figureWithAutoFlip(cat);
    }
  }

  bool get _isDormida {
    if (!_isDeMano) return false;
    return _dice.every((d) => d == _dice.first);
  }

  Future<void> _recordCategory(CachoCategory cat) async {
    final state = context.read<AppState>();
    final table = state.activeTable;
    if (table == null) return;

    final activePlayer = _currentThrower(table) ?? table.activePlayer;
    if (!_canActThisTurn(state, table, activePlayer)) {
      state.showToast(
        'Solo ${activePlayer.nickname} puede anotar en este turno.',
        isError: true,
      );
      return;
    }
    final targetSheetId = _activeSheetId(table);
    final teams = _isPairsMode ? _buildTeams(table.players) : const <_CachoTeam>[];
    final activeTeam = _isPairsMode && teams.isNotEmpty
        ? teams[_activeTeamIdx % teams.length]
        : null;

    if (_viewedSheetPlayerId != targetSheetId) {
      setState(() => _viewedSheetPlayerId = targetSheetId);
    }

    if (!_hasRolledAtLeastOnce) {
      state.showToast('Primero tira los dados para anotar.', isError: true);
      return;
    }

    final sheet = _sheets.putIfAbsent(targetSheetId, () => {});
    if (sheet.containsKey(cat)) {
      state.showToast('${cat.label} ya fue anotado en esta partida.', isError: true);
      return;
    }

    if (cat == CachoCategory.grande2 && !sheet.containsKey(CachoCategory.grande)) {
      state.showToast('Primero debes anotar Grande antes de Grande 2.', isError: true);
      return;
    }

    final detail = _calculateScoreDetail(cat);
    int pts = _crossOutMode ? 0 : detail.score;

    // En Parejas con "Sobre", el compañero 1 puede guardar su jugada como "Sobre"
    // sin anotarla todavía, esperando el tiro del compañero 2.
    if (_isSobreMode && _activeMemberIdx == 0 && _sobreMode && !_crossOutMode) {
      if (pts == 0) {
        state.showToast(
          'El Sobre debe ser una jugada con puntos (> 0).',
          isError: true,
        );
        return;
      }
      setState(() {
        _pendingSobre = (cat: cat, score: pts, playerName: activePlayer.nickname);
        _sobreMode = false;
        _firstPartnerScoredDirect = false;
        _activeMemberIdx = 1;
        _inCup = [true, true, true, true, true];
        _rollsLeft = 2;
        _flipsLeft = 2;
        _flipMode = false;
        _crossOutMode = false;
        _flippedThisTurn = false;
        _peeking = false;
        _isShakingCup = false;
      });
      SoundService.instance.play(PreviaSfx.turnBell);
      state.showToast(
        'Sobre guardado: ${cat.label} (+$pts). Tira el compañero 2.',
      );
      return;
    }

    final bool wasGrandeOrDormida =
        !_crossOutMode &&
        ((cat == CachoCategory.grande && pts >= 50) ||
            (cat == CachoCategory.grande2 && pts >= 100) ||
            (cat == CachoCategory.grande && _isDormida));
    final bool wasDeManoFigure =
        !_crossOutMode &&
        _isDeMano &&
        detail.flipsUsed == 0 &&
        (cat == CachoCategory.escalera ||
            cat == CachoCategory.full ||
            cat == CachoCategory.poker) &&
        pts > 0;

    if (cat == CachoCategory.grande && _isDormida && !_crossOutMode) {
      pts = 100;
    }

    if (pts == 0 && !_crossOutMode) {
      final confirmTachar = await showPrintedConfirm(
        context,
        title: '¿TACHAR ${cat.label}?',
        message: 'Esta jugada suma 0 puntos con tus dados actuales. ¿Quieres tacharla?',
        confirmLabel: 'TACHAR (0)',
        confirmVariant: TactileVariant.danger,
      );
      if (!confirmTachar || !mounted) return;
    }

    setState(() {
      sheet[cat] = pts;
      if (cat == CachoCategory.grande && _isDormida && pts == 100) {
        _dormidaWinnerId = activePlayer.id;
      }
      _pendingSobre = null;
      _sobreMode = false;
      _inCup = [true, true, true, true, true];
      _rollsLeft = 2;
      _flipsLeft = 2;
      _flipMode = false;
      _crossOutMode = false;
      _flippedThisTurn = false;
      _peeking = false;
      _isShakingCup = false;
    });

    if (pts > 0) {
      await state.addPlayerScore(activePlayer.id, pts);
      SoundService.instance.play(
        (wasGrandeOrDormida || wasDeManoFigure)
            ? PreviaSfx.wheelWin
            : PreviaSfx.turnBell,
      );

      // Classic party rule: if you score De Mano or Grande, everyone else drinks!
      if (wasGrandeOrDormida || wasDeManoFigure) {
        final drinksForOthers = wasGrandeOrDormida ? 2 : 1;
        final others = table.players.where((o) => o.id != activePlayer.id).toList();
        for (final other in others) {
          if (table.trackDrinks) {
            await state.addPlayerDrink(other.id, drinksForOthers);
          }
        }
        final reason = wasGrandeOrDormida
            ? (pts == 100 ? '¡DORMIDA / GRANDE 2!' : '¡GRANDE!')
            : '¡${cat.label} DE MANO!';
        if (mounted && _dormidaWinnerId == null) {
          await _showDeManoDrinksModal(
            scorerName: activePlayer.nickname,
            headline: reason,
            categoryLabel: cat.label,
            drinks: drinksForOthers,
            drinkers: others,
          );
        }
      } else if (detail.flipsUsed > 0 && !_crossOutMode) {
        state.showToast(
          'Anotado +$pts en ${cat.label} (volteo automático)',
        );
      }
    } else {
      SoundService.instance.play(PreviaSfx.tap);
    }

    if (_dormidaWinnerId != null) {
      if (!mounted) return;
      await _showMatchFinishedModal(
        winnerName: activeTeam?.title ?? activePlayer.nickname,
        reason: '¡DORMIDA DE MANO! Victoria automática con 5 iguales en el primer tiro.',
      );
      return;
    }

    final baseCats = CachoCategory.values.where((c) => c != CachoCategory.grande2);
    final allDone = _isPairsMode
        ? teams.every((tm) => baseCats.every((c) => (_sheets[tm.id] ?? {}).containsKey(c)))
        : table.players.every(
            (pl) => baseCats.every((c) => (_sheets[pl.id] ?? {}).containsKey(c)),
          );

    if (allDone) {
      if (_isPairsMode && teams.isNotEmpty) {
        final rankedTeams = [...teams]
          ..sort((a, b) => _sheetTotal(b.id).compareTo(_sheetTotal(a.id)));
        if (!mounted) return;
        await _showMatchFinishedModal(
          winnerName: rankedTeams.first.title,
          reason: 'Libretas completas. Puntaje mayor: ${_sheetTotal(rankedTeams.first.id)} pts.',
        );
      } else {
        final ranked = [...table.players]
          ..sort((a, b) => _sheetTotal(b.id).compareTo(_sheetTotal(a.id)));
        if (!mounted) return;
        await _showMatchFinishedModal(
          winnerName: ranked.first.nickname,
          reason: 'Libretas completas. Puntaje mayor: ${_sheetTotal(ranked.first.id)} pts.',
        );
      }
      return;
    }

    if (_isPairsMode && activeTeam != null) {
      if (_activeMemberIdx == 0 && activeTeam.members.length > 1) {
        setState(() {
          _activeMemberIdx = 1;
          _firstPartnerScoredDirect = true;
          _viewedSheetPlayerId = activeTeam.id;
        });
      } else {
        setState(() {
          _activeMemberIdx = 0;
          _activeTeamIdx = (_activeTeamIdx + 1) % teams.length;
          _firstPartnerScoredDirect = false;
          _pendingSobre = null;
          _viewedSheetPlayerId = teams[_activeTeamIdx].id;
        });
      }
    } else {
      await state.advanceTurn();
      final nextPlayer = state.activeTable?.activePlayer;
      if (mounted) {
        setState(() {
          _viewedSheetPlayerId = nextPlayer?.id;
        });
      }
      if (nextPlayer != null) {
        state.showToast('Turno de ${nextPlayer.nickname} · Mostrando su libreta');
      }
    }
    await _syncCachoOnline();
  }

  Future<void> _usarSobrePendiente() async {
    final sobre = _pendingSobre;
    final state = context.read<AppState>();
    final table = state.activeTable;
    if (sobre == null || table == null) return;

    final teams = _buildTeams(table.players);
    final activeTeam = teams[_activeTeamIdx % teams.length];
    final sheet = _sheets.putIfAbsent(activeTeam.id, () => {});
    final author = activeTeam.members.first;

    setState(() {
      sheet[sobre.cat] = sobre.score;
      _pendingSobre = null;
      _firstPartnerScoredDirect = false;
      _sobreMode = false;
      _inCup = [true, true, true, true, true];
      _rollsLeft = 2;
      _flipsLeft = 2;
      _flipMode = false;
      _crossOutMode = false;
      _flippedThisTurn = false;
      _peeking = false;
      _isShakingCup = false;
      _activeMemberIdx = 0;
      _activeTeamIdx = (_activeTeamIdx + 1) % teams.length;
      _viewedSheetPlayerId = teams[_activeTeamIdx].id;
    });

    await state.addPlayerScore(author.id, sobre.score);
    SoundService.instance.play(PreviaSfx.turnBell);
    state.showToast('Se anotó el Sobre: ${sobre.cat.label} (+${sobre.score}).');
  }

  void _pasarSegundoCompanero() {
    final table = context.read<AppState>().activeTable;
    if (table == null) return;
    final teams = _buildTeams(table.players);
    setState(() {
      _pendingSobre = null;
      _firstPartnerScoredDirect = false;
      _sobreMode = false;
      _inCup = [true, true, true, true, true];
      _rollsLeft = 2;
      _flipsLeft = 2;
      _flipMode = false;
      _crossOutMode = false;
      _flippedThisTurn = false;
      _peeking = false;
      _isShakingCup = false;
      _activeMemberIdx = 0;
      _activeTeamIdx = (_activeTeamIdx + 1) % teams.length;
      _viewedSheetPlayerId = teams[_activeTeamIdx].id;
    });
    SoundService.instance.play(PreviaSfx.tap);
  }

  int _sheetTotal(String playerId) {
    final sheet = _sheets[playerId] ?? {};
    return sheet.values.fold(0, (a, b) => a + b);
  }

  Future<void> _showDeManoDrinksModal({
    required String scorerName,
    required String headline,
    required String categoryLabel,
    required int drinks,
    required List<Player> drinkers,
  }) async {
    await showPrintedSheetDialog<void>(
      context,
      builder: (ctx) {
        final p = PreviaThemeScope.of(ctx);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StampBadge(
              label: headline,
              backgroundColor: p.danger,
              textColor: p.dangerInk,
              fontSize: 16,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            ),
            const SizedBox(height: 10),
            StarTitle(
              text: '¡TODOS TOMAN +$drinks ${drinks == 1 ? 'TRAGO' : 'TRAGOS'}!',
              fontSize: 26,
            ),
            const SizedBox(height: 8),
            Text(
              '$scorerName sacó $categoryLabel sin voltear dados.',
              textAlign: TextAlign.center,
              style: PreviaTypography.body(p.cardText, size: 14.5, weight: FontWeight.w600),
            ),
            if (drinkers.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: drinkers
                    .map(
                      (pl) => StampBadge(
                        label: '${pl.nickname.toUpperCase()} +$drinks',
                        backgroundColor: p.primary,
                        textColor: p.primaryInk,
                        fontSize: 12,
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 16),
            TactileButton(
              label: '¡SALUD! · CONTINUAR',
              variant: TactileVariant.primary,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showMatchFinishedModal({
    required String winnerName,
    required String reason,
  }) async {
    await showPrintedSheetDialog<void>(
      context,
      builder: (ctx) {
        final p = PreviaThemeScope.of(ctx);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const InkCrownBadge(size: 38),
            const SizedBox(height: 6),
            StarTitle(text: 'GANÓ ${winnerName.toUpperCase()}', fontSize: 25),
            const SizedBox(height: 8),
            Text(
              reason,
              textAlign: TextAlign.center,
              style: PreviaTypography.body(p.cardText, size: 14),
            ),
            const SizedBox(height: 16),
            TactileButton(
              label: 'NUEVA PARTIDA DE CACHO',
              variant: TactileVariant.primary,
              onPressed: () {
                Navigator.of(ctx).pop();
                setState(() {
                  _sheets.clear();
                  _ensurePlayerSheets();
                  _dormidaWinnerId = null;
                  _rollsLeft = 2;
                  _flipsLeft = 2;
                  _inCup = [true, true, true, true, true];
                  _matchStarted = false;
                  _enabledPlayerIds.clear();
                  _activeTeamIdx = 0;
                  _activeMemberIdx = 0;
                  _pendingSobre = null;
                  _sobreMode = false;
                  _firstPartnerScoredDirect = false;
                });
              },
            ),
            const SizedBox(height: 8),
            TactileButton(
              label: 'VER TABLA DE LA NOCHE',
              variant: TactileVariant.secondary,
              onPressed: () {
                Navigator.of(ctx).pop();
                context.read<AppState>().openSummary();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _habilitarJugador(Player player, GameTable table, AppState state) async {
    if (_enabledPlayerIds.contains(player.id)) return;
    SoundService.instance.play(PreviaSfx.tap);
    setState(() {
      _enabledPlayerIds.add(player.id);
      if (table.players.every((pl) => _enabledPlayerIds.contains(pl.id))) {
        _matchStarted = true;
      }
    });
    if (table.trackDrinks) {
      await state.addPlayerDrink(player.id, 1);
    }
    if (_matchStarted) {
      SoundService.instance.play(PreviaSfx.turnBell);
    }
    await _syncCachoOnline();
  }

  Future<void> _habilitarTodos(GameTable table, AppState state) async {
    final pending = table.players
        .where((pl) => !_enabledPlayerIds.contains(pl.id))
        .toList();
    setState(() {
      for (final pl in pending) {
        _enabledPlayerIds.add(pl.id);
      }
      _matchStarted = true;
    });
    if (table.trackDrinks) {
      for (final pl in pending) {
        await state.addPlayerDrink(pl.id, 1);
      }
    }
    SoundService.instance.play(PreviaSfx.turnBell);
    await _syncCachoOnline();
  }

  Widget _buildHabilitacionCard(GameTable table, AppState state, PreviaPalette p) {
    return TactileCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              StampBadge(
                label: 'ANTES DE EMPEZAR',
                backgroundColor: p.primary,
                textColor: p.primaryInk,
                fontSize: 11,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'HABILITACIÓN',
                  style: PreviaTypography.display(p.cardText, size: 18),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Cada jugador debe tomar un sorbo del vaso para habilitarse y empezar la partida.',
            style: PreviaTypography.body(p.cardText, size: 13),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: p.cardAlt,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.border.withValues(alpha: 0.4), width: 1.4),
            ),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 4,
              children: [
                Text(
                  '1. Tira el cubilete',
                  style: PreviaTypography.body(p.cardText, size: 12, weight: FontWeight.w700),
                ),
                Text(
                  '• 2. Toca dados para re-tirar',
                  style: PreviaTypography.body(p.cardText, size: 12, weight: FontWeight.w700),
                ),
                Text(
                  '• 3. En el 2° tiro puedes voltear',
                  style: PreviaTypography.body(p.cardText, size: 12, weight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (table.mode == TableMode.online)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.cardAlt,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.border, width: 1.6),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: p.paperProp,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: p.border, width: 1.5),
                    ),
                    child: QrImageView(
                      data: 'https://laprevia.app/?mesa=${table.code}',
                      version: QrVersions.auto,
                      size: 74,
                      backgroundColor: p.paperProp,
                      eyeStyle: QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: p.propInk,
                      ),
                      dataModuleStyle: QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: p.propInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'INVITAR A LA SALA',
                          style: PreviaTypography.display(p.cardText, size: 13.5),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'CÓDIGO: ${table.code}',
                          style: PreviaTypography.mono(p.primary, size: 19, letterSpacing: 2),
                        ),
                        const SizedBox(height: 6),
                        TactileButton(
                          label: 'COPIAR CÓDIGO',
                          variant: TactileVariant.secondary,
                          height: 36,
                          fontSize: 13,
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: table.code));
                            SoundService.instance.play(PreviaSfx.tap);
                            state.showToast('Código ${table.code} copiado');
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TactileInput(
                    label: 'AGREGAR JUGADOR',
                    controller: _nameCtrl,
                    hintText: 'Ej. Lucas',
                    maxLength: 18,
                    textCapitalization: TextCapitalization.words,
                    onSubmitted: (_) => _addQuickPlayer(),
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: TactileButton(
                    label: 'AGREGAR',
                    variant: TactileVariant.secondary,
                    expand: false,
                    height: 44,
                    fontSize: 14.5,
                    onPressed: _addQuickPlayer,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: table.players.map((pl) {
              final ready = _enabledPlayerIds.contains(pl.id);
              return GestureDetector(
                onTap: () => _habilitarJugador(pl, table, state),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: ready ? p.success : p.cardAlt,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.border, width: 1.8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AvatarCoaster(avatarId: pl.avatarId, size: 22),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          ready
                              ? '${pl.nickname.toUpperCase()} ✓'
                              : '${pl.nickname.toUpperCase()} · TOMAR SORBO',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PreviaTypography.display(
                            ready ? p.successInk : p.cardText,
                            size: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Text(
            'MODALIDAD DE JUEGO',
            style: PreviaTypography.display(p.cardText, size: 14),
          ),
          const SizedBox(height: 6),
          TactileSegmented<bool>(
            options: const [
              (value: false, label: 'INDIVIDUAL'),
              (value: true, label: 'EN PAREJAS'),
            ],
            selected: _isPairsMode,
            onSelected: (pairs) {
              setState(() {
                _playMode = pairs
                    ? _CachoPlayMode.parejasSobre
                    : _CachoPlayMode.individual;
                _sheets.clear();
                _viewedSheetPlayerId = null;
                _activeTeamIdx = 0;
                _activeMemberIdx = 0;
                _pendingSobre = null;
                _firstPartnerScoredDirect = false;
                _ensurePlayerSheets();
              });
            },
          ),
          if (_isPairsMode) ...[
            const SizedBox(height: 8),
            TactileSegmented<_CachoPlayMode>(
              options: const [
                (value: _CachoPlayMode.parejasSobre, label: 'CON "SOBRE"'),
                (value: _CachoPlayMode.parejasObligados, label: 'AMBOS OBLIGADOS'),
              ],
              selected: _playMode,
              onSelected: (mode) => setState(() => _playMode = mode),
            ),
            const SizedBox(height: 6),
            Text(
              _isSobreMode
                  ? 'Si el 1ro saca mal puede dejar "Sobre" y el 2do intenta superarlo (solo se anota el mejor, o ambos si son buenos).'
                  : 'Tiran los 2 compañeros y ambos anotan obligado en la libreta de la pareja.',
              style: PreviaTypography.body(p.mutedText, size: 12),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _buildTeams(table.players)
                  .map(
                    (tm) => StampBadge(
                      label: tm.title.toUpperCase(),
                      backgroundColor: p.cardAlt,
                      textColor: p.cardText,
                      fontSize: 11,
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 12),
          TactileButton(
            label: 'TODOS TOMARON · EMPEZAR',
            variant: TactileVariant.primary,
            height: 44,
            fontSize: 15.5,
            onPressed: () => _habilitarTodos(table, state),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = PreviaThemeScope.of(context);
    final table = state.activeTable;
    if (table != null) {
      _applyRemoteCachoState(table);
    }
    final activePlayer = _currentThrower(table) ?? table?.activePlayer;
    final teams = (_isPairsMode && table != null)
        ? _buildTeams(table.players)
        : const <_CachoTeam>[];
    final activeTeam = (_isPairsMode && teams.isNotEmpty)
        ? teams[_activeTeamIdx % teams.length]
        : null;
    final viewedId = _viewedSheetPlayerId ?? _activeSheetId(table);
    final sheet = _sheets[viewedId] ?? {};
    final canActTurn = _canActThisTurn(state, table, activePlayer);

    return Column(
      children: [
        PreviaTopBar(
          title: 'CACHO ALALAY',
          onBack: state.exitActiveGame,
          trailing: GestureDetector(
            onTap: () {
              if (!_isPairsMode && table != null && table.players.length > 1) {
                state.advanceTurn();
              }
            },
            child: StampBadge(
              label: _isPairsMode && activeTeam != null
                  ? 'P${(_activeTeamIdx % teams.length) + 1} · ${(activePlayer?.nickname ?? '').toUpperCase()} (${_activeMemberIdx + 1}/${activeTeam.members.length})'
                  : 'TURNO: ${(activePlayer?.nickname ?? 'MESA').toUpperCase()}',
              fontSize: 12,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              children: [
                if (!_matchStarted && table != null)
                  _buildHabilitacionCard(table, state, p)
                else ...[
                // Upper Dice Tray with spinning Cubilete -> bouncing dice physics
                TactileCard(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        alignment: WrapAlignment.center,
                        children: [
                          StampBadge(
                            label: '1. AGITA',
                            backgroundColor: !_hasRolledAtLeastOnce ? p.primary : p.cardAlt,
                            textColor: !_hasRolledAtLeastOnce ? p.primaryInk : p.mutedText,
                            fontSize: 10,
                          ),
                          StampBadge(
                            label: '2. TOCA DADOS',
                            backgroundColor: _hasRolledAtLeastOnce && (_rollsLeft > 0 || _flipMode)
                                ? p.primary
                                : p.cardAlt,
                            textColor: _hasRolledAtLeastOnce && (_rollsLeft > 0 || _flipMode)
                                ? p.primaryInk
                                : p.mutedText,
                            fontSize: 10,
                          ),
                          StampBadge(
                            label: '3. ANOTA',
                            backgroundColor: _hasRolledAtLeastOnce && _rollsLeft == 0 && !_flipMode
                                ? p.primary
                                : p.cardAlt,
                            textColor: _hasRolledAtLeastOnce && _rollsLeft == 0 && !_flipMode
                                ? p.primaryInk
                                : p.mutedText,
                            fontSize: 10,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: _rollCtrl,
                        builder: (context, _) {
                          final t = _rollCtrl.value;

                          // Phase 0 (0..0.18): dados seleccionados entran al cubilete
                          // Phase 1 (0.18..0.44): mezcla boca arriba
                          // Phase 2 (0.44..0.60): gira boca abajo y golpea la mesa
                          if (_isShakingCup || (t > 0 && t < 0.60)) {
                            final isEntering = t < 0.18;
                            final isFlippingDown = t >= 0.44;
                            final double shakeX;
                            final double liftY;
                            final double tilt;
                            final double spinScale;

                            if (isEntering) {
                              final p0 = (t / 0.18).clamp(0.0, 1.0);
                              shakeX = 0.0;
                              liftY = -math.sin(p0 * math.pi) * 6.0;
                              tilt = -0.14 * math.sin(p0 * math.pi);
                              spinScale = 1.0 + math.sin(p0 * math.pi) * 0.05;
                            } else if (!isFlippingDown) {
                              final p1 = ((t - 0.18) / 0.26).clamp(0.0, 1.0);
                              shakeX = math.sin(p1 * math.pi * 6) * 14.0;
                              liftY = -math.sin(p1 * math.pi * 4).abs() * 10.0;
                              tilt = math.sin(p1 * math.pi * 5) * 0.22;
                              spinScale = 0.96 + math.sin(p1 * math.pi * 4) * 0.04;
                            } else {
                              final p2 = ((t - 0.44) / 0.16).clamp(0.0, 1.0);
                              final flipEase = Curves.easeInOutCubic.transform(p2);
                              shakeX = 0.0;
                              // Sube para girar y baja golpeando la mesa boca abajo (π rad)
                              liftY = -math.sin(p2 * math.pi) * 24.0 + (p2 > 0.72 ? 8.0 : 0.0);
                              tilt = flipEase * math.pi;
                              spinScale = 1.0 + math.sin(p2 * math.pi) * 0.08;
                            }

                            final outsideIndices = [
                              for (int i = 0; i < 5; i++)
                                if (!_inCup[i]) i,
                            ];
                            final enteringIndices = [
                              for (int i = 0; i < 5; i++)
                                if (_inCup[i]) i,
                            ];
                            final inCupCount = enteringIndices.length;

                            final cupWidget = Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Transform.translate(
                                  offset: Offset(shakeX, liftY),
                                  child: Transform.rotate(
                                    angle: tilt,
                                    child: Transform.scale(
                                      scale: spinScale,
                                      child: CubileteIllustration(
                                        size: outsideIndices.isNotEmpty ? 82 : 100,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  isEntering
                                      ? 'METIENDO AL CUBILETE...'
                                      : isFlippingDown
                                          ? '¡A LA MESA!'
                                          : (outsideIndices.isNotEmpty
                                                ? 'MEZCLANDO $inCupCount ${inCupCount == 1 ? 'DADO' : 'DADOS'}...'
                                                : 'MEZCLANDO EL CUBILETE...'),
                                  style: PreviaTypography.display(p.primary, size: 14),
                                ),
                              ],
                            );

                            if (isEntering && _rollsLeft == 0) {
                              final p0 = Curves.easeInCubic.transform((t / 0.18).clamp(0.0, 1.0));
                              return ConstrainedBox(
                                constraints: const BoxConstraints(minHeight: 162),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        alignment: WrapAlignment.center,
                                        children: [
                                          for (final idx in enteringIndices)
                                            Transform.translate(
                                              offset: Offset(p0 * 95.0, -math.sin(p0 * math.pi) * 28.0),
                                              child: Transform.scale(
                                                scale: (1.0 - p0 * 0.68).clamp(0.25, 1.0),
                                                child: Opacity(
                                                  opacity: (1.0 - p0 * 0.85).clamp(0.1, 1.0),
                                                  child: SizedBox(
                                                    width: 44,
                                                    height: 44,
                                                    child: FittedBox(
                                                      child: _DieWidget(
                                                        value: _dice[idx],
                                                        inCup: true,
                                                        flipHighlight: false,
                                                        scatterProgress: 1.0,
                                                        seed: _dieSeeds[idx],
                                                        showOppositeHint: false,
                                                        onTap: () {},
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    Expanded(child: cupWidget),
                                  ],
                                ),
                              );
                            }

                            if (outsideIndices.isEmpty) {
                              return ConstrainedBox(
                                constraints: const BoxConstraints(minHeight: 162),
                                child: Center(child: cupWidget),
                              );
                            }

                            return ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 162),
                              child: Row(
                                children: [
                                  // Dice NOT in cup stay visibly outside on the felt
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: p.cardAlt.withValues(alpha: 0.55),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: p.border.withValues(alpha: 0.35),
                                          width: 1.4,
                                        ),
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              'EN LA MESA',
                                              style: PreviaTypography.mono(p.mutedText, size: 10),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 6,
                                            alignment: WrapAlignment.center,
                                            children: [
                                              for (final idx in outsideIndices)
                                                SizedBox(
                                                  width: 44,
                                                  height: 44,
                                                  child: FittedBox(
                                                    child: _DieWidget(
                                                      value: _dice[idx],
                                                      inCup: false,
                                                      flipHighlight: false,
                                                      scatterProgress: 1.0,
                                                      seed: _dieSeeds[idx],
                                                      showOppositeHint: false,
                                                      onTap: () {},
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  // Selected dice shake inside the brown leather cubilete
                                  Expanded(child: cupWidget),
                                ],
                              ),
                            );
                          }

                          if (_tapado && !_peeking) {
                            return ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 162),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const CubileteIllustration(size: 86),
                                  const SizedBox(height: 8),
                                  GestureDetector(
                                    onTapDown: (_) {
                                      SoundService.instance.play(PreviaSfx.tap);
                                      setState(() => _peeking = true);
                                    },
                                    onTapUp: (_) => setState(() => _peeking = false),
                                    onTapCancel: () => setState(() => _peeking = false),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: p.primary,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: p.border, width: 2),
                                      ),
                                      child: Text(
                                        'MANTENER PARA ESPIAR',
                                        style: PreviaTypography.display(
                                          p.primaryInk,
                                          size: 14,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }

                          // Phase 3: staggered bounce & spin settle for each die that came out
                          final scatterT = t > 0.60
                              ? ((t - 0.60) / 0.40).clamp(0.0, 1.0)
                              : 1.0;
                          final showSpinFace = t > 0.60 && t < 0.88;

                          return ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 162),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      for (int i = 0; i < 3; i++) ...[
                                        if (i > 0) const SizedBox(width: 14),
                                        _DieWidget(
                                          value: (showSpinFace && _inCup[i])
                                              ? _previewSpinDice[i]
                                              : _dice[i],
                                          inCup: _inCup[i],
                                          flipHighlight: _flipMode,
                                          scatterProgress: _inCup[i] ? scatterT : 1.0,
                                          seed: _dieSeeds[i],
                                          showOppositeHint: _flipMode && _flipsLeft > 0,
                                          onTap: () => _onTapDie(i),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      for (int i = 3; i < 5; i++) ...[
                                        if (i > 3) const SizedBox(width: 18),
                                        _DieWidget(
                                          value: (showSpinFace && _inCup[i])
                                              ? _previewSpinDice[i]
                                              : _dice[i],
                                          inCup: _inCup[i],
                                          flipHighlight: _flipMode,
                                          scatterProgress: _inCup[i] ? scatterT : 1.0,
                                          seed: _dieSeeds[i],
                                          showOppositeHint: _flipMode && _flipsLeft > 0,
                                          onTap: () => _onTapDie(i),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                          },
                        ),
                      ),

                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: _flipMode
                              ? p.danger.withValues(alpha: 0.14)
                              : p.cardAlt.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _flipMode ? p.danger : p.border.withValues(alpha: 0.35),
                            width: 1.4,
                          ),
                        ),
                        child: Text(
                          !canActTurn
                              ? 'TURNO DE ${(activePlayer?.nickname ?? 'OTRO').toUpperCase()} · Solo él/ella puede tirar, voltear o anotar.'
                              : !_hasRolledAtLeastOnce
                                  ? 'Pulsa TIRAR para agitar el cubilete (máx. 2 tiros por turno).'
                                  : _flipMode
                                      ? 'Toca cualquier dado para voltearlo a su opuesto (quedan $_flipsLeft).'
                                      : _isDormida
                                          ? '¡DORMIDA DE MANO! Anota Grande por 100 pts.'
                                          : _rollsLeft > 0
                                              ? 'Toca los dados que van AL CUBILETE para re-tirar, o anota De Mano.'
                                              : 'Segundo tiro listo: pulsa VOLTEAR (hasta $_flipsLeft) o anota en la libreta.',
                          textAlign: TextAlign.center,
                          style: PreviaTypography.body(
                            !canActTurn || _flipMode ? p.danger : p.cardText,
                            size: 11.5,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TactileButton(
                              label: 'TIRAR ($_rollsLeft)',
                              variant: TactileVariant.primary,
                              height: 42,
                              fontSize: 15.5,
                              disabled: !canActTurn ||
                                  !_matchStarted ||
                                  _rollsLeft <= 0 ||
                                  _rollCtrl.isAnimating,
                              onPressed: _rollDice,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TactileButton(
                              label: _flipMode ? 'LISTO VOLTEO' : 'VOLTEAR ($_flipsLeft)',
                              variant: _flipMode
                                  ? TactileVariant.danger
                                  : TactileVariant.secondary,
                              height: 42,
                              fontSize: 14.5,
                              disabled: !canActTurn ||
                                  !_canFlipThisThrow ||
                                  (_flipsLeft <= 0 && !_flipMode) ||
                                  _rollCtrl.isAnimating,
                              onPressed: () {
                                setState(() => _flipMode = !_flipMode);
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TactileButton(
                              label: 'TAPADO',
                              variant: _tapado
                                  ? TactileVariant.success
                                  : TactileVariant.secondary,
                              height: 42,
                              fontSize: 15,
                              onPressed: () {
                                setState(() {
                                  _tapado = !_tapado;
                                  _peeking = false;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                if (_isPairsMode && _isSobreMode && _activeMemberIdx == 1 && _pendingSobre != null) ...[
                  const SizedBox(height: 10),
                  TactileCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'SOBRE PENDIENTE DE ${_pendingSobre!.playerName.toUpperCase()}',
                          style: PreviaTypography.display(p.primary, size: 15),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_pendingSobre!.cat.label} (+${_pendingSobre!.score} pts). Si tu tiro es mejor anota directo; si no, usa el Sobre.',
                          style: PreviaTypography.body(p.cardText, size: 12.5),
                        ),
                        const SizedBox(height: 8),
                        TactileButton(
                          label: 'USAR SOBRE (${_pendingSobre!.cat.label} · ${_pendingSobre!.score})',
                          variant: TactileVariant.secondary,
                          height: 40,
                          fontSize: 14,
                          onPressed: _usarSobrePendiente,
                        ),
                      ],
                    ),
                  ),
                ] else if (_isPairsMode &&
                    _isSobreMode &&
                    _activeMemberIdx == 1 &&
                    _firstPartnerScoredDirect) ...[
                  const SizedBox(height: 10),
                  TactileCard(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Tu pareja ya anotó. Puedes anotar si sacas bueno o pasar turno.',
                            style: PreviaTypography.body(p.cardText, size: 12.5),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TactileButton(
                          label: 'PASAR',
                          variant: TactileVariant.secondary,
                          expand: false,
                          height: 38,
                          fontSize: 13.5,
                          onPressed: _pasarSegundoCompanero,
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                if (table != null && (_isPairsMode ? teams.length > 1 : table.players.length > 1))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _isPairsMode ? teams.length : table.players.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, idx) {
                          final itemId = _isPairsMode ? teams[idx].id : table.players[idx].id;
                          final itemLabel = _isPairsMode
                              ? teams[idx].title.toUpperCase()
                              : table.players[idx].nickname.toUpperCase();
                          final isSelected = itemId == viewedId;
                          final isTurn = _isPairsMode
                              ? idx == (_activeTeamIdx % teams.length)
                              : itemId == activePlayer?.id;
                          return GestureDetector(
                            onTap: () {
                              SoundService.instance.play(PreviaSfx.tap);
                              setState(() => _viewedSheetPlayerId = itemId);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: isSelected ? p.primary : p.card,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: p.border, width: 2),
                              ),
                              alignment: Alignment.center,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isTurn) ...[
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: p.danger,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                  ],
                                  Text(
                                    '$itemLabel (${_sheetTotal(itemId)})',
                                    style: PreviaTypography.display(
                                      isSelected ? p.primaryInk : p.cardText,
                                      size: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                // Libreta Clásica Boliviana (3 en raya + línea abajo para Grandes)
                TactileCard(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'ANOTADOR',
                              style: PreviaTypography.display(p.cardText, size: 22),
                            ),
                          ),
                          if (_isPairsMode && _isSobreMode && _activeMemberIdx == 0) ...[
                            GestureDetector(
                              onTap: () {
                                SoundService.instance.play(PreviaSfx.tap);
                                setState(() {
                                  _sobreMode = !_sobreMode;
                                  if (_sobreMode) _crossOutMode = false;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _sobreMode ? p.primary : p.cardAlt,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: p.border, width: 1.6),
                                ),
                                child: Text(
                                  _sobreMode ? 'SOBRE: ON' : 'SOBRE',
                                  style: PreviaTypography.display(
                                    _sobreMode ? p.primaryInk : p.cardText,
                                    size: 11.5,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          GestureDetector(
                            onTap: () {
                              SoundService.instance.play(PreviaSfx.tap);
                              setState(() {
                                _crossOutMode = !_crossOutMode;
                                if (_crossOutMode) _sobreMode = false;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _crossOutMode ? p.danger : p.cardAlt,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: p.border, width: 1.6),
                              ),
                              child: Text(
                                _crossOutMode ? 'MODO TACHAR: ON' : 'TACHAR (0)',
                                style: PreviaTypography.display(
                                  _crossOutMode ? p.dangerInk : p.cardText,
                                  size: 11.5,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Tablero clásico 3 en raya (3x3)
                      Column(
                        children: [
                          _buildTicTacRow(
                            CachoCategory.balas,
                            CachoCategory.escalera,
                            CachoCategory.cuadras,
                            sheet,
                            p,
                            showBottomBorder: true,
                          ),
                          _buildTicTacRow(
                            CachoCategory.tontos,
                            CachoCategory.full,
                            CachoCategory.quinas,
                            sheet,
                            p,
                            showBottomBorder: true,
                          ),
                          _buildTicTacRow(
                            CachoCategory.trenes,
                            CachoCategory.poker,
                            CachoCategory.senas,
                            sheet,
                            p,
                            showBottomBorder: false,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Línea clásica divisoria abajo para las Grandes
                      Container(height: 2.8, color: p.border),
                      IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(
                              child: _buildLedgerCell(
                                CachoCategory.grande,
                                sheet,
                                p,
                              ),
                            ),
                            Container(width: 2.2, color: p.border),
                            Expanded(
                              child: _buildLedgerCell(
                                CachoCategory.grande2,
                                sheet,
                                p,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: p.cardAlt,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: p.border, width: 1.8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              'TOTAL:',
                              style: PreviaTypography.display(p.cardText, size: 17),
                            ),
                            const SizedBox(width: 14),
                            Text(
                              '${_sheetTotal(viewedId)}',
                              style: PreviaTypography.mono(p.cardText, size: 20),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTicTacRow(
    CachoCategory left,
    CachoCategory center,
    CachoCategory right,
    Map<CachoCategory, int> sheet,
    PreviaPalette p, {
    required bool showBottomBorder,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: showBottomBorder
            ? Border(bottom: BorderSide(color: p.border, width: 2.2))
            : null,
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(child: _buildLedgerCell(left, sheet, p)),
            Container(width: 2.2, color: p.border),
            Expanded(child: _buildLedgerCell(center, sheet, p)),
            Container(width: 2.2, color: p.border),
            Expanded(child: _buildLedgerCell(right, sheet, p)),
          ],
        ),
      ),
    );
  }

  Widget _buildLedgerCell(
    CachoCategory cat,
    Map<CachoCategory, int> sheet,
    PreviaPalette p,
  ) {
    final recorded = sheet[cat];
    final previewDetail = _hasRolledAtLeastOnce && recorded == null
        ? _calculateScoreDetail(cat)
        : null;
    final preview = previewDetail != null
        ? (_crossOutMode
            ? 0
            : (cat == CachoCategory.grande && _isDormida
                ? 100
                : previewDetail.score))
        : null;
    final usedAutoFlip = !_crossOutMode &&
        previewDetail != null &&
        previewDetail.flipsUsed > 0 &&
        (preview ?? 0) > 0;

    final isSobreCell = _isPairsMode &&
        _isSobreMode &&
        _pendingSobre?.cat == cat &&
        _viewedSheetPlayerId == _activeSheetId(context.read<AppState>().activeTable);

    return InkWell(
      onTap: recorded != null
          ? null
          : (isSobreCell && !_hasRolledAtLeastOnce
                ? _usarSobrePendiente
                : () => _recordCategory(cat)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
        color: isSobreCell
            ? p.primary.withValues(alpha: 0.24)
            : (recorded == null && preview != null && preview > 0
                  ? p.primary.withValues(alpha: 0.14)
                  : Colors.transparent),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              cat.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: PreviaTypography.display(p.mutedText, size: 12),
            ),
            const SizedBox(height: 3),
            if (recorded != null)
              Text(
                recorded == 0 ? '✗' : '$recorded',
                style: PreviaTypography.mono(
                  recorded == 0 ? p.danger : p.cardText,
                  size: 18,
                ),
              )
            else if (isSobreCell && (preview == null || preview == 0))
              Text(
                'SOBRE +${_pendingSobre!.score}',
                style: PreviaTypography.mono(p.primary, size: 13),
              )
            else if (preview != null)
              Text(
                _crossOutMode
                    ? '✗'
                    : (preview > 0
                        ? '+$preview${usedAutoFlip ? '↺' : ''}'
                        : '—'),
                style: PreviaTypography.mono(
                  _crossOutMode
                      ? p.danger
                      : (preview > 0 ? p.primary : p.mutedText),
                  size: 17,
                ),
              )
            else
              Text(
                '—',
                style: PreviaTypography.mono(p.mutedText, size: 17),
              ),
          ],
        ),
      ),
    );
  }
}

class _DieWidget extends StatelessWidget {
  const _DieWidget({
    required this.value,
    required this.inCup,
    required this.flipHighlight,
    required this.scatterProgress,
    required this.seed,
    required this.showOppositeHint,
    required this.onTap,
  });

  final int value;
  final bool inCup;
  final bool flipHighlight;
  final double scatterProgress;
  final double seed;
  final bool showOppositeHint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);

    // 3D perspective tumble + double bounce settle
    final active = scatterProgress < 0.999;
    double lift = 0.0;
    if (active) {
      if (scatterProgress < 0.55) {
        lift = math.sin((scatterProgress / 0.55) * math.pi) * 28.0;
      } else if (scatterProgress < 0.82) {
        lift = math.sin(((scatterProgress - 0.55) / 0.27) * math.pi) * 11.0;
      } else {
        lift = math.sin(((scatterProgress - 0.82) / 0.18) * math.pi) * 3.5;
      }
    }
    final settle = active
        ? Curves.easeOutCubic.transform((1.0 - scatterProgress).clamp(0.0, 1.0))
        : 0.0;
    final dx = active ? math.cos(seed) * 24.0 * settle : 0.0;
    final dy = -lift + (inCup && !active ? -6.0 : 0.0);
    final rotX = active ? scatterProgress * math.pi * 3.2 * settle : 0.0;
    final rotY = active ? scatterProgress * math.pi * 2.6 * settle : 0.0;
    final rotZ = active
        ? math.sin(scatterProgress * math.pi * 3.0 + seed) * 0.45 * settle
        : 0.0;
    final scale = 1.0 + (lift / 28.0) * 0.12;
    final transform = Matrix4.identity()
      ..setEntry(3, 2, 0.0024)
      ..rotateX(rotX)
      ..rotateY(rotY)
      ..rotateZ(rotZ);

    return GestureDetector(
      onTap: onTap,
      child: Transform.translate(
        offset: Offset(dx, dy),
        child: Transform.scale(
          scale: scale,
          child: Transform(
            alignment: Alignment.center,
            transform: transform,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: p.paperProp,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: flipHighlight
                          ? p.danger
                          : (inCup ? p.primary : p.border),
                      width: inCup || flipHighlight ? 3.2 : 2.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: p.shadow,
                        offset: Offset(2.5, 2.5 + lift * 0.08),
                      ),
                    ],
                  ),
                  child: CustomPaint(
                    painter: _DiePipsPainter(
                      value: value,
                      pipColor: p.propInk,
                    ),
                  ),
                ),
                if (inCup && !showOppositeHint)
                  Positioned(
                    top: -8,
                    right: -8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: p.primary,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: p.border, width: 1.6),
                      ),
                      child: Icon(
                        Icons.arrow_upward_rounded,
                        size: 13,
                        color: p.primaryInk,
                      ),
                    ),
                  ),
                if (showOppositeHint)
                  Positioned(
                    bottom: -9,
                    left: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 1.5),
                      decoration: BoxDecoration(
                        color: p.danger,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: p.border, width: 1.4),
                      ),
                      child: Text(
                        '↔ ${7 - value}',
                        textAlign: TextAlign.center,
                        style: PreviaTypography.mono(
                          p.dangerInk,
                          size: 10.5,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DiePipsPainter extends CustomPainter {
  _DiePipsPainter({required this.value, required this.pipColor});
  final int value;
  final Color pipColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = pipColor;
    final r = size.width * 0.095;
    final c = size.width * 0.5;
    final lo = size.width * 0.25;
    final hi = size.width * 0.75;

    final spots = <Offset>[];
    switch (value) {
      case 1:
        spots.add(Offset(c, c));
        break;
      case 2:
        spots.addAll([Offset(lo, hi), Offset(hi, lo)]);
        break;
      case 3:
        spots.addAll([Offset(lo, hi), Offset(c, c), Offset(hi, lo)]);
        break;
      case 4:
        spots.addAll([
          Offset(lo, lo),
          Offset(hi, lo),
          Offset(lo, hi),
          Offset(hi, hi),
        ]);
        break;
      case 5:
        spots.addAll([
          Offset(lo, lo),
          Offset(hi, lo),
          Offset(c, c),
          Offset(lo, hi),
          Offset(hi, hi),
        ]);
        break;
      case 6:
        spots.addAll([
          Offset(lo, lo),
          Offset(hi, lo),
          Offset(lo, c),
          Offset(hi, c),
          Offset(lo, hi),
          Offset(hi, hi),
        ]);
        break;
    }
    for (final s in spots) {
      canvas.drawCircle(s, r, paint);
    }
  }

  @override
  bool shouldRepaint(_DiePipsPainter old) =>
      old.value != value || old.pipColor != pipColor;
}
