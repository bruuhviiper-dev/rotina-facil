import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/app_themes.dart';
import '../services/notification_service.dart';

/// Provider de preferências do usuário: nome, tema, lembrete geral.
class SettingsProvider extends ChangeNotifier {
  static const _kUserName = 'user_name';
  static const _kThemeMode = 'theme_mode';
  static const _kThemeId = 'theme_id';
  static const _kGeneralReminderEnabled = 'general_reminder_enabled';
  static const _kGeneralReminderMinutes = 'general_reminder_minutes';
  static const _kMotivationalEnabled = 'motivational_enabled';

  late SharedPreferences _prefs;

  String _userName = '';
  ThemeMode _themeMode = ThemeMode.dark;
  String _themeId = AppThemes.defaultDarkId;
  bool _generalReminderEnabled = true;
  int _generalReminderMinutes = 21 * 60; // 21:00
  bool _motivationalEnabled = true;

  String get userName => _userName;
  ThemeMode get themeMode => _themeMode;
  String get themeId => _themeId;
  bool get generalReminderEnabled => _generalReminderEnabled;
  int get generalReminderMinutes => _generalReminderMinutes;
  bool get motivationalEnabled => _motivationalEnabled;

  AppThemeOption get currentTheme => AppThemes.byId(_themeId);

  /// Saudação dinâmica conforme a hora do dia.
  String get greeting {
    final h = DateTime.now().hour;
    final base = h < 12
        ? 'Bom dia'
        : h < 18
            ? 'Boa tarde'
            : 'Boa noite';
    if (_userName.isEmpty) return '$base!';
    return '$base, $_userName!';
  }

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    _userName = _prefs.getString(_kUserName) ?? '';
    _themeMode =
        ThemeMode.values[_prefs.getInt(_kThemeMode) ?? ThemeMode.dark.index];
    _themeId = _prefs.getString(_kThemeId) ?? AppThemes.defaultDarkId;
    _generalReminderEnabled =
        _prefs.getBool(_kGeneralReminderEnabled) ?? true;
    _generalReminderMinutes =
        _prefs.getInt(_kGeneralReminderMinutes) ?? 21 * 60;
    _motivationalEnabled = _prefs.getBool(_kMotivationalEnabled) ?? true;
    notifyListeners();
  }

  Future<void> setUserName(String name) async {
    _userName = name.trim();
    await _prefs.setString(_kUserName, _userName);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await _prefs.setInt(_kThemeMode, mode.index);
    notifyListeners();
  }

  Future<void> setThemeId(String id) async {
    _themeId = id;
    // Ajusta o modo light/dark conforme o tema padrão escolhido.
    if (id == AppThemes.defaultLightId) {
      _themeMode = ThemeMode.light;
      await _prefs.setInt(_kThemeMode, ThemeMode.light.index);
    } else if (id == AppThemes.defaultDarkId) {
      _themeMode = ThemeMode.dark;
      await _prefs.setInt(_kThemeMode, ThemeMode.dark.index);
    }
    await _prefs.setString(_kThemeId, id);
    notifyListeners();
  }

  Future<void> setGeneralReminderEnabled(bool enabled) async {
    _generalReminderEnabled = enabled;
    await _prefs.setBool(_kGeneralReminderEnabled, enabled);
    await _applyGeneralReminder();
    notifyListeners();
  }

  Future<void> setGeneralReminderMinutes(int minutes) async {
    _generalReminderMinutes = minutes;
    await _prefs.setInt(_kGeneralReminderMinutes, minutes);
    await _applyGeneralReminder();
    notifyListeners();
  }

  Future<void> setMotivationalEnabled(bool enabled) async {
    _motivationalEnabled = enabled;
    await _prefs.setBool(_kMotivationalEnabled, enabled);
    if (enabled) {
      await NotificationService.instance.scheduleMotivational();
    } else {
      await NotificationService.instance.cancelMotivational();
    }
    notifyListeners();
  }

  /// Aplica as notificações gerais conforme as preferências atuais.
  Future<void> applyScheduledNotifications() async {
    await _applyGeneralReminder();
    if (_motivationalEnabled) {
      await NotificationService.instance.scheduleMotivational();
    }
  }

  Future<void> _applyGeneralReminder() async {
    if (_generalReminderEnabled) {
      await NotificationService.instance.scheduleGeneralReminder(
        hour: _generalReminderMinutes ~/ 60,
        minute: _generalReminderMinutes % 60,
      );
    } else {
      await NotificationService.instance.cancelGeneralReminder();
    }
  }
}
