
import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/network/backend_api_service.dart';
import '../../reels/presentation/reels_feed_screen.dart';

class ProfileScreen extends StatefulWidget {
  final dynamic userModel;
  final VoidCallback onEditProfile;
  final VoidCallback onOpenSettings;

  const ProfileScreen({
    super.key,
    required this.userModel,
    required this.onEditProfile,
    required this.onOpenSettings,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color background = Color(0xff090711);
  static const Color surface = Color(0xff171225);
  static const Color purple = Color(0xff8B5CF6);
  static const Color gold = Color(0xffFFD166);

  List<Map<String, dynamic>> _myReels = [];
  bool _isLoadingReels = true;
  String? _reelsError;

  dynamic get userModel => widget.userModel;
  VoidCallback get onEditProfile => widget.onEditProfile;
  VoidCallback get onOpenSettings => widget.onOpenSettings;

  @override
  void initState() {
    super.initState();
    _loadMyReels();
  }

  Future<void> _loadMyReels() async {
    try {
      final response = await BackendApiService.get(
        endpoint: '/reels/my',
      );

      final raw = response['reels'];

      final reels = raw is List
          ? raw
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : <Map<String, dynamic>>[];

      if (!mounted) return;

      setState(() {
        _myReels = reels;
        _isLoadingReels = false;
        _reelsError = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoadingReels = false;
        _reelsError = error.toString();
      });
    }
  }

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

  String _thumbnailUrl(Map<String, dynamic> reel) {
    final videoUid = (reel['videoUid'] ?? '').toString();

    return 'https://customer-amsaccrwpzgng0yn.cloudflarestream.com/'
        '$videoUid/thumbnails/thumbnail.jpg';
  }

  void _openReel(int selectedIndex) {
    final reels = _myReels
        .where((reel) =>
            (reel['videoUid'] ?? '').toString().isNotEmpty &&
            (reel['playbackUrl'] ?? '').toString().isNotEmpty)
        .map((reel) {
          return ReelItem(
            id: reel['videoUid'].toString(),
            videoUrl: reel['playbackUrl'].toString(),
            username: userModel.userUsername.toString(),
            caption: (reel['caption'] ?? '').toString(),
          );
        })
        .toList();

    if (reels.isEmpty) return;

    final selectedReelId =
        (_myReels[selectedIndex]['videoUid'] ?? '').toString();

    final startIndex =
        reels.indexWhere((reel) => reel.id == selectedReelId);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReelsFeedScreen(
          reels: reels,
          initialIndex: startIndex < 0 ? 0 : startIndex,
        ),
      ),
    );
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

  Widget _buildReelThumbnail(
    Map<String, dynamic> reel,
    int index,
  ) {
    final videoUid = (reel['videoUid'] ?? '').toString();

    return GestureDetector(
      onTap: () => _openReel(index),
      child: Container(
        color: surface,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (videoUid.isNotEmpty)
              Image.network(
                _thumbnailUrl(reel),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Icon(
                      Icons.video_library_outlined,
                      color: Colors.white54,
                      size: 35,
                    ),
                  );
                },
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;

                  return const Center(
                    child: CircularProgressIndicator(
                      color: purple,
                      strokeWidth: 2,
                    ),
                  );
                },
              )
            else
              const Center(
                child: Icon(
                  Icons.video_library_outlined,
                  color: Colors.white54,
                  size: 35,
                ),
              ),

            const Center(
              child: Icon(
                Icons.play_circle_outline,
                color: Colors.white,
                size: 38,
              ),
            ),

            Positioned(
              bottom: 5,
              left: 5,
              right: 5,
              child: Text(
                (reel['caption'] ?? '').toString(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  shadows: [
                    Shadow(
                      color: Colors.black,
                      blurRadius: 5,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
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
          backgroundColor: background,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            backgroundColor: background,
            title: Text(
              isArabic ? 'الملف الشخصي' : 'Profile',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            actions: [
              PopupMenuButton<String>(
                icon: const Icon(Icons.menu, color: Colors.white),
                color: surface,
                onSelected: (value) {
                  if (value == 'settings') {
                    onOpenSettings();
                  } else if (value == 'wallet') {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isArabic
                              ? 'المحفظة قريباً'
                              : 'Wallet coming soon',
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
                          color: gold,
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
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const SizedBox(height: 20),

              Center(
                child: CircleAvatar(
                  radius: 48,
                  backgroundColor: surface,
                  backgroundImage: image,
                  child: image == null
                      ? const Icon(
                          Icons.person,
                          size: 48,
                          color: gold,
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
                    color: gold,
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
                  side: const BorderSide(color: purple),
                  minimumSize: const Size(double.infinity, 46),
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

              const Divider(color: Color(0xff30263f)),

              if (_isLoadingReels)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(30),
                    child: CircularProgressIndicator(color: purple),
                  ),
                )
              else if (_reelsError != null)
                Center(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.redAccent,
                        size: 36,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        isArabic
                            ? 'تعذر تحميل الفيديوهات'
                            : 'Could not load videos',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _isLoadingReels = true;
                            _reelsError = null;
                          });
                          _loadMyReels();
                        },
                        child: Text(
                          isArabic ? 'إعادة المحاولة' : 'Retry',
                          style: const TextStyle(color: gold),
                        ),
                      ),
                    ],
                  ),
                )
              else if (_myReels.isEmpty)
                Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.video_library_outlined,
                        size: 42,
                        color: Colors.white.withOpacity(0.55),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isArabic
                            ? 'لا توجد فيديوهات بعد'
                            : 'No videos yet',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _myReels.length,
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 3,
                    mainAxisSpacing: 3,
                    childAspectRatio: 0.65,
                  ),
                  itemBuilder: (context, index) {
                    return _buildReelThumbnail(
                      _myReels[index],
                      index,
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}
