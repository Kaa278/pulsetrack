class WorkoutDay {
  final String dayName;
  final String shortDay;
  final List<String> muscleGroups;
  final bool isRestDay;
  final String emoji;

  const WorkoutDay({
    required this.dayName,
    required this.shortDay,
    required this.muscleGroups,
    required this.isRestDay,
    required this.emoji,
  });

  String get label {
    if (isRestDay) return 'Rest Day 😴';
    return muscleGroups.join(' + ');
  }
}

// Monday = index 0 (DateTime.monday == 1, so we use weekday - 1)
const List<WorkoutDay> kWeeklySchedule = [
  WorkoutDay(
    dayName: 'Senin',
    shortDay: 'SEN',
    muscleGroups: ['Dada', 'Bisep'],
    isRestDay: false,
    emoji: '💪',
  ),
  WorkoutDay(
    dayName: 'Selasa',
    shortDay: 'SEL',
    muscleGroups: ['Punggung', 'Trisep'],
    isRestDay: false,
    emoji: '🔥',
  ),
  WorkoutDay(
    dayName: 'Rabu',
    shortDay: 'RAB',
    muscleGroups: [],
    isRestDay: true,
    emoji: '😴',
  ),
  WorkoutDay(
    dayName: 'Kamis',
    shortDay: 'KAM',
    muscleGroups: ['Bahu', 'Trapezius'],
    isRestDay: false,
    emoji: '⚡',
  ),
  WorkoutDay(
    dayName: 'Jumat',
    shortDay: 'JUM',
    muscleGroups: ['Kaki', 'Glutes'],
    isRestDay: false,
    emoji: '🦵',
  ),
  WorkoutDay(
    dayName: 'Sabtu',
    shortDay: 'SAB',
    muscleGroups: ['Full Body', 'Core'],
    isRestDay: false,
    emoji: '🏋️',
  ),
  WorkoutDay(
    dayName: 'Minggu',
    shortDay: 'MIN',
    muscleGroups: [],
    isRestDay: true,
    emoji: '😴',
  ),
];

WorkoutDay getTodayWorkout() {
  final weekday = DateTime.now().weekday; // 1=Mon … 7=Sun
  return kWeeklySchedule[weekday - 1];
}

class ScheduledWorkout {
  final String id;
  final String dayName;
  final List<String> muscleGroups;
  final String exercises;

  ScheduledWorkout({
    required this.id,
    required this.dayName,
    required this.muscleGroups,
    required this.exercises,
  });
}
