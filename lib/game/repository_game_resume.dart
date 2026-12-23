import 'dart:convert';

import 'package:life_pilot/game/model_game_resume.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RepositoryGameResume {
  const RepositoryGameResume();

  String _key(String account, bool local) =>
      'game.resume.v1.${local ? 'local' : 'cloud'}.${Uri.encodeComponent(account)}';

  Future<ModelGameResume?> read(String account, bool local) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(account, local));
    if (raw == null) return null;
    final data = jsonDecode(raw);
    if (data is! List ||
        data.length != 5 ||
        data[0] is! String ||
        data[1] is! String ||
        data[2] is! String ||
        data[3] is! int ||
        data[4] is! String) {
      return null;
    }
    return (
      id: data[0] as String,
      category: data[1] as String,
      name: data[2] as String,
      level: data[3] as int,
      bank: data[4] as String,
    );
  }

  Future<void> write(String account, bool local, ModelGameResume item) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key(account, local),
      jsonEncode([item.id, item.category, item.name, item.level, item.bank]),
    );
  }
}
