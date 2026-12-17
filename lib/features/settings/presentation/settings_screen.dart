
import 'dart:convert';

import 'package:flutter/material.dart';
import '../../../core/localization/app_strings.dart';

class SettingsScreen extends StatelessWidget {
  final dynamic userModel;
  final VoidCallback onEditProfile;

  const SettingsScreen({
    super.key,
    required this.userModel,
    required this.onEditProfile,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: userModel,
      builder: (context, child) {
        final String lang = userModel.currentLanguage;

        return Scaffold(
          appBar: AppBar(
            title: Text(AppStrings.get(lang, 'settings')),
            backgroundColor: const Color(0xff090711),
            automaticallyImplyLeading: false,
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: CircleAvatar(
                  radius: 42,
                  backgroundColor: const Color(0xff171225),
                  backgroundImage: userModel.profileImage != null
                      ? FileImage(userModel.profileImage!)
                          as ImageProvider<Object>?
                      : (userModel.profileImageUrl != null &&
                              userModel.profileImageUrl!.isNotEmpty
                          ? NetworkImage(userModel.profileImageUrl!)
                              as ImageProvider<Object>?
                          : (userModel.profileImageBase64 != null &&
                                  userModel.profileImageBase64!.isNotEmpty
                              ? MemoryImage(
                                  base64Decode(
                                    userModel.profileImageBase64!,
                                  ),
                                )
                              : null)),
                  child: userModel.profileImage == null &&
                          (userModel.profileImageUrl == null ||
                              userModel.profileImageUrl!.isEmpty) &&
                          (userModel.profileImageBase64 == null ||
                              userModel.profileImageBase64!.isEmpty)
                      ? const Icon(
                          Icons.person,
                          size: 42,
                          color: Color(0xff8B5CF6),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  userModel.userName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              Center(
                child: Text(
                  '@${userModel.userUsername}',
                  style: const TextStyle(
                    color: Color(0xffFFD166),
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ListTile(
                tileColor: const Color(0xff171225),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: const Icon(
                  Icons.manage_accounts,
                  color: Color(0xff8B5CF6),
                ),
                title: Text(
                  AppStrings.get(lang, 'manageProfile'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  size: 14,
                  color: Colors.grey,
                ),
                onTap: onEditProfile,
              ),
              const SizedBox(height: 10),
              ListTile(
                tileColor: const Color(0xff171225),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: const Icon(
                  Icons.language,
                  color: Color(0xffFFD166),
                ),
                title: Text(
                  AppStrings.get(lang, 'appLanguage'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                trailing: DropdownButton<String>(
                  value: userModel.currentLanguage,
                  dropdownColor: const Color(0xff171225),
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(
                      value: 'ar',
                      child: Text(
                        'العربية',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'en',
                      child: Text(
                        'English',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      userModel.changeLanguage(val);
                    }
                  },
                ),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.withOpacity(0.2),
                  foregroundColor: Colors.redAccent,
                  minimumSize: const Size(double.infinity, 50),
                ),
                onPressed: () {
                  userModel.signOutUser();
                },
                child: Text(
                  AppStrings.get(lang, 'logOut'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
