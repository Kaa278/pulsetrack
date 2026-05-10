import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'constants.dart';
import '../models/workout_model.dart';

class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  // ── Init ──────────────────────────────────────────────────────────────────
  Future<void> initIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(kKeyStartDate)) {
      await prefs.setInt(kKeyStartDate, DateTime.now().millisecondsSinceEpoch);
    }
  }

  // ── Read ──────────────────────────────────────────────────────────────────
  Future<DateTime?> getStartDate() async {
    final prefs = await SharedPreferences.getInstance();
    final ms = prefs.getInt(kKeyStartDate);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  // ── Day Count (calendar-based) ────────────────────────────────────────────
  Future<int> getDayCount() async {
    final start = await getStartDate();
    if (start == null) return 1;

    final now = DateTime.now();
    final startDay = DateTime(start.year, start.month, start.day);
    final today = DateTime(now.year, now.month, now.day);
    return today.difference(startDay).inDays + 1;
  }

  // ── Reset ─────────────────────────────────────────────────────────────────
  Future<void> resetStreak() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(kKeyStartDate, DateTime.now().millisecondsSinceEpoch);
  }

  // ── Save (manual override) ────────────────────────────────────────────────
  Future<void> saveStartDate(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(kKeyStartDate, date.millisecondsSinceEpoch);
  }

  // ── Workouts ─────────────────────────────────────────────────────────────
  static const _kWorkoutsKey = 'workouts_list';

  Future<void> saveWorkouts(List<ScheduledWorkout> workouts) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = workouts
        .map(
          (w) => {
            'id': w.id,
            'dayName': w.dayName,
            'muscleGroups': w.muscleGroups,
            'exercises': w.exercises,
          },
        )
        .toList();
    await prefs.setString(_kWorkoutsKey, jsonEncode(jsonList));
  }

  Future<List<ScheduledWorkout>> getWorkouts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kWorkoutsKey);
    if (raw == null) return [];

    final List<dynamic> jsonList = jsonDecode(raw);
    return jsonList
        .map(
          (data) => ScheduledWorkout(
            id: data['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
            dayName: data['dayName'],
            muscleGroups: List<String>.from(data['muscleGroups']),
            exercises: data['exercises'],
          ),
        )
        .toList();
  }
}
