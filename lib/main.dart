import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'data/countries.dart';
import 'data/passport_store.dart';
import 'data/passport_store_impl.dart';
import 'screens/cover_screen.dart';
import 'screens/pages_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  final store = PassportStoreImpl();
  await Future.wait([store.load(), Countries.ensureLoaded()]);
  runApp(ChangeNotifierProvider<PassportStore>.value(
    value: store,
    child: const TravelPassportApp(),
  ));
}

class TravelPassportApp extends StatelessWidget {
  const TravelPassportApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Travel Passport',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2B3A8C),
        scaffoldBackgroundColor: const Color(0xFF3E9E6E),
      ),
      home: Builder(
        builder: (context) => CoverScreen(
          onOpen: () => Navigator.of(context).push(PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 650),
            reverseTransitionDuration: const Duration(milliseconds: 450),
            pageBuilder: (_, _, _) => const PagesScreen(),
            transitionsBuilder: (_, a, _, child) =>
                FadeTransition(opacity: a, child: child),
          )),
        ),
      ),
    );
  }
}
