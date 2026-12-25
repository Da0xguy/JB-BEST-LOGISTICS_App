import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tracking numbers looked up on this phone, newest first.
class RecentSearches extends StateNotifier<List<String>> {
  RecentSearches() : super(const []) {
    _load();
  }

  static const _key = 'recent_tracking';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_key) ?? const [];
      if (mounted) state = {...state, ...saved}.take(5).toList();
    } catch (_) {
      // History is a convenience; ignore storage problems.
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_key, state);
    } catch (_) {}
  }

  void add(String id) {
    if (state.firstOrNull == id) return;
    state = [id, ...state.where((item) => item != id)].take(5).toList();
    _save();
  }

  void remove(String id) {
    state = state.where((item) => item != id).toList();
    _save();
  }
}

final recentSearchesProvider =
    StateNotifierProvider<RecentSearches, List<String>>(
        (ref) => RecentSearches());
