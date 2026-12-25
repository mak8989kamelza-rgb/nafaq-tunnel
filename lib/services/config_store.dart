import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/tunnel_config.dart';

/// حفظ وقراءة الإعدادات من ذاكرة الموبايل.
class ConfigStore {
  static const String _configsKey = 'nafaq.configs.v1';
  static const String _selectedKey = 'nafaq.selected.v1';

  Future<List<TunnelConfig>> loadConfigs() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(_configsKey);
    if (raw == null || raw.isEmpty) return <TunnelConfig>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return <TunnelConfig>[];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(TunnelConfig.fromJson)
          .toList(growable: false);
    } catch (_) {
      return <TunnelConfig>[];
    }
  }

  Future<void> saveConfigs(List<TunnelConfig> configs) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String raw = jsonEncode(configs.map((TunnelConfig c) => c.toJson()).toList());
    await prefs.setString(_configsKey, raw);
  }

  Future<String?> loadSelectedId() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(_selectedKey);
  }

  Future<void> saveSelectedId(String? id) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (id == null) {
      await prefs.remove(_selectedKey);
    } else {
      await prefs.setString(_selectedKey, id);
    }
  }
}
