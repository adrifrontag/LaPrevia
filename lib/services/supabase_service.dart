import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';

class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  static const String _envUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _envAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static const String envUrl = _envUrl != ''
      ? _envUrl
      : 'https://mhlplzwlmljpnhzjrzvn.supabase.co';
  static const String envAnonKey = _envAnonKey != ''
      ? _envAnonKey
      : 'sb_publishable_9ZQAusEKjCzWmy5QXhSvLg_lYRdjEwa';

  static bool skipInitForTesting = false;

  bool _initialized = false;
  RealtimeChannel? _tableChannel;

  bool get isConfigured => envUrl.isNotEmpty && envAnonKey.isNotEmpty;
  bool get isReady => _initialized && isConfigured;

  SupabaseClient? get _client => isReady ? Supabase.instance.client : null;

  Future<void> init() async {
    if (skipInitForTesting || !isConfigured || _initialized) return;
    try {
      await Supabase.initialize(
        url: envUrl,
        publishableKey: envAnonKey,
      );
      _initialized = true;
    } catch (_) {
      _initialized = false;
    }
  }

  Future<UserProfile?> signUp({
    required String nickname,
    required String email,
    required String password,
    required AvatarId avatarId,
  }) async {
    final client = _client;
    if (client == null) return null;
    final res = await client.auth.signUp(
      email: email,
      password: password,
      data: {
        'nickname': nickname,
        'avatar_id': avatarId.id,
      },
    );
    final user = res.user;
    if (user == null) return null;

    final profile = UserProfile(
      id: user.id,
      nickname: nickname,
      email: email,
      avatarId: avatarId,
      isGuest: false,
    );

    // Solo hacemos upsert directo si ya hay sesión activa (authenticated).
    // Si la confirmación de correo está activa, session es null (rol anon)
    // y el trigger `on_auth_user_created` crea la fila automáticamente.
    if (res.session != null) {
      try {
        await client.from('profiles').upsert({
          'id': user.id,
          'nickname': nickname,
          'email': email,
          'avatar_id': avatarId.id,
          'stats': profile.stats.toJson(),
        });
      } catch (_) {
        // No bloquear el registro si el trigger ya creó el perfil o faltan permisos.
      }
    }
    return profile;
  }

  Future<UserProfile?> signIn({
    required String email,
    required String password,
  }) async {
    final client = _client;
    if (client == null) return null;
    final res = await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    final user = res.user;
    if (user == null) return null;

    Map<String, dynamic>? row;
    try {
      row = await client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();
    } catch (_) {
      row = null;
    }

    return UserProfile(
      id: user.id,
      nickname: (row?['nickname'] ?? user.userMetadata?['nickname'] ?? 'Jugador')
          .toString(),
      email: user.email ?? email,
      avatarId: AvatarId.fromId(
        (row?['avatar_id'] ?? user.userMetadata?['avatar_id'])?.toString(),
      ),
      isGuest: false,
      stats: UserStats.fromJson(row?['stats'] as Map<String, dynamic>?),
    );
  }

  Future<void> resetPassword(String email) async {
    final client = _client;
    if (client == null) return;
    await client.auth.resetPasswordForEmail(email);
  }

  Future<void> signOut() async {
    final client = _client;
    if (client == null) return;
    await unsubscribeTable();
    await client.auth.signOut();
  }

  Future<String?> upsertOnlineTable(GameTable table) async {
    final client = _client;
    if (client == null || table.mode != TableMode.online) return null;
    try {
      await client.from('tables').upsert({
        'code': table.code.toUpperCase(),
        'name': table.name,
        'host_id': table.hostId,
        'mode': table.mode.id,
        'intensity': table.intensity.id,
        'track_drinks': table.trackDrinks,
        'status': table.status.id,
        'current_game': table.currentGame?.id,
        'active_turn_player_id': table.activeTurnPlayerId,
        'players': table.players.map((p) => p.toJson()).toList(),
        'game_state': table.gameState,
        'updated_at': DateTime.now().toIso8601String(),
      }, onConflict: 'code');
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<GameTable?> fetchOnlineTableByCode(String code) async {
    final client = _client;
    if (client == null) return null;
    try {
      final row = await client
          .from('tables')
          .select()
          .eq('code', code.toUpperCase())
          .maybeSingle();
      if (row == null) return null;
      return _tableFromRow(row);
    } catch (_) {
      return null;
    }
  }

  void subscribeToTable(
    String code,
    void Function(GameTable updated) onUpdate,
  ) {
    final client = _client;
    if (client == null) return;
    unsubscribeTable();
    _tableChannel = client
        .channel('table:$code')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'tables',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'code',
            value: code.toUpperCase(),
          ),
          callback: (payload) {
            final row = payload.newRecord;
            if (row.isNotEmpty) {
              onUpdate(_tableFromRow(row));
            }
          },
        )
        .subscribe();
  }

  Future<void> unsubscribeTable() async {
    final channel = _tableChannel;
    _tableChannel = null;
    if (channel != null && _client != null) {
      await _client!.removeChannel(channel);
    }
  }

  GameTable _tableFromRow(Map<String, dynamic> row) {
    final rawPlayers = (row['players'] as List?) ?? [];
    final rawGameState = row['game_state'];
    return GameTable(
      id: (row['id'] ?? '').toString(),
      code: (row['code'] ?? 'K7M2').toString(),
      name: (row['name'] ?? 'Mesa en línea').toString(),
      hostId: (row['host_id'] ?? '').toString(),
      mode: TableMode.fromId(row['mode']?.toString()),
      intensity: TableIntensity.fromId(row['intensity']?.toString()),
      trackDrinks: row['track_drinks'] != false,
      status: TableStatus.fromId(row['status']?.toString()),
      currentGame: GameId.fromId(row['current_game']?.toString()),
      activeTurnPlayerId: row['active_turn_player_id']?.toString(),
      players: rawPlayers
          .whereType<Map<String, dynamic>>()
          .map(Player.fromJson)
          .toList(),
      gameState: rawGameState is Map
          ? Map<String, dynamic>.from(rawGameState)
          : const {},
      createdAt:
          DateTime.tryParse((row['created_at'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}
