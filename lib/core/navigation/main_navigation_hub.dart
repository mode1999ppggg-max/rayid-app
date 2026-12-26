
import 'package:flutter/material.dart';

import '../models/user_app_model.dart';
import '../localization/app_strings.dart';

import '../../features/reels/presentation/reels_feed_screen.dart';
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
  int _feedVersion = 0;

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

  Future<void> _openCreateReel() async {
    final published = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateReelScreen(),
      ),
    );

    if (published == true && mounted) {
      setState(() {
        _feedVersion++;
        _currentIndex = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final userModel = widget.userModel;
    final lang = userModel.currentLanguage;

    final pages = [
      ReelsFeedScreen(key: ValueKey(_feedVersion)),
      const SizedBox.shrink(),
      ProfileScreen(
        userModel: userModel,
        onEditProfile: _openEditProfile,
        onOpenSettings: _openSettings,
      ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xff090711),
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xff090711),
          border: Border(
            top: BorderSide(
              color: Color(0xff30263f),
              width: 0.7,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            if (index == 1) {
              _openCreateReel();
              return;
            }

            setState(() {
              _currentIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: const Color(0xff090711),
          selectedItemColor: const Color(0xffFFD166),
          unselectedItemColor: const Color(0xff9B8BAE),
          showUnselectedLabels: true,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.play_circle_outline_rounded),
              activeIcon: Icon(Icons.play_circle_filled_rounded),
              label: 'ريلز',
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
              icon: const Icon(Icons.person_outline_rounded),
              activeIcon: const Icon(Icons.person_rounded),
              label: AppStrings.get(lang, 'profile'),
            ),
          ],
        ),
      ),
    );
  }
}
