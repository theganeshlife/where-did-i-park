import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'config.dart';
import 'location_hub.dart';
import 'notifications.dart';
import 'screens/home_screen.dart';
import 'screens/splash_screen.dart';
import 'store.dart';
import 'theme.dart';
import 'updater.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Inter font'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarContrastEnforced: false,
  ));
  final notifier = Notifier();
  try {
    await notifier.init();
  } catch (e) {
    debugPrint('Notifications unavailable: $e');
  }
  final store = await ParkStore.load();
  final hub = LocationHub(store, notifier);
  final updater = Updater(store.prefs);
  runApp(WhereDidIParkApp(store: store, hub: hub, notifier: notifier, updater: updater));
}

class WhereDidIParkApp extends StatelessWidget {
  const WhereDidIParkApp({super.key, required this.store, required this.hub, required this.notifier, required this.updater});

  final ParkStore store;
  final LocationHub hub;
  final Notifier notifier;
  final Updater updater;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      // All glass panels share one backdrop pass, which keeps blur cheap.
      builder: (context, child) => BackdropGroup(child: child!),
      home: SplashScreen(next: (_) => HomeScreen(store: store, hub: hub, notifier: notifier, updater: updater)),
    );
  }
}
