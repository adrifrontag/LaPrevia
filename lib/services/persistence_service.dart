import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/default_decks.dart';
import '../models/models.dart';
import '../theme/previa_theme.dart';

class StoredAccount {
  const StoredAccount({
    required this.profile,
    required this.password,
  });

  final UserProfile profile;
  final String password;

  Map<String, dynamic> toJson() => {
        'profile': profile.toJson(),
        'password': password,
      };

  factory StoredAccount.fromJson(Map<String, dynamic> json) {
    return StoredAccount(
      profile: UserProfile.fromJson(json['profile'] as Map<String, dynamic>),
      password: (json['password'] ?? '').toString(),
    );
  }
}

class PersistenceService {
  static const _kTheme = 'previa_theme_v1';
  static const _kSettings = 'previa_settings_v1';
  static const _kCurrentUser = 'previa_current_user_v1';
  static const _kAccounts = 'previa_accounts_v1';
  static const _kTables = 'previa_tables_v1';
  static const _kActiveTableCode = 'previa_active_table_code_v1';
  static const _kDecks = 'previa_custom_decks_v1';
  static const _kHistory = 'previa_match_history_v1';

  Future<PreviaThemeId> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    return PreviaThemeId.fromId(prefs.getString(_kTheme));
  }

  Future<void> saveTheme(PreviaThemeId theme) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTheme, theme.id);
  }

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kSettings);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSettings, jsonEncode(settings.toJson()));
  }

  Future<UserProfile?> loadCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kCurrentUser);
    if (raw == null || raw.isEmpty) return null;
    try {
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCurrentUser(UserProfile? user) async {
    final prefs = await SharedPreferences.getInstance();
    if (user == null) {
      await prefs.remove(_kCurrentUser);
    } else {
      await prefs.setString(_kCurrentUser, jsonEncode(user.toJson()));
    }
  }

  Future<List<StoredAccount>> loadAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kAccounts);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map<String, dynamic>>()
          .map(StoredAccount.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveAccounts(List<StoredAccount> accounts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kAccounts,
      jsonEncode(accounts.map((a) => a.toJson()).toList()),
    );
  }

  Future<Map<String, GameTable>> loadTables() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kTables);
    if (raw == null || raw.isEmpty) return {};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final result = <String, GameTable>{};
      for (final entry in map.entries) {
        if (entry.value is Map<String, dynamic>) {
          result[entry.key] =
              GameTable.fromJson(entry.value as Map<String, dynamic>);
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  Future<void> saveTables(Map<String, GameTable> tables) async {
    final prefs = await SharedPreferences.getInstance();
    final map = tables.map((k, v) => MapEntry(k, v.toJson()));
    await prefs.setString(_kTables, jsonEncode(map));
  }

  Future<String?> loadActiveTableCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kActiveTableCode);
  }

  Future<void> saveActiveTableCode(String? code) async {
    final prefs = await SharedPreferences.getInstance();
    if (code == null) {
      await prefs.remove(_kActiveTableCode);
    } else {
      await prefs.setString(_kActiveTableCode, code);
    }
  }

  Future<CustomDecks> loadDecks() async {
    final fallback = DefaultDecksData.createDefaultDecks();
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kDecks);
    if (raw == null || raw.isEmpty) return fallback;
    try {
      return CustomDecks.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
        fallback,
      );
    } catch (_) {
      return fallback;
    }
  }

  Future<void> saveDecks(CustomDecks decks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kDecks, jsonEncode(decks.toJson()));
  }

  Future<List<MatchHistoryEntry>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kHistory);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map<String, dynamic>>()
          .map(MatchHistoryEntry.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveHistory(List<MatchHistoryEntry> history) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kHistory,
      jsonEncode(history.map((e) => e.toJson()).toList()),
    );
  }
}
