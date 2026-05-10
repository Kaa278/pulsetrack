import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/constants.dart';
import '../core/storage_service.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  int _dayCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final count = await StorageService.instance.getDayCount();
    if (mounted) {
      setState(() {
        _dayCount = count;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: kAccentBlue))
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: kPaddingL),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),

                    Text(
                      'PRESTASI',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: kTextSecondary,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Laporan & Badge',
                      style: GoogleFonts.inter(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: kTextPrimary,
                      ),
                    ),

                    const SizedBox(height: kPaddingXL),

                    _SummaryCard(dayCount: _dayCount),

                    const SizedBox(height: kPaddingL),

                    Text(
                      'PENCAPAIAN',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: kTextSecondary,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: kPaddingM),
                    _BadgeGrid(dayCount: _dayCount),

                    const SizedBox(height: kPaddingL),

                    Text(
                      'KONSISTENSI 30 HARI',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: kTextSecondary,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: kPaddingM),
                    _ConsistencyGrid(dayCount: _dayCount),

                    const SizedBox(height: kPaddingXL),
                  ],
                ),
              ),
      ),
    );
  }
}

// ── Summary Card ──────────────────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  final int dayCount;
  const _SummaryCard({required this.dayCount});

  @override
  Widget build(BuildContext context) {
    final weeks = (dayCount / 7).floor();
    final restDays = ((dayCount / 7) * 2).floor();
    final activeDays = dayCount - restDays;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(kPaddingL),
      decoration: BoxDecoration(
        color: kAccentBlue,
        borderRadius: BorderRadius.circular(kRadiusL),
        boxShadow: [
          BoxShadow(
            color: kAccentBlue.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatItem(value: '$dayCount', label: 'Total Hari'),
          Container(width: 1, height: 40, color: Colors.white24),
          _StatItem(value: '$weeks', label: 'Minggu'),
          Container(width: 1, height: 40, color: Colors.white24),
          _StatItem(value: '$activeDays', label: 'Latihan'),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  const _StatItem({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            color: Colors.white70,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// ── Badge Grid ────────────────────────────────────────────────────────────────

class _BadgeItem {
  final String name;
  final String desc;
  final int requiredDays;
  final IconData icon;
  const _BadgeItem(this.name, this.desc, this.requiredDays, this.icon);
}

const _badges = [
  _BadgeItem(
    'Ignite',
    '7 hari pertama',
    7,
    Icons.local_fire_department_outlined,
  ),
  _BadgeItem('Warrior', '14 hari latihan', 14, Icons.shield_outlined),
  _BadgeItem('Lightning', '21 hari konsisten', 21, Icons.bolt_outlined),
  _BadgeItem('Champion', '30 hari milestone', 30, Icons.emoji_events_outlined),
  _BadgeItem('Diamond', '60 hari luar biasa', 60, Icons.diamond_outlined),
  _BadgeItem(
    'Legend',
    '90 hari legendaris',
    90,
    Icons.workspace_premium_outlined,
  ),
];

class _BadgeGrid extends StatelessWidget {
  final int dayCount;
  const _BadgeGrid({required this.dayCount});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.88,
      ),
      itemCount: _badges.length,
      itemBuilder: (ctx, i) {
        final badge = _badges[i];
        final unlocked = dayCount >= badge.requiredDays;
        return AnimatedOpacity(
          duration: const Duration(milliseconds: 400),
          opacity: unlocked ? 1.0 : 0.45,
          child: Container(
            decoration: BoxDecoration(
              color: kBgCard,
              borderRadius: BorderRadius.circular(kRadiusM),
              border: Border.all(
                color: unlocked ? kAccentBlue.withValues(alpha: 0.3) : kDivider,
                width: unlocked ? 1.5 : 1,
              ),
              boxShadow: unlocked
                  ? [
                      BoxShadow(
                        color: kAccentBlue.withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: unlocked
                        ? kAccentBlue.withValues(alpha: 0.1)
                        : kBgCardLight,
                  ),
                  child: Icon(
                    badge.icon,
                    size: 22,
                    color: unlocked ? kAccentBlue : kTextSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  badge.name,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: unlocked
                        ? Theme.of(context).colorScheme.onSurface
                        : Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${badge.requiredDays}h',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                if (unlocked)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: kAccentGreen.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Unlocked',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        color: kAccentGreen,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ── Consistency Grid ──────────────────────────────────────────────────────────

class _ConsistencyGrid extends StatelessWidget {
  final int dayCount;
  const _ConsistencyGrid({required this.dayCount});

  @override
  Widget build(BuildContext context) {
    const total = 30;
    final active = dayCount.clamp(0, total);
    return Wrap(
      spacing: 5,
      runSpacing: 5,
      children: List.generate(total, (i) {
        final isActive = i < active;
        final weekPos = (i % 7);
        final isRest = (weekPos == 2 || weekPos == 6) && isActive;
        return Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            color: isRest
                ? kDivider
                : isActive
                ? kAccentBlue.withValues(alpha: 0.75)
                : kBgCardLight,
          ),
        );
      }),
    );
  }
}
