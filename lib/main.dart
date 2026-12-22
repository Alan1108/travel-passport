import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'data/cities.dart';
import 'data/countries.dart';
import 'data/passport_store.dart';
import 'data/passport_stats.dart';
import 'data/passport_store_impl.dart';
import 'l10n/l10n.dart';
import 'theme/app_theme.dart';
import 'theme/type.dart';
import 'screens/cover_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/pages_screen.dart';
import 'widgets/dot_map.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Fonts are bundled in assets/google_fonts/, so text never depends on the
  // network (no download on first launch, works offline).
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(_fontLicenses);
  SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light, // Android: light icons
      statusBarBrightness: Brightness.dark, // iOS: light text
    ),
  );
  final store = PassportStoreImpl();
  await Future.wait([
    store.load(),
    Countries.ensureLoaded(),
    Cities.ensureLoaded(),
    PassportStats.ensureLoaded(),
    initL10nDates(),
    AppType.preload().catchError((_) {}),
    LandMask.load().then((_) {}, onError: (_) {}),
  ]);
  runApp(
    ChangeNotifierProvider<PassportStore>.value(
      value: store,
      child: const TravelPassportApp(),
    ),
  );
}

class TravelPassportApp extends StatelessWidget {
  const TravelPassportApp({super.key});

  @override
  Widget build(BuildContext context) {
    final language = context.select<PassportStore, String>(
      (s) => s.profile.language,
    );
    return L10nRoot(
      language: language,
      builder: (context, lang) => MaterialApp(
        title: 'Not At Home',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: Locale(lang),
        supportedLocales: const [Locale('es'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        // Night screens: light status bar. Paper screens (add stamp) wrap
        // themselves in their own dark AnnotatedRegion, which wins while shown.
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light, // Android
            statusBarBrightness: Brightness.dark, // iOS
          ),
          child: child!,
        ),
        home: const _OnboardingGate(),
      ),
    );
  }
}

/// Shows onboarding on first launch, then fades to the cover.
class _OnboardingGate extends StatelessWidget {
  const _OnboardingGate();

  @override
  Widget build(BuildContext context) {
    final onboarded = context.select<PassportStore, bool>(
      (s) => s.profile.onboarded,
    );
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 700),
      child: onboarded
          ? Builder(
              key: const ValueKey('cover'),
              builder: (context) => CoverScreen(
                onOpen: () => Navigator.of(context).push(
                  PageRouteBuilder(
                    // Soft hand-over: the cover screen dissolves while the book
                    // screen comes in, then the passport zooms in and swings open.
                    transitionDuration: const Duration(milliseconds: 420),
                    reverseTransitionDuration: const Duration(
                      milliseconds: 420,
                    ),
                    pageBuilder: (_, _, _) => const PagesScreen(),
                    transitionsBuilder: (_, a, _, child) => FadeTransition(
                      opacity: CurvedAnimation(
                        parent: a,
                        curve: const Interval(0.25, 1.0, curve: Curves.easeOut),
                      ),
                      child: child,
                    ),
                  ),
                ),
              ),
            )
          : const OnboardingScreen(key: ValueKey('onboarding')),
    );
  }
}

/// OFL / Apache licences of the bundled fonts, shown in the licence page.
Stream<LicenseEntry> _fontLicenses() async* {
  const files = {
    'Anton': 'OFL-anton.txt',
    'Archivo Narrow': 'OFL-archivonarrow.txt',
    'Instrument Serif': 'OFL-instrumentserif.txt',
    'Share Tech Mono': 'OFL-sharetechmono.txt',
    'Special Elite': 'LICENSE-specialelite.txt',
  };
  for (final e in files.entries) {
    final text = await rootBundle.loadString('assets/google_fonts/${e.value}');
    yield LicenseEntryWithLineBreaks([e.key], text);
  }
}
