
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'core/models/user_app_model.dart';
import 'core/navigation/main_navigation_hub.dart';
import 'features/auth/presentation/auth_wrapper_screen.dart';

final userModel = UserAppModel();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await MobileAds.instance.initialize().timeout(
      const Duration(seconds: 15),
    );
  } catch (e) {
    debugPrint('AdMob initialization failed: $e');
  }
  try {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: 'AIzaSyBG47Gf-eqG4ntdlRPeWLCX_IMt2Ko7ZBU',
        appId: '1:980811949086:android:d9426f8c37ac299f923a0f',
        messagingSenderId: '980811949086',
        projectId: 'ridepay-9bf93',
        storageBucket: 'ridepay-9bf93.firebasestorage.app',
      ),
    ).timeout(
      const Duration(seconds: 20),
    );

    await userModel.loadCurrentUserProfile();

    runApp(const RayidApp());
  } catch (e) {
    runApp(
      MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xff090711),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Firebase startup error:\n$e',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RayidApp extends StatelessWidget {
  const RayidApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: userModel,
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'RAYID PAY',
          builder: (context, child) {
            return Directionality(
              textDirection: userModel.currentLanguage == 'ar'
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              child: child!,
            );
          },
          theme: ThemeData.dark().copyWith(
            scaffoldBackgroundColor: const Color(0xff090711),
            primaryColor: const Color(0xff8B5CF6),
            colorScheme: const ColorScheme.dark(
              primary: Color(0xff8B5CF6),
              secondary: Color(0xffFFD166),
              surface: Color(0xff171225),
            ),
          ),
          home: userModel.isLoggedIn
              ? MainNavigationHub(userModel: userModel)
              : AuthWrapperScreen(userModel: userModel),
        );
      },
    );
  }
}
