import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart'; // Import Realtime Database
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'core/services/notification_service.dart';
import 'core/services/hazard_proximity_service.dart';
import 'core/theme/app_theme.dart';

import 'features/auth/login_page.dart';
import 'features/onsite/main_navigation.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final isMobile =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  if (isMobile) {
    try {
      await NotificationService.init();
      final hazardProximityService = HazardProximityService();
      await hazardProximityService.startMonitoring(
        warningRadiusMeters: 200.0,
      );
    } catch (e) {
      debugPrint('Mobile service initialization error: $e');
    }
  }

  try {
    await AppThemeController.instance.load();
  } catch (e) {
    debugPrint('Theme preference load error: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppThemeController.instance,
      builder: (context, _) => MaterialApp(
        title: 'GMI Campus Hazard Monitor',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(Brightness.light),
        darkTheme: buildAppTheme(Brightness.dark),
        themeMode: AppThemeController.instance.mode,
        themeAnimationDuration: const Duration(milliseconds: 350),
        themeAnimationCurve: Curves.easeInOut,
        home: const AuthGate(),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  // Fetch the role field from Firebase Realtime Database
  Future<String?> _getUserRole(String uid) async {
    try {
      final snapshot = await FirebaseDatabase.instance.ref('users/$uid').get();

      if (snapshot.exists && snapshot.value != null) {
        final value = snapshot.value;
        if (value is! Map) {
          return null;
        }
        final data = Map<String, dynamic>.from(value);
        final role = data['role'];
        return role is String ? role : null;
      }
    } catch (e) {
      debugPrint('Error fetching role from Realtime Database: $e');
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // 1. If not logged in -> Go to LoginPage
        if (!snapshot.hasData || snapshot.data == null) {
          return const LoginPage();
        }

        final user = snapshot.data!;

        // 2. Logged in -> Get role from Realtime Database
        return FutureBuilder<String?>(
          future: _getUserRole(user.uid),
          builder: (context, roleSnapshot) {
            if (roleSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            final role = roleSnapshot.data;

            if (role == 'backdoor_admin' || role == 'onsite_worker') {
              return const MainNavigation();
            } else {
              // User logged in, but role is missing or unassigned
              return Scaffold(
                body: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Assigned role: ${role ?? "None"}'),
                      const SizedBox(height: 12),
                      const Text('Contact administrator to set your role.'),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => FirebaseAuth.instance.signOut(),
                        child: const Text('Sign Out'),
                      ),
                    ],
                  ),
                ),
              );
            }
          },
        );
      },
    );
  }
}
