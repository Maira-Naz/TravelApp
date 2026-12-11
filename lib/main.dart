import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'firebase_options.dart';
import 'core/core.dart';
import 'features/auth/welcome_screen.dart';
import 'features/home/shell_screen.dart';
import 'core/storage.dart';
import 'core/app_state.dart';
import 'features/auth/auth.dart';
import 'package:workmanager/workmanager.dart';
import 'features/alerts/alerts_service.dart';
import 'features/notifications/notifications_service.dart';

/// App band ho tab ye chalta hai. Alag isolate hai, is liye sab dobara load karna parta hai.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      await Store.init();
      final user = await FirebaseAuth.instance.authStateChanges().first;
      if (user == null) return true;
      await Auth.startSession(user);
      await AlertService.checkAllTrips();
      await FirebaseFirestore.instance.waitForPendingWrites().timeout(const Duration(seconds: 10));
    } catch (e) {
      debugPrint('Background alert check: $e');
    }
    return true;
  });
}

Future<void> _startAlerts() async {
  await NotificationService.requestPermission();
  try {
    await Workmanager().initialize(callbackDispatcher);
    await Workmanager().registerPeriodicTask(
      'trip-alert-check',
      'tripAlertCheck',
      frequency: const Duration(hours: 24),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  } catch (e) {
    debugPrint('Background task not available: $e');
  }
  if (Auth.loggedIn) await AlertService.checkAllTrips();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await Store.init();
  AppState.init();
  // Firebase keeps the user signed in between launches
  final user = await FirebaseAuth.instance.authStateChanges().first;
  if (user != null) await Auth.startSession(user);
  runApp(const RoamApp());
  _startAlerts();
}

class RoamApp extends StatelessWidget {
  const RoamApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Roam',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: C.cream,
            colorScheme: ColorScheme.fromSeed(seedColor: C.forest),
            textTheme: GoogleFonts.dmSansTextTheme(),
            hoverColor: const Color(0x246E927F),
            splashColor: const Color(0x406E927F),
            highlightColor: const Color(0x2E6E927F),
            textButtonTheme: TextButtonThemeData(style: ButtonStyle(foregroundColor: WidgetStatePropertyAll(C.forest), overlayColor: appOverlay)),
            iconButtonTheme: IconButtonThemeData(style: ButtonStyle(overlayColor: appOverlay)),
            outlinedButtonTheme: OutlinedButtonThemeData(style: ButtonStyle(overlayColor: appOverlay)),
            elevatedButtonTheme: ElevatedButtonThemeData(style: ButtonStyle(overlayColor: appOverlay)),
            floatingActionButtonTheme: const FloatingActionButtonThemeData(hoverColor: Color(0xFF45685C), focusColor: Color(0xFF45685C), splashColor: Color(0xFF6E927F)),
            switchTheme: SwitchThemeData(
              thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.cream : null),
              trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.forest : null),
            )),
        home: Auth.loggedIn ? const Shell() : const Welcome(),
      );
}
