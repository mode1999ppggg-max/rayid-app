
import 'dart:convert';

import 'package:flutter/material.dart';

class ProfileScreen extends StatelessWidget {
  final dynamic userModel;
  final VoidCallback onEditProfile;
  final VoidCallback onOpenSettings;

  const ProfileScreen({
    super.key,
    required this.userModel,
    required this.onEditProfile,
    required this.onOpenSettings,
  });

  ImageProvider<Object>? _getProfileImage() {
    if (userModel.profileImage != null) {
      return FileImage(userModel.profileImage!);
    }

    final imageUrl = userModel.profileImageUrl;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      return NetworkImage(imageUrl);
    }

    final imageBase64 = userModel.profileImageBase64;
    if (imageBase64 != null && imageBase64.isNotEmpty) {
      try {
        return MemoryImage(base64Decode(imageBase64));
      } catch (_) {
        return null;
      }
    }

    return null;
  }

  Widget _buildStat(String label, String count) {
  return Column(
    children: [
      Text(
        count,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 5),
      Text(
        label,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 12,
        ),
      ),
    ],
  );
  }
  
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: userModel,
      builder: (context, child) {
        final bool isArabic = userModel.currentLanguage == 'ar';
        final image = _getProfileImage();

        return Scaffold(
          backgroundColor: const Color(0xff090711),

          appBar: AppBar(
            automaticallyImplyLeading: false,
            backgroundColor: const Color(0xff090711),
            title: Text(
              isArabic ? 'الملف الشخصي' : 'Profile',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
                          PopupMenuButton<String>(
                icon: const Icon(
                  Icons.menu,
                  color: Colors.white,
                ),
                color: const Color(0xff171225),
                onSelected: (value) {
                  if (value == 'settings') {
                    onOpenSettings();
                  } else if (value == 'wallet') {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isArabic ? 'المحفظة قريباً' : 'Wallet coming soon',
                        ),
                      ),
                    );
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'wallet',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Color(0xffFFD166),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          isArabic ? 'المحفظة' : 'Wallet',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'settings',
                    child: Text(
                      isArabic
                          ? 'الإعدادات والخصوصية'
                          : 'Settings and privacy',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const SizedBox(height: 20),

              Center(
                child: CircleAvatar(
                  radius: 48,
                  backgroundColor: const Color(0xff171225),
                  backgroundImage: image,
                  child: image == null
                      ? const Icon(
                          Icons.person,
                          size: 48,
                          color: Color(0xffFFD166),
                        )
                      : null,
                ),
              ),

              const SizedBox(height: 14),

              Center(
                child: Text(
                  userModel.userName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(height: 5),

              Center(
                child: Text(
                  userModel.userUsername.isNotEmpty
                      ? '@${userModel.userUsername}'
                      : (isArabic
                          ? 'اسم المستخدم غير محدد'
                          : 'Username not set'),
                  style: const TextStyle(
                    color: Color(0xffFFD166),
                    fontSize: 14,
                  ),
                ),
              ),
                if (userModel.userBio.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      userModel.userBio,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 20),
            
              Row(
  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
  children: [
    _buildStat('أتابعه', '0'),
    _buildStat('متابعين', '0'),
    _buildStat('تسجيلات الإعجاب', '0'),
  ],
),
              
              const SizedBox(height: 20),

              OutlinedButton(
                onPressed: onEditProfile,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(
                    color: Color(0xff8B5CF6),
                  ),
                  minimumSize: const Size(
                    double.infinity,
                    46,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  isArabic
                      ? 'تعديل الملف الشخصي'
                      : 'Edit profile',
                ),
              ),

              const SizedBox(height: 24),

              const Divider(
                color: Color(0xff30263f),
              ),

              const SizedBox(height: 48),

              Icon(
                Icons.video_library_outlined,
                size: 42,
                color: Colors.white.withOpacity(0.55),
              ),

              const SizedBox(height: 12),

              Center(
                child: Text(
                  isArabic
                      ? 'لا توجد فيديوهات بعد'
                      : 'No videos yet',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
