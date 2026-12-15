
import 'package:flutter/material.dart';

import '../models/user_app_model.dart';
import '../localization/app_strings.dart';

import '../../features/home/presentation/home_screen.dart';
import '../../features/reels/presentation/create_reel_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/profile/presentation/edit_profile_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';

class MainNavigationHub extends StatefulWidget {
  final int initialIndex;
  final UserAppModel userModel;

  const MainNavigationHub({
    super.key,
    this.initialIndex = 0,
    required this.userModel,
  });

  @override
  State<MainNavigationHub> createState() => MainNavigationHubState();
}

class MainNavigationHubState extends State<MainNavigationHub> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, 2);
  }

  void _openEditProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(
          userModel: widget.userModel,
        ),
      ),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          userModel: widget.userModel,
          onEditProfile: _openEditProfile,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userModel = widget.userModel;
    final String lang = userModel.currentLanguage;

    final List<Widget> pages = [
      HomeScreen(userModel: userModel),
      
      const Scaffold(
  backgroundColor: Color(0xff090711),
),
      ProfileScreen(
        userModel: userModel,
        onEditProfile: _openEditProfile,
        onOpenSettings: _openSettings,
      ),
    ];

    return Scaffold(
      body: pages[_currentIndex],
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xff090711),
          border: Border(
            top: BorderSide(
              color: Color(0xff8B5CF6),
              width: 1,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
  if (index == 1) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateReelScreen(),
      ),
    );
    return;
  }

  setState(() => _currentIndex = index);
},
          type: BottomNavigationBarType.fixed,
          backgroundColor: const Color(0xff0B0712),
          selectedItemColor: const Color(0xffFFD166),
          unselectedItemColor: const Color(0xff9B8BAE),
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 11,
          ),
          unselectedLabelStyle: const TextStyle(fontSize: 10),
                    items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.home_rounded),
              label: AppStrings.get(lang, 'home'),
            ),
            BottomNavigationBarItem(
              icon: Container(
                width: 42,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xff8B5CF6),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              label: lang == 'ar' ? 'نشر' : 'Create',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.settings_rounded),
              label: AppStrings.get(lang, 'profile'),
            ),
          ],
        ),
      ),
    );
  }
}
