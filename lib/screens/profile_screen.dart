import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/constants.dart';
import '../core/app_settings.dart';
import '../core/storage_service.dart';
import '../core/supabase_service.dart';
import '../widgets/auth_dialog.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Listen to notifiers
  @override
  void initState() {
    super.initState();
    AppSettings.nameNotifier.addListener(_refresh);
    AppSettings.bioNotifier.addListener(_refresh);
    AppSettings.notificationsNotifier.addListener(_refresh);
    AppSettings.themeNotifier.addListener(_refresh);
    AppSettings.avatarNotifier.addListener(_refresh);
    _loadProfile();
    _authSubscription = SupabaseService.instance.authStateChanges.listen((_) {
      _loadProfile();
      _refresh();
    });
  }

  Future<void> _loadProfile() async {
    final profile = await SupabaseService.instance.fetchProfile();
    if (profile != null) {
      // 1. If cloud has data, pull to local
      if (profile['display_name'] != null) {
        await AppSettings.setName(profile['display_name']);
      }
      if (profile['bio'] != null) {
        await AppSettings.setBio(profile['bio']);
      }
      if (profile['start_date'] != null) {
        await StorageService.instance.saveStartDate(
          DateTime.parse(profile['start_date']),
        );
      }

      // 2. If cloud is missing data but local has it, push to cloud
      if (profile['display_name'] == null || profile['bio'] == null) {
        await SupabaseService.instance.saveProfile(
          name: AppSettings.nameNotifier.value,
          bio: AppSettings.bioNotifier.value,
        );
      }
      if (profile['avatar_url'] != null && profile['avatar_url'].isNotEmpty) {
        await AppSettings.setAvatar(profile['avatar_url']);
      }
      _refresh();
    }
  }

  StreamSubscription<AuthState>? _authSubscription;

  @override
  void dispose() {
    AppSettings.nameNotifier.removeListener(_refresh);
    AppSettings.bioNotifier.removeListener(_refresh);
    AppSettings.notificationsNotifier.removeListener(_refresh);
    AppSettings.themeNotifier.removeListener(_refresh);
    AppSettings.avatarNotifier.removeListener(_refresh);
    _authSubscription?.cancel();
    super.dispose();
  }

  void _refresh() => setState(() {});

  Future<void> _pickAvatar() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: kAccentBlue,
              ),
              title: Text(
                'Pilih dari Galeri',
                style: GoogleFonts.inter(
                  color: Theme.of(ctx).colorScheme.onSurface,
                ),
              ),
              onTap: () async {
                Navigator.pop(ctx);
                final picker = ImagePicker();
                final image = await picker.pickImage(
                  source: ImageSource.gallery,
                );
                if (image != null) {
                  final bytes = await image.readAsBytes();
                  final base64String = base64Encode(bytes);
                  final dataUri = 'data:image/jpeg;base64,$base64String';

                  await AppSettings.setAvatar(dataUri);
                  // Upload to Supabase if logged in
                  if (SupabaseService.instance.currentUser != null) {
                    await SupabaseService.instance.saveProfile(
                      avatarUrl: dataUri,
                    );
                  }
                }
              },
            ),
            if (AppSettings.avatarNotifier.value != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: kAccentRed),
                title: Text(
                  'Hapus Foto',
                  style: GoogleFonts.inter(color: kAccentRed),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  await AppSettings.setAvatar(null);
                  if (SupabaseService.instance.currentUser != null) {
                    await SupabaseService.instance.saveProfile(avatarUrl: '');
                  }
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ── Edit naam & bio ────────────────────────────────────────────────────────
  Future<void> _editProfile() async {
    final nameCtrl = TextEditingController(
      text: AppSettings.nameNotifier.value,
    );
    final bioCtrl = TextEditingController(text: AppSettings.bioNotifier.value);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Edit Profil',
          style: GoogleFonts.inter(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Detail Profil',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.6),
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: nameCtrl,
              style: GoogleFonts.inter(color: kTextPrimary),
              decoration: InputDecoration(
                filled: true,
                fillColor: Theme.of(context).brightness == Brightness.dark
                    ? kBgCardLightDark
                    : kBgCardLight,
                prefixIcon: const Icon(
                  Icons.person_outline,
                  color: kAccentBlue,
                ),
                labelText: 'Nama Lengkap',
                labelStyle: GoogleFonts.inter(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.5),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: bioCtrl,
              style: GoogleFonts.inter(
                color: Theme.of(context).colorScheme.onSurface,
              ),
              maxLength: 30,
              decoration: InputDecoration(
                filled: true,
                fillColor: Theme.of(context).brightness == Brightness.dark
                    ? kBgCardLightDark
                    : kBgCardLight,
                prefixIcon: const Icon(
                  Icons.auto_awesome_outlined,
                  color: kAccentBlue,
                ),
                labelText: 'Tagline / Bio Singkat',
                labelStyle: GoogleFonts.inter(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.5),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Batal',
              style: GoogleFonts.inter(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: kAccentBlue,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              await AppSettings.setName(
                nameCtrl.text.trim().isEmpty
                    ? 'Anonymous'
                    : nameCtrl.text.trim(),
              );
              await AppSettings.setBio(
                bioCtrl.text.trim().isEmpty
                    ? 'Djawa adalah koentji'
                    : bioCtrl.text.trim(),
              );
              await SupabaseService.instance.saveProfile(
                name: nameCtrl.text.trim(),
                bio: bioCtrl.text.trim(),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(
              'Simpan',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  // ── Ekspor data ────────────────────────────────────────────────────────────
  Future<void> _exportData() async {
    final dayCount = await StorageService.instance.getDayCount();
    final startDate = await StorageService.instance.getStartDate();

    const monthNames = [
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
    const dayNames = [
      '',
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];

    final startStr = startDate != null
        ? '${dayNames[startDate.weekday]}, ${startDate.day} '
              '${monthNames[startDate.month]} ${startDate.year}'
        : '—';

    final exportText =
        'PulseTrack Export\n'
        '=================\n'
        'Nama      : ${AppSettings.nameNotifier.value}\n'
        'Streak    : $dayCount hari\n'
        'Dimulai   : $startStr\n'
        'Diekspor  : ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}\n';

    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Ekspor Data',
          style: GoogleFonts.inter(
            color: kTextPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: kBgCardLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kDivider),
              ),
              child: Text(
                exportText,
                style: GoogleFonts.robotoMono(
                  fontSize: 12,
                  color: kTextPrimary,
                  height: 1.6,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Salin teks di atas untuk menyimpan data kamu.',
              style: GoogleFonts.inter(fontSize: 12, color: kTextSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Tutup',
              style: GoogleFonts.inter(color: kTextSecondary),
            ),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: kAccentBlue,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.copy, size: 16),
            label: Text(
              'Salin',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700),
            ),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: exportText));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Data disalin ke clipboard',
                    style: GoogleFonts.inter(color: Colors.white),
                  ),
                  backgroundColor: kAccentBlue,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  margin: const EdgeInsets.all(16),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ── Impor data (set custom start date) ────────────────────────────────────
  Future<void> _importData() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2020),
      lastDate: now,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: kAccentBlue),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    await StorageService.instance.saveStartDate(picked);
    await SupabaseService.instance.saveProfile(startDate: picked);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Tanggal mulai diperbarui',
          style: GoogleFonts.inter(color: Colors.white),
        ),
        backgroundColor: kAccentGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ── Hapus semua data ───────────────────────────────────────────────────────
  Future<void> _clearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Hapus Semua Data?',
          style: GoogleFonts.inter(
            color: kTextPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Seluruh data (streak, nama, pengaturan) akan dihapus permanen. '
          'Tindakan ini tidak bisa dibatalkan.',
          style: GoogleFonts.inter(color: kTextSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Batal',
              style: GoogleFonts.inter(color: kTextSecondary),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: kAccentRed,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Hapus',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await AppSettings.clearAll();
      await StorageService.instance.initIfNeeded();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Semua data telah dihapus',
            style: GoogleFonts.inter(color: Colors.white),
          ),
          backgroundColor: kAccentRed,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Column(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: kAccentRed.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.logout_rounded, color: kAccentRed),
            ),
            const SizedBox(height: 16),
            Text(
              'Keluar Akun?',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w800,
                fontSize: 20,
                color: kTextPrimary,
              ),
            ),
          ],
        ),
        content: Text(
          'Kamu akan keluar dari akun ini. Data yang sudah tersinkronisasi akan tetap aman di cloud.',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 14,
            color: kTextSecondary,
            height: 1.5,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: BorderSide(color: kDivider),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Batal',
                    style: GoogleFonts.inter(
                      color: kTextSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: FilledButton.styleFrom(
                    backgroundColor: kAccentRed,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Keluar',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await SupabaseService.instance.signOut();
    }
  }

  // ── Theme picker ───────────────────────────────────────────────────────────
  Future<void> _pickTheme() async {
    final current = AppSettings.themeNotifier.value;
    await showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(
          'Pilih Tema',
          style: GoogleFonts.inter(
            color: kTextPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        children: [
          _ThemeOption(
            label: 'Light',
            icon: Icons.wb_sunny_outlined,
            selected: current == ThemeMode.light,
            onTap: () async {
              await AppSettings.setTheme(ThemeMode.light);
              if (ctx.mounted) Navigator.pop(ctx);
            },
          ),
          _ThemeOption(
            label: 'Dark',
            icon: Icons.nights_stay_outlined,
            selected: current == ThemeMode.dark,
            onTap: () async {
              await AppSettings.setTheme(ThemeMode.dark);
              if (ctx.mounted) Navigator.pop(ctx);
            },
          ),
          _ThemeOption(
            label: 'Ikuti Sistem',
            icon: Icons.brightness_auto_outlined,
            selected: current == ThemeMode.system,
            onTap: () async {
              await AppSettings.setTheme(ThemeMode.system);
              if (ctx.mounted) Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
  }

  // ── Language picker ────────────────────────────────────────────────────────
  void _pickLanguage() {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(
          'Pilih Bahasa',
          style: GoogleFonts.inter(
            color: kTextPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        children: [
          _LangOption(
            flag: 'ID',
            label: 'Indonesia',
            selected: true,
            onTap: () => Navigator.pop(ctx),
          ),
          _LangOption(
            flag: 'EN',
            label: 'English',
            selected: false,
            onTap: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Segera hadir!',
                    style: GoogleFonts.inter(color: Colors.white),
                  ),
                  backgroundColor: kTextSecondary,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  margin: const EdgeInsets.all(16),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showDeveloperInfo() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF161B26) : kBgCard;

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),

            // Header Icon
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kAccentBlue, Color(0xFF6366F1)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: kAccentBlue.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.code_rounded,
                color: Colors.white,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Info Developer',
              style: GoogleFonts.inter(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: kTextPrimary,
              ),
            ),
            Text(
              'Follow & Chat untuk info lebih lanjut',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: kTextSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 32),

            // Social Buttons
            _SocialRow(
              icon: FontAwesomeIcons.instagram,
              color: const Color(0xFFE4405F),
              label: 'Instagram',
              value: '@errdhikaa',
              onTap: () =>
                  launchUrl(Uri.parse('https://instagram.com/errdhikaa')),
            ),
            const SizedBox(height: 12),
            _SocialRow(
              icon: FontAwesomeIcons.tiktok,
              color: isDark ? Colors.white : Colors.black,
              label: 'TikTok',
              value: '@errdhikaa',
              onTap: () =>
                  launchUrl(Uri.parse('https://tiktok.com/@errdhikaa')),
            ),
            const SizedBox(height: 12),
            _SocialRow(
              icon: FontAwesomeIcons.whatsapp,
              color: const Color(0xFF25D366),
              label: 'WhatsApp Admin',
              value: '+62 851-7672-9586',
              onTap: () => launchUrl(Uri.parse('https://wa.me/6285176729586')),
            ),
            const SizedBox(height: 32),

            // Footer
            Text(
              'Dibuat dengan ❤️ oleh errdhikaa',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  // ── Theme label helper ─────────────────────────────────────────────────────
  String get _themeLabel {
    switch (AppSettings.themeNotifier.value) {
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
      case ThemeMode.system:
        return 'Sistem';
    }
  }

  String _maskEmail(String? email) {
    if (email == null) return '';
    final parts = email.split('@');
    if (parts.length < 2) return email;
    final name = parts[0];
    final domain = parts[1];
    if (name.length <= 3) return '***@$domain';
    return '${name.substring(0, 3)}***@$domain';
  }

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;
    final cardBorder = Theme.of(context).dividerColor;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: kPaddingL),
          child: Column(
            children: [
              const SizedBox(height: 12),

              // ── Avatar ──────────────────────────────────────────────────
              _AvatarHeader(
                name: AppSettings.nameNotifier.value,
                bio: AppSettings.bioNotifier.value,
                avatarPath: AppSettings.avatarNotifier.value,
                cardColor: cardColor,
                cardBorder: cardBorder,
                onAvatarEdit: _pickAvatar,
                onProfileEdit: _editProfile,
              ),

              const SizedBox(height: kPaddingL),

              // ── APLIKASI ────────────────────────────────────────────────
              _SectionLabel('APLIKASI'),
              _Tile(
                cardColor: cardColor,
                cardBorder: cardBorder,
                icon: Icons.notifications_outlined,
                label: 'Notifikasi Harian',
                trailing: Switch(
                  value: AppSettings.notificationsNotifier.value,
                  activeTrackColor: kAccentBlue,
                  onChanged: (v) => AppSettings.setNotifications(v),
                ),
              ),
              _Tile(
                cardColor: cardColor,
                cardBorder: cardBorder,
                icon: Icons.wb_sunny_outlined,
                label: 'Tema',
                value: _themeLabel,
                onTap: _pickTheme,
              ),
              _Tile(
                cardColor: cardColor,
                cardBorder: cardBorder,
                icon: Icons.language_outlined,
                label: 'Bahasa',
                value: 'Indonesia',
                onTap: _pickLanguage,
              ),

              const SizedBox(height: kPaddingL),

              // ── DATA ─────────────────────────────────────────────────────
              _SectionLabel('DATA'),
              _Tile(
                cardColor: cardColor,
                cardBorder: cardBorder,
                icon: Icons.backup_outlined,
                label: 'Ekspor Data',
                onTap: _exportData,
              ),
              _Tile(
                cardColor: cardColor,
                cardBorder: cardBorder,
                icon: Icons.restore_outlined,
                label: 'Ubah Tanggal Mulai',
                onTap: _importData,
              ),
              _Tile(
                cardColor: cardColor,
                cardBorder: cardBorder,
                icon: Icons.delete_outline,
                label: 'Hapus Semua Data',
                iconColor: kAccentRed,
                labelColor: kAccentRed,
                onTap: _clearAll,
              ),

              const SizedBox(height: kPaddingL),

              // ── TENTANG ───────────────────────────────────────────────────
              _SectionLabel('TENTANG'),
              _Tile(
                cardColor: cardColor,
                cardBorder: cardBorder,
                icon: Icons.info_outline,
                label: 'Versi Aplikasi',
                value: '1.0.0',
              ),

              const SizedBox(height: kPaddingL),

              // ── DEVELOPER ────────────────────────────────────────────────
              _SectionLabel('DEVELOPER'),
              _Tile(
                cardColor: cardColor,
                cardBorder: cardBorder,
                icon: Icons.contact_support_outlined,
                label: 'Info Developer',
                onTap: _showDeveloperInfo,
              ),

              const SizedBox(height: kPaddingL),

              // ── AKUN ────────────────────────────────────────────────────
              _SectionLabel('AKUN'),
              if (SupabaseService.instance.currentUser != null) ...[
                _Tile(
                  cardColor: cardColor,
                  cardBorder: cardBorder,
                  icon: Icons.alternate_email,
                  label: 'Email',
                  value: _maskEmail(
                    SupabaseService.instance.currentUser!.email,
                  ),
                ),
                _Tile(
                  cardColor: cardColor,
                  cardBorder: cardBorder,
                  icon: Icons.logout,
                  label: 'Keluar Akun',
                  labelColor: kAccentRed,
                  iconColor: kAccentRed,
                  onTap: _confirmSignOut,
                ),
              ] else
                _Tile(
                  cardColor: kAccentBlue.withValues(alpha: 0.1),
                  cardBorder: kAccentBlue.withValues(alpha: 0.3),
                  icon: Icons.login_rounded,
                  iconColor: kAccentBlue,
                  label: 'Masuk / Daftar Sekarang',
                  labelColor: kAccentBlue,
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => const AuthDialog(),
                    );
                  },
                ),

              const SizedBox(height: kPaddingXL + 24),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Avatar Header ─────────────────────────────────────────────────────────────

class _AvatarHeader extends StatelessWidget {
  final String name;
  final String bio;
  final String? avatarPath;
  final Color cardColor;
  final Color cardBorder;
  final VoidCallback onAvatarEdit;
  final VoidCallback onProfileEdit;

  const _AvatarHeader({
    required this.name,
    required this.bio,
    this.avatarPath,
    required this.cardColor,
    required this.cardBorder,
    required this.onAvatarEdit,
    required this.onProfileEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: kAccentBlue.withValues(alpha: 0.1),
                border: Border.all(
                  color: kAccentBlue.withValues(alpha: 0.2),
                  width: 2,
                ),
                image: avatarPath != null
                    ? DecorationImage(
                        image: avatarPath!.startsWith('http')
                            ? NetworkImage(avatarPath!) as ImageProvider
                            : avatarPath!.startsWith('data:image')
                            ? MemoryImage(
                                    base64Decode(avatarPath!.split(',').last),
                                  )
                                  as ImageProvider
                            : FileImage(File(avatarPath!)),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: avatarPath == null
                  ? const Center(
                      child: Icon(
                        Icons.person_rounded,
                        size: 44,
                        color: kAccentBlue,
                      ),
                    )
                  : null,
            ),
            GestureDetector(
              onTap: onAvatarEdit,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: cardColor,
                  border: Border.all(color: cardBorder),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: const Icon(Icons.edit, size: 14, color: kAccentBlue),
              ),
            ),
          ],
        ),
        const SizedBox(height: kPaddingM),
        GestureDetector(
          onTap: onProfileEdit,
          behavior: HitTestBehavior.opaque,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Column(
                  children: [
                    Text(
                      name,
                      style: GoogleFonts.inter(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: kTextPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      bio,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: kTextSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.edit, size: 16, color: kTextSecondary),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Shared tile widget ────────────────────────────────────────────────────────

class _Tile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final Widget? trailing;
  final Color? iconColor;
  final Color? labelColor;
  final VoidCallback? onTap;
  final Color cardColor;
  final Color cardBorder;

  const _Tile({
    required this.icon,
    required this.label,
    required this.cardColor,
    required this.cardBorder,
    this.value,
    this.trailing,
    this.iconColor,
    this.labelColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(kRadiusM),
          border: Border.all(color: cardBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: ListTile(
          leading: Icon(icon, color: iconColor ?? kTextSecondary, size: 20),
          title: Text(
            label,
            style: GoogleFonts.inter(
              color: labelColor ?? Theme.of(context).colorScheme.onSurface,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          trailing:
              trailing ??
              (value != null
                  ? Text(
                      value!,
                      style: GoogleFonts.inter(
                        color: kTextSecondary,
                        fontSize: 13,
                      ),
                    )
                  : onTap != null
                  ? const Icon(
                      Icons.chevron_right,
                      color: kTextSecondary,
                      size: 18,
                    )
                  : null),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kRadiusM),
          ),
        ),
      ),
    );
  }
}

// ── Section label ─────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: kTextSecondary,
            letterSpacing: 2,
          ),
        ),
      ),
    );
  }
}

// ── Theme option ──────────────────────────────────────────────────────────────

class _ThemeOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: selected ? kAccentBlue : kTextSecondary),
      title: Text(
        label,
        style: GoogleFonts.inter(
          color: selected ? kAccentBlue : kTextPrimary,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
        ),
      ),
      trailing: selected
          ? const Icon(Icons.check, color: kAccentBlue, size: 18)
          : null,
      onTap: onTap,
    );
  }
}

// ── Language option ───────────────────────────────────────────────────────────

class _LangOption extends StatelessWidget {
  final String flag;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LangOption({
    required this.flag,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected
              ? kAccentBlue.withValues(alpha: 0.1)
              : Theme.of(context).brightness == Brightness.dark
              ? kBgCardLightDark
              : kBgCardLight,
          border: Border.all(color: selected ? kAccentBlue : kDivider),
        ),
        child: Center(
          child: Text(
            flag,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: selected
                  ? kAccentBlue
                  : Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
      ),
      title: Text(
        label,
        style: GoogleFonts.inter(
          color: selected ? kAccentBlue : kTextPrimary,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
        ),
      ),
      trailing: selected
          ? const Icon(Icons.check, color: kAccentBlue, size: 18)
          : null,
      onTap: onTap,
    );
  }
}

// ── Social Row Widget ──────────────────────────────────────────────────────────

class _SocialRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _SocialRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: kDivider.withValues(alpha: isDark ? 0.1 : 0.5),
          ),
        ),
        child: Row(
          children: [
            FaIcon(icon, color: color, size: 24),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    value,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: kTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.open_in_new_rounded,
              size: 16,
              color: kTextSecondary.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }
}
