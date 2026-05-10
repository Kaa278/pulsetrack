import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kThemeKey = 'theme_mode';
const _kNotificationsKey = 'notifications_enabled';
const _kNameKey = 'user_name';
const _kBioKey = 'user_bio';
const _kAvatarKey = 'user_avatar';

class AppSettings {
  AppSettings._();

  // ── Global notifiers (listened to by MaterialApp & profile UI) ────────────
  static final themeNotifier = ValueNotifier<ThemeMode>(ThemeMode.light);
  static final notificationsNotifier = ValueNotifier<bool>(true);
  static final nameNotifier = ValueNotifier<String>('Anonymous');
  static final bioNotifier = ValueNotifier<String>('Djawa adalah koentji');
  static final avatarNotifier = ValueNotifier<String?>(null);

  // ── Load persisted settings on startup ────────────────────────────────────
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    final themeIndex = prefs.getInt(_kThemeKey) ?? ThemeMode.light.index;
    themeNotifier.value = ThemeMode.values[themeIndex];

    notificationsNotifier.value = prefs.getBool(_kNotificationsKey) ?? true;
    nameNotifier.value = prefs.getString(_kNameKey) ?? 'Anonymous';
    bioNotifier.value = prefs.getString(_kBioKey) ?? 'Djawa adalah koentji';
    avatarNotifier.value = prefs.getString(_kAvatarKey);
  }

  // ── Persist helpers ───────────────────────────────────────────────────────
  static Future<void> setTheme(ThemeMode mode) async {
    themeNotifier.value = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kThemeKey, mode.index);
  }

  static Future<void> setNotifications(bool enabled) async {
    notificationsNotifier.value = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kNotificationsKey, enabled);
  }

  static Future<void> setName(String name) async {
    nameNotifier.value = name;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kNameKey, name);
  }

  static Future<void> setBio(String bio) async {
    bioNotifier.value = bio;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBioKey, bio);
  }

  static Future<void> setAvatar(String? path) async {
    avatarNotifier.value = path;
    final prefs = await SharedPreferences.getInstance();
    if (path == null) {
      await prefs.remove(_kAvatarKey);
    } else {
      await prefs.setString(_kAvatarKey, path);
    }
  }

  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    // Re-apply defaults
    themeNotifier.value = ThemeMode.light;
    notificationsNotifier.value = true;
    nameNotifier.value = 'Anonymous';
    bioNotifier.value = 'Djawa adalah koentji';
    avatarNotifier.value = null;
  }
}
