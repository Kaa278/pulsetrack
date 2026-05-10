import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/constants.dart';
import '../models/workout_model.dart';
import '../core/supabase_service.dart';
import '../core/storage_service.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  final List<ScheduledWorkout> _workouts = [];

  @override
  void initState() {
    super.initState();
    _loadLocalAndSupabase();
  }

  Future<void> _loadLocalAndSupabase() async {
    // 1. Load local first for instant UI
    final local = await StorageService.instance.getWorkouts();
    if (local.isNotEmpty && mounted) {
      setState(() => _workouts.addAll(local));
    }

    // 2. Load from Supabase to overwrite/sync
    final cloud = await SupabaseService.instance.fetchWorkouts();
    if (cloud.isNotEmpty && mounted) {
      setState(() {
        _workouts.clear();
        _workouts.addAll(cloud);
      });
      // Update local storage with cloud data
      await StorageService.instance.saveWorkouts(cloud);
    } else if (local.isNotEmpty &&
        SupabaseService.instance.currentUser != null) {
      // Cloud is empty but local has data -> Sync to cloud
      await SupabaseService.instance.saveWorkouts(local);
    }
  }

  Future<void> _sync() async {
    // Save to local
    await StorageService.instance.saveWorkouts(_workouts);
    // Save to cloud if logged in
    await SupabaseService.instance.saveWorkouts(_workouts);
  }

  final List<String> _days = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  final List<String> _muscleOptions = [
    'Dada',
    'Bisep',
    'Trisep',
    'Punggung',
    'Bahu',
    'Trapezius',
    'Kaki',
    'Glutes',
    'Core',
    'Full Body',
    'Rest Day',
  ];

  Future<void> _showAddDialog() async {
    String selectedDay = _days[0];
    final List<String> selectedMuscles = [];
    final TextEditingController exerciseController = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDs) => AlertDialog(
          title: Text(
            'Tambah Latihan',
            style: GoogleFonts.inter(
              color: kTextPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Day picker ─────────────────────────────
                Text(
                  'Hari',
                  style: GoogleFonts.inter(
                    color: kTextSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(ctx).brightness == Brightness.dark
                        ? kBgCardLightDark
                        : kBgCardLight,
                    borderRadius: BorderRadius.circular(kRadiusM),
                    border: Border.all(color: kDivider),
                  ),
                  child: DropdownButton<String>(
                    value: selectedDay,
                    isExpanded: true,
                    underline: const SizedBox(),
                    dropdownColor: Theme.of(ctx).cardColor,
                    style: GoogleFonts.inter(
                      color: Theme.of(ctx).colorScheme.onSurface,
                      fontSize: 14,
                    ),
                    items: _days
                        .map(
                          (d) => DropdownMenuItem(
                            value: d,
                            child: Text(
                              d,
                              style: GoogleFonts.inter(
                                color: Theme.of(
                                  ctx,
                                ).colorScheme.onSurface.withOpacity(0.6),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setDs(() => selectedDay = v!),
                  ),
                ),

                const SizedBox(height: 20),

                // ── Muscle groups ──────────────────────────
                Text(
                  'Otot / Tipe',
                  style: GoogleFonts.inter(
                    color: kTextSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _muscleOptions.map((m) {
                    final sel = selectedMuscles.contains(m);
                    return GestureDetector(
                      onTap: () => setDs(
                        () => sel
                            ? selectedMuscles.remove(m)
                            : selectedMuscles.add(m),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: sel
                              ? kAccentBlue.withValues(alpha: 0.1)
                              : (Theme.of(ctx).brightness == Brightness.dark
                                    ? kBgCardLightDark
                                    : kBgCardLight),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: sel ? kAccentBlue : kDivider,
                            width: sel ? 1.5 : 1,
                          ),
                        ),
                        child: Text(
                          m,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: sel
                                ? kAccentBlue
                                : Theme.of(
                                    ctx,
                                  ).colorScheme.onSurface.withOpacity(0.6),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 20),

                // ── Exercises ──────────────────────────────
                Text(
                  'Daftar Gerakan',
                  style: GoogleFonts.inter(
                    color: kTextSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: exerciseController,
                  maxLines: 3,
                  style: GoogleFonts.inter(fontSize: 14, color: kTextPrimary),
                  decoration: InputDecoration(
                    hintText: 'Contoh: Bench Press, Incline Dumbbell...',
                    hintStyle: GoogleFonts.inter(
                      color: kTextSecondary.withValues(alpha: 0.5),
                      fontSize: 14,
                    ),
                    filled: true,
                    fillColor: kBgCardLight,
                    contentPadding: const EdgeInsets.all(12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(kRadiusM),
                      borderSide: const BorderSide(color: kDivider),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(kRadiusM),
                      borderSide: const BorderSide(color: kDivider),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(kRadiusM),
                      borderSide: const BorderSide(color: kAccentBlue),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Batal',
                style: GoogleFonts.inter(color: kTextSecondary),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: kAccentBlue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                if (selectedMuscles.isEmpty) return;
                setState(() {
                  _workouts.add(
                    ScheduledWorkout(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      dayName: selectedDay,
                      muscleGroups: List.from(selectedMuscles),
                      exercises: exerciseController.text.trim(),
                    ),
                  );
                  _sync();
                });
                Navigator.pop(ctx);
              },
              child: Text(
                'Simpan',
                style: GoogleFonts.inter(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        backgroundColor: kAccentBlue,
        elevation: 2,
        icon: const Icon(Icons.add, color: Colors.white, size: 20),
        label: Text(
          'Tambah',
          style: GoogleFonts.inter(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ───────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(
                kPaddingL,
                12,
                kPaddingL,
                kPaddingM,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PROGRAM LATIHAN',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: kTextSecondary,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Jadwal Latihan',
                    style: GoogleFonts.inter(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: kTextPrimary,
                    ),
                  ),
                ],
              ),
            ),

            // ── List / Empty ─────────────────────────────────────────────
            Expanded(
              child: _workouts.isEmpty
                  ? const _EmptyState()
                  : _WorkoutList(
                      workouts: _workouts,
                      onDelete: (i) => setState(() {
                        _workouts.removeAt(i);
                        _sync();
                      }),
                      onReorder: (oldIndex, newIndex) {
                        setState(() {
                          if (newIndex > oldIndex) {
                            newIndex -= 1;
                          }
                          final item = _workouts.removeAt(oldIndex);
                          _workouts.insert(newIndex, item);
                          _sync();
                        });
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Empty State ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kAccentBlue.withValues(alpha: 0.08),
            ),
            child: const Icon(
              Icons.fitness_center_rounded,
              size: 34,
              color: kAccentBlue,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Belum ada jadwal',
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: kTextPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap tombol + untuk menambah\nlatihan pertamamu',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: kTextSecondary,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Workout List ──────────────────────────────────────────────────────────────

class _WorkoutList extends StatelessWidget {
  final List<ScheduledWorkout> workouts;
  final ValueChanged<int> onDelete;
  final ReorderCallback onReorder;
  const _WorkoutList({
    required this.workouts,
    required this.onDelete,
    required this.onReorder,
  });

  @override
  Widget build(BuildContext context) {
    void showDetail(BuildContext ctx, int index) {
      final w = workouts[index];
      showModalBottomSheet(
        context: ctx,
        backgroundColor: Theme.of(context).cardColor,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (bottomCtx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(kPaddingL),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Detail Latihan',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: kTextPrimary,
                  ),
                ),
                const SizedBox(height: kPaddingM),
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _getDayColor(w.dayName).withValues(alpha: 0.08),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.fitness_center_rounded,
                          size: 20,
                          color: _getDayColor(w.dayName),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      w.dayName,
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: kPaddingM),
                Text(
                  'Otot yang dilatih:',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: kTextSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: w.muscleGroups
                      .map(
                        (m) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: kAccentBlue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            m,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: kAccentBlue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                if (w.exercises.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Gerakan:',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: kTextSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? kBgCardLightDark
                          : Colors.white,
                      borderRadius: BorderRadius.circular(kRadiusM),
                      border: Border.all(color: kDivider),
                    ),
                    child: Text(
                      w.exercises,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: kTextPrimary,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: kPaddingXL),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Theme.of(context).cardColor,
                      foregroundColor: kAccentRed,
                      elevation: 0,
                      side: BorderSide(
                        color: kAccentRed.withValues(alpha: 0.1),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: Text(
                      'Hapus Latihan',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w700),
                    ),
                    onPressed: () {
                      Navigator.pop(bottomCtx);
                      onDelete(index);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(kPaddingL, 10, kPaddingL, 100),
      itemCount: workouts.length,
      onReorder: onReorder,
      itemBuilder: (ctx, i) {
        final w = workouts[i];
        return GestureDetector(
          key: ValueKey(w.id),
          onTap: () => showDetail(context, i),
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(kPaddingM),
            decoration: BoxDecoration(
              color: kBgCard,
              borderRadius: BorderRadius.circular(kRadiusM),
              border: Border.all(color: kDivider),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.drag_handle_rounded,
                  color: kDivider,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _getDayColor(w.dayName).withValues(alpha: 0.08),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.fitness_center_rounded,
                      size: 18,
                      color: _getDayColor(w.dayName),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        w.dayName,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
                          color: kTextPrimary,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 5,
                        children: w.muscleGroups
                            .map(
                              (m) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: _getDayColor(
                                    w.dayName,
                                  ).withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  m,
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: _getDayColor(w.dayName),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: kDivider, size: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _getDayColor(String day) {
    switch (day) {
      case 'Senin':
        return kAccentBlue;
      case 'Selasa':
        return kAccentPurple;
      case 'Rabu':
        return kAccentOrange;
      case 'Kamis':
        return kAccentGreen;
      case 'Jumat':
        return kAccentRed;
      case 'Sabtu':
        return Colors.teal;
      case 'Minggu':
        return Colors.pink;
      default:
        return kAccentBlue;
    }
  }
}
