import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/constants.dart';
import '../core/supabase_service.dart';
import '../core/storage_service.dart';
import '../core/app_settings.dart';

class AuthDialog extends StatefulWidget {
  const AuthDialog({super.key});

  @override
  State<AuthDialog> createState() => _AuthDialogState();
}

class _AuthDialogState extends State<AuthDialog> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSignUp = false;
  bool _loading = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (_isSignUp) {
        await SupabaseService.instance.signUp(
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );
      } else {
        await SupabaseService.instance.signIn(
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );
      }

      // Migration: Sync local data to cloud on successful login/signup
      final localWorkouts = await StorageService.instance.getWorkouts();
      final localStartDate = await StorageService.instance.getStartDate();
      final localName = AppSettings.nameNotifier.value;
      final localBio = AppSettings.bioNotifier.value;

      await SupabaseService.instance.syncAllLocalToCloud(
        localWorkouts: localWorkouts,
        localStartDate: localStartDate,
        localName: localName,
        localBio: localBio,
      );

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      String msg = e.toString();
      if (msg.contains('SocketException') || msg.contains('host lookup')) {
        msg = 'Koneksi gagal. Pastikan internet kamu aktif dan coba lagi.';
      }
      setState(() => _error = msg);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      title: Column(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: kAccentBlue.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.lock_person_rounded, color: kAccentBlue),
          ),
          const SizedBox(height: 16),
          Text(
            _isSignUp ? 'Buat Akun Baru' : 'Selamat Datang',
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w800,
              fontSize: 22,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _isSignUp
                ? 'Mulai perjalanan sehatmu hari ini'
                : 'Masuk untuk lanjut tracking latihanmu',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_error != null)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: kAccentRed.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: kAccentRed.withValues(alpha: 0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: kAccentRed,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _error!,
                        style: GoogleFonts.inter(
                          color: kAccentRed,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            TextField(
              controller: _emailController,
              decoration: InputDecoration(
                filled: true,
                fillColor: Theme.of(context).brightness == Brightness.dark
                    ? kBgCardLightDark
                    : kBgCardLight.withValues(alpha: 0.5),
                prefixIcon: const Icon(Icons.email_outlined, size: 20),
                labelText: 'Email',
                labelStyle: GoogleFonts.inter(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.5),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordController,
              decoration: InputDecoration(
                filled: true,
                fillColor: Theme.of(context).brightness == Brightness.dark
                    ? kBgCardLightDark
                    : kBgCardLight.withValues(alpha: 0.5),
                prefixIcon: const Icon(Icons.lock_outline, size: 20),
                labelText: 'Password',
                labelStyle: GoogleFonts.inter(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.5),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              obscureText: true,
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => setState(() {
                _isSignUp = !_isSignUp;
                _error = null;
              }),
              child: Text(
                _isSignUp
                    ? 'Sudah punya akun? Masuk di sini'
                    : 'Belum punya akun? Daftar sekarang',
                style: GoogleFonts.inter(
                  color: kAccentBlue,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      actions: [
        SizedBox(
          width: double.infinity,
          height: 50,
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: kAccentBlue),
                )
              : FilledButton(
                  onPressed: _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: kAccentBlue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    _isSignUp ? 'Daftar Sekarang' : 'Masuk ke Akun',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
