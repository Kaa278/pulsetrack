import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:supabase/supabase.dart';
import '../models/workout_model.dart';

class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  final _supabase = Supabase.instance.client;

  // ── Auth ──────────────────────────────────────────────────────────────────
  User? get currentUser => _supabase.auth.currentUser;
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  Future<AuthResponse> signUp(String email, String password) async {
    return await _supabase.auth.signUp(email: email, password: password);
  }

  Future<AuthResponse> signIn(String email, String password) async {
    return await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  // ── Storage ──────────────────────────────────────────────────────────────
  // (Not using storage buckets anymore, uploading base64 directly to table)

  // ── Database ─────────────────────────────────────────────────────────────
  Future<void> saveWorkouts(List<ScheduledWorkout> workouts) async {
    final user = currentUser;
    if (user == null) return;

    // First delete existing workouts for this user to sync accurately
    await _supabase.from('pulsetrack_workouts').delete().eq('user_id', user.id);

    // Prepare rows for insertion
    final List<Map<String, dynamic>> rows = workouts.map((w) {
      return {
        'id': w.id,
        'user_id': user.id,
        'day_name': w.dayName,
        'muscle_groups': w.muscleGroups,
        'exercises': w.exercises,
      };
    }).toList();

    if (rows.isNotEmpty) {
      await _supabase.from('pulsetrack_workouts').insert(rows);
    }
  }

  Future<List<ScheduledWorkout>> fetchWorkouts() async {
    final user = currentUser;
    if (user == null) return [];

    final List<dynamic> response = await _supabase
        .from('pulsetrack_workouts')
        .select()
        .eq('user_id', user.id);

    return response.map((data) {
      return ScheduledWorkout(
        id: (data['id'] ?? DateTime.now().millisecondsSinceEpoch.toString())
            .toString(),
        dayName: data['day_name'] as String,
        muscleGroups: List<String>.from(data['muscle_groups'] as List),
        exercises: data['exercises'] as String,
      );
    }).toList();
  }

  // ── Profile ───────────────────────────────────────────────────────────────
  Future<void> saveProfile({
    String? name,
    String? bio,
    DateTime? startDate,
    String? avatarUrl,
  }) async {
    final user = currentUser;
    if (user == null) return;

    final updates = {
      'id': user.id,
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (name != null) updates['display_name'] = name;
    if (bio != null) updates['bio'] = bio;
    if (startDate != null) {
      updates['start_date'] = startDate.toIso8601String().split('T')[0];
    }
    if (avatarUrl != null) updates['avatar_url'] = avatarUrl;

    await _supabase.from('pulsetrack_profiles').upsert(updates);
  }

  Future<Map<String, dynamic>?> fetchProfile() async {
    final user = currentUser;
    if (user == null) return null;

    final response = await _supabase
        .from('pulsetrack_profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();
    return response;
  }

  // ── Migration ─────────────────────────────────────────────────────────────
  Future<void> syncAllLocalToCloud({
    required List<ScheduledWorkout> localWorkouts,
    required DateTime? localStartDate,
    required String localName,
    required String localBio,
    String? localAvatarUrl,
  }) async {
    final user = currentUser;
    if (user == null) return;

    // 1. Sync Workouts
    if (localWorkouts.isNotEmpty) {
      await saveWorkouts(localWorkouts);
    }

    // 2. Sync Profile
    await saveProfile(
      name: localName,
      bio: localBio,
      startDate: localStartDate,
      avatarUrl: localAvatarUrl,
    );
  }
}
