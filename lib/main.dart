import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/constants.dart';
import 'core/app_settings.dart';
import 'core/storage_service.dart';
import 'main_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://qjlouyiykkqrhtjelkzi.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InFqbG91eWl5a2txcmh0amVsa3ppIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzQzNDk4MDksImV4cCI6MjA4OTkyNTgwOX0.kaNSUcJ9ZHzsMwEQ5R8wHOoec3YectKFBcwv_9aT8-U',
  );

  await AppSettings.load();
  await StorageService.instance.initIfNeeded();
  runApp(const PulseTrackApp());
}

class PulseTrackApp extends StatelessWidget {
  const PulseTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppSettings.themeNotifier,
      builder: (context, mode, child) {
        final isDark = mode == ThemeMode.dark;
        SystemChrome.setSystemUIOverlayStyle(
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
          ),
        );
        return MaterialApp(
          title: kAppName,
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: _buildLight(),
          darkTheme: _buildDark(),
          home: const MainScreen(),
        );
      },
    );
  }

  // ── Light theme ───────────────────────────────────────────────────────────
  ThemeData _buildLight() {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: kBgLight,
      cardColor: kBgCard,
      colorScheme: const ColorScheme.light(
        surface: kBgLight,
        primary: kAccentBlue,
        secondary: kAccentPurple,
        onSurface: kTextPrimary,
        surfaceTint: Colors.transparent,
      ),
      cardTheme: const CardThemeData(
        surfaceTintColor: Colors.transparent,
        color: kBgCard,
      ),
      navigationBarTheme: _navBar(kBgCard, kTextPrimary, kTextSecondary),
      dialogTheme: DialogThemeData(
        backgroundColor: kBgCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadiusL),
        ),
      ),
      textTheme: GoogleFonts.interTextTheme(
        base.textTheme,
      ).apply(bodyColor: kTextPrimary, displayColor: kTextPrimary),
    );
  }

  // ── Dark theme ────────────────────────────────────────────────────────────
  ThemeData _buildDark() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: kBgDark,
      colorScheme: const ColorScheme.dark(
        surface: kBgDark,
        primary: kAccentBlue,
        secondary: kAccentPurple,
        onSurface: kTextPrimaryDark,
      ),
      navigationBarTheme: _navBar(
        kBgCardDark,
        kTextPrimaryDark,
        kTextSecondaryDark,
      ),
      dividerColor: kDividerDark,
      dialogTheme: DialogThemeData(
        backgroundColor: kBgCardDark,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadiusL),
        ),
      ),
      cardColor: kBgCardDark,
      textTheme: GoogleFonts.interTextTheme(
        base.textTheme,
      ).apply(bodyColor: kTextPrimaryDark, displayColor: kTextPrimaryDark),
    );
  }

  NavigationBarThemeData _navBar(
    Color bg,
    Color onSurface,
    Color onSurfaceVariant,
  ) {
    return NavigationBarThemeData(
      backgroundColor: bg,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      indicatorColor: kAccentBlue.withValues(alpha: 0.12),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final sel = states.contains(WidgetState.selected);
        return GoogleFonts.inter(
          fontSize: 11,
          fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
          color: sel ? kAccentBlue : onSurfaceVariant,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final sel = states.contains(WidgetState.selected);
        return IconThemeData(
          color: sel ? kAccentBlue : onSurfaceVariant,
          size: 22,
        );
      }),
    );
  }
}
