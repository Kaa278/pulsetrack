import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../core/constants.dart';
import '../core/storage_service.dart';
import '../core/supabase_service.dart';
import '../widgets/progress_circle.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _dayCount = 1;
  DateTime? _startDate;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await StorageService.instance.initIfNeeded();
    final count = await StorageService.instance.getDayCount();
    final start = await StorageService.instance.getStartDate();

    // Sync from Supabase if logged in
    final profile = await SupabaseService.instance.fetchProfile();
    DateTime? effectiveStart = start;
    if (profile != null) {
      if (profile['start_date'] != null) {
        effectiveStart = DateTime.parse(profile['start_date']);
        if (effectiveStart != start) {
          await StorageService.instance.saveStartDate(effectiveStart);
        }
      } else if (start != null) {
        // Cloud is empty but local has data -> Sync to cloud
        await SupabaseService.instance.saveProfile(startDate: start);
      }
    }

    if (mounted) {
      setState(() {
        _dayCount = count;
        _startDate = effectiveStart;
        _loading = false;
      });
    }
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Reset Streak?',
          style: GoogleFonts.inter(
            color: kTextPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Streak akan direset ke hari ini. Semua progres sebelumnya akan hilang.',
          style: GoogleFonts.inter(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Batal',
              style: GoogleFonts.inter(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Reset',
              style: GoogleFonts.inter(
                color: kAccentRed,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await StorageService.instance.resetStreak();
      final newStart = await StorageService.instance.getStartDate();
      await SupabaseService.instance.saveProfile(startDate: newStart);
      _load();
    }
  }

  static const _monthNames = [
    '',
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  static const _dayNames = [
    '',
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  String get _startedOnText {
    if (_startDate == null) return '—';
    final d = _startDate!;
    return '${_dayNames[d.weekday]}, ${d.day} ${_monthNames[d.month]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Skeletonizer(
          enabled: _loading,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: kPaddingL),
            child: Column(
              children: [
                const SizedBox(height: 12),

                // ── Label ──────────────────────────────────────────────
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'STREAK LATIHAN',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.6),
                      letterSpacing: 2,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    kAppName,
                    style: GoogleFonts.inter(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // ── Progress Circle ────────────────────────────────────
                ProgressCircle(dayCount: _loading ? 99 : _dayCount, size: 220),

                const SizedBox(height: kPaddingM),
                Text(
                  'hari berturut-turut',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: kPaddingXL),

                // ── Started-On Card ────────────────────────────────────
                _StartedOnCard(
                  text: _loading ? 'Senin, 01 Januari 2026' : _startedOnText,
                ),

                const SizedBox(height: kPaddingL),

                // ── Milestone chips ────────────────────────────────────
                _MilestoneRow(dayCount: _loading ? 0 : _dayCount),

                const SizedBox(height: 20),

                // ── Reset Button ───────────────────────────────────────
                Center(
                  child: TextButton.icon(
                    onPressed: _loading ? null : _confirmReset,
                    icon: Icon(
                      Icons.restart_alt_rounded,
                      color: kAccentRed.withValues(alpha: 0.7),
                      size: 18,
                    ),
                    label: Text(
                      'Reset',
                      style: GoogleFonts.inter(
                        color: kAccentRed.withValues(alpha: 0.7),
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      backgroundColor: kAccentRed.withValues(alpha: 0.05),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(100),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Started-On Card ───────────────────────────────────────────────────────────

class _StartedOnCard extends StatelessWidget {
  final String text;
  const _StartedOnCard({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: kPaddingL,
        vertical: kPaddingM,
      ),
      decoration: BoxDecoration(
        color: kBgCard,
        borderRadius: BorderRadius.circular(kRadiusL),
        border: Border.all(color: kDivider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kAccentBlue.withValues(alpha: 0.08),
            ),
            child: const Center(
              child: Icon(Icons.flag_rounded, color: kAccentBlue, size: 20),
            ),
          ),
          const SizedBox(width: kPaddingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dimulai pada',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: kTextSecondary,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    color: kTextPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Milestone Row ─────────────────────────────────────────────────────────────

class _MilestoneRow extends StatelessWidget {
  final int dayCount;
  const _MilestoneRow({required this.dayCount});

  @override
  Widget build(BuildContext context) {
    final milestones = [
      _Milestone(days: 7, label: '7h'),
      _Milestone(days: 14, label: '14h'),
      _Milestone(days: 30, label: '30h'),
      _Milestone(days: 60, label: '60h'),
    ];
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: milestones.map((m) {
        final reached = dayCount >= m.days;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: reached
                      ? kAccentBlue.withValues(alpha: 0.1)
                      : kBgCardLight,
                  border: Border.all(
                    color: reached ? kAccentBlue : kDivider,
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Icon(
                    reached ? Icons.check_rounded : Icons.lock_outline_rounded,
                    size: 20,
                    color: reached ? kAccentBlue : kTextSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                m.label,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  color: reached ? kAccentBlue : kTextSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _Milestone {
  final int days;
  final String label;
  const _Milestone({required this.days, required this.label});
}
