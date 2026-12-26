
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';

import '../../../core/localization/app_strings.dart';

class EditProfileScreen extends StatefulWidget {
  final dynamic userModel;

  const EditProfileScreen({
    super.key,
    required this.userModel,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  File? _selectedImage;
  bool _isSaving = false;
  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  
  late final TextEditingController _bioController;
  @override
  void initState() {
    super.initState();

    _selectedImage = widget.userModel.profileImage;

    _nameController = TextEditingController(
      text: widget.userModel.userName,
    );

    _usernameController = TextEditingController(
      text: widget.userModel.userUsername,
    );

    _emailController = TextEditingController(
      text: widget.userModel.userEmail,
    );

  _phoneController = TextEditingController(
  text: widget.userModel.userPhone,
);

_bioController = TextEditingController(
  text: widget.userModel.userBio,
);
  }
  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickProfileImage() async {
    final XFile? picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 45,
      maxWidth: 1000,
    );

    if (picked == null || !mounted) return;

    final CroppedFile? croppedFile =
        await ImageCropper().cropImage(
      sourcePath: picked.path,
      aspectRatio: const CropAspectRatio(
        ratioX: 1,
        ratioY: 1,
      ),
      compressQuality: 45,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop profile photo',
          toolbarColor: const Color(0xff090711),
          toolbarWidgetColor: const Color(0xffFFD166),
          activeControlsWidgetColor: const Color(0xff8B5CF6),
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: true,
        ),
      ],
    );

    if (croppedFile != null && mounted) {
      setState(() {
        _selectedImage = File(croppedFile.path);
      });
    }
  }

    void _saveProfile() async {
  if (_isSaving) return;

  setState(() => _isSaving = true);
    try {
      await widget.userModel.updateProfile(
        name: _nameController.text,
        username: _usernameController.text,
        email: _emailController.text,
        phone: _phoneController.text,
        bio: _bioController.text,
        image: _selectedImage,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );
   Navigator.pop(context);
       } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('فشل حفظ التعديلات: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
    }
  @override
  Widget build(BuildContext context) {
    String lang = widget.userModel.currentLanguage;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.get(lang, 'manageProfile'),
        ),
        backgroundColor: const Color(0xff090711),
      ),
      body: ListView(
  padding: const EdgeInsets.all(16),
  children: [
    Center(
      child: Stack(
        children: [
          GestureDetector(
            onTap: _pickProfileImage,
            child: CircleAvatar(
              radius: 55,
              backgroundColor: const Color(0xff171225),
              backgroundImage: _selectedImage != null
                  ? FileImage(_selectedImage!) as ImageProvider<Object>?
                  : (widget.userModel.profileImageUrl != null &&
                          widget.userModel.profileImageUrl!.isNotEmpty
                      ? NetworkImage(widget.userModel.profileImageUrl!)
                          as ImageProvider<Object>?
                      : (widget.userModel.profileImageBase64 != null &&
                              widget.userModel.profileImageBase64!.isNotEmpty
                          ? MemoryImage(
                              base64Decode(widget.userModel.profileImageBase64!),
                            ) as ImageProvider<Object>?
                          : null)),
              child: _selectedImage == null &&
                      (widget.userModel.profileImageUrl == null ||
                          widget.userModel.profileImageUrl!.isEmpty) &&
                      (widget.userModel.profileImageBase64 == null ||
                          widget.userModel.profileImageBase64!.isEmpty)
                  ? const Icon(
                      Icons.person,
                      size: 55,
                      color: Color(0xffFFD166),
                    )
                  : null,
            ),
          ),
        ],
      ),
    ),
          const SizedBox(height: 24),
          TextField(
            controller: _nameController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: AppStrings.get(lang, 'fullName'),
              filled: true,
              fillColor: const Color(0xff171225),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _usernameController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: AppStrings.get(lang, 'username'),
              filled: true,
              fillColor: const Color(0xff171225),
            ),
          ),
         const SizedBox(height: 14),
TextField(
  controller: _bioController,
  maxLines: 3,
  maxLength: 150,
  style: const TextStyle(color: Colors.white),
  decoration: const InputDecoration(
    labelText: 'نبذة عني',
    filled: true,
    fillColor: Color(0xff171225),
  ),
),
         const SizedBox(height: 14),
          TextField(
            controller: _emailController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: AppStrings.get(lang, 'email'),
              filled: true,
              fillColor: const Color(0xff171225),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _phoneController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: AppStrings.get(lang, 'phone'),
              filled: true,
              fillColor: const Color(0xff171225),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xff8B5CF6),
              foregroundColor: const Color(0xffFFD166),
              minimumSize: const Size(double.infinity, 50),
            ),
            onPressed: _isSaving ? null : _saveProfile,
            child: Text(
              AppStrings.get(lang, 'saveChanges'),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

