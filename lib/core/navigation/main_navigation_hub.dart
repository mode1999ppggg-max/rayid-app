
import 'package:flutter/material.dart';

import '../models/user_app_model.dart';
import '../localization/app_strings.dart';

import '../../features/home/presentation/home_screen.dart';
import '../../features/ads_rewards/presentation/ads_rewards_screen.dart';
import '../../features/wallet/presentation/wallet_screen.dart';
import '../../features/games/presentation/screens/games_screen.dart';
import '../../features/chat/presentation/chat_screen.dart';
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
    _currentIndex = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    final userModel = widget.userModel;
    final String lang = userModel.currentLanguage;

    final List<Widget> pages = [
      HomeScreen(userModel: userModel),
      AdsRewardsScreen(lang: lang),
      const WalletScreen(),
      GamesScreen(lang: lang),
      ChatScreen(userModel: userModel),
      ProfileScreen(
  userModel: userModel,
  onEditProfile: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditProfileScreen(userModel: userModel),
      ),
    );
  },
  onOpenSettings: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SettingsScreen(
          userModel: userModel,
          onEditProfile: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    EditProfileScreen(userModel: userModel),
              ),
            );
          },
        ),
      ),
    );
  },
),
      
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
          onTap: (index) => setState(() => _currentIndex = index),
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
              icon: const Icon(Icons.play_circle_fill_rounded),
              label: AppStrings.get(lang, 'ads'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.account_balance_wallet_rounded),
              label: AppStrings.get(lang, 'wallet'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.sports_esports_rounded),
              label: AppStrings.get(lang, 'games'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.chat_bubble_rounded),
              label: AppStrings.get(lang, 'chat'),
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
