
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import '../../../core/network/backend_api_service.dart';
class ReelItem {
  final String id;
  final String videoUrl;
  final String username;
  final String caption;
  final String musicTitle;
  final String? avatarUrl;
  final int likes;
  final int comments;

  const ReelItem({
    required this.id,
    required this.videoUrl,
    required this.username,
    required this.caption,
    this.musicTitle = 'الصوت الأصلي',
    this.avatarUrl,
    this.likes = 0,
    this.comments = 0,
  });
}

class ReelsFeedScreen extends StatefulWidget {
  final List<ReelItem> reels;

  const ReelsFeedScreen({
    super.key,
    this.reels = const [],
  });

  @override
  State<ReelsFeedScreen> createState() => _ReelsFeedScreenState();
}

class _ReelsFeedScreenState extends State<ReelsFeedScreen> {
  static const Color background = Color(0xff090711);
  static const Color purple = Color(0xff8B5CF6);
  static const Color gold = Color(0xffFFD166);

  final PageController _pageController = PageController();
  final Map<int, VideoPlayerController> _controllers = {};
  final Set<String> _likedReels = {};
  final List<ReelItem> _reels = [];
bool _isLoadingReels = true;
  int _currentIndex = 0;
  bool _muted = false;
@override
void initState() {
  super.initState();

  _reels.addAll(widget.reels);
  _loadReels();
}

Future<void> _loadReels() async {
  try {
    final response = await BackendApiService.get(
      endpoint: '/reels/feed',
    );

    final data = response['reels'];

    final loadedReels = data is List
        ? data.whereType<Map<String, dynamic>>().map((item) {
            return ReelItem(
              id: item['videoUid']?.toString() ?? '',
              videoUrl: item['playbackUrl']?.toString() ?? '',
              username: 'مستخدم',
              caption: item['caption']?.toString() ?? '',
            );
          }).where((reel) =>
              reel.id.isNotEmpty && reel.videoUrl.isNotEmpty).toList()
        : <ReelItem>[];

    if (!mounted) return;

    setState(() {
      _reels
        ..clear()
        ..addAll(loadedReels);
      _isLoadingReels = false;
    });

    if (_reels.isNotEmpty) {
      _prepareVideo(0);
      _prepareVideo(1);
    }
  } catch (e) {
    debugPrint('Load reels error: $e');

    if (mounted) {
      setState(() {
        _isLoadingReels = false;
      });
    }
  }
}

Future<void> _prepareVideo(int index) async {
  if (index < 0 || index >= _reels.length) return;
  if (_controllers.containsKey(index)) return;

  final reel = _reels[index];

  late VideoPlayerController controller;

  controller = VideoPlayerController.networkUrl(
    Uri.parse(reel.videoUrl),
  );

  _controllers[index] = controller;

    try {
      await controller.initialize();

      if (!mounted || _controllers[index] != controller) {
        await controller.dispose();
        return;
      }

      await controller.setLooping(true);
      await controller.setVolume(_muted ? 0 : 1);

      if (index == _currentIndex) {
        await controller.play();
      }

      if (mounted) setState(() {});

    } catch (e) {
      debugPrint('Reel video error: $e');

      if (mounted) setState(() {});
    }
  }

  Future<void> _changePage(int index) async {
    _currentIndex = index;

    for (final entry in _controllers.entries) {
      if (entry.key != index) {
        await entry.value.pause();
      }
    }

    if (!mounted) return;

    setState(() {});

    await _prepareVideo(index);

    if (!mounted) return;

    final current = _controllers[index];

    if (current != null && current.value.isInitialized) {
      await current.play();
    }

    _prepareVideo(index + 1);

    _disposeOldVideos(index);
  }

  void _disposeOldVideos(int currentIndex) {
    final oldIndexes = _controllers.keys
        .where((index) => index < currentIndex - 1 ||
            index > currentIndex + 2)
        .toList();

    for (final index in oldIndexes) {
      final controller = _controllers.remove(index);
      controller?.dispose();
    }
  }

  Future<void> _togglePlay() async {
    final controller = _controllers[_currentIndex];

    if (controller == null || !controller.value.isInitialized) return;

    if (controller.value.isPlaying) {
      await controller.pause();
    } else {
      await controller.play();
    }

    if (mounted) setState(() {});
  }

  Future<void> _toggleMute() async {
    _muted = !_muted;

    for (final controller in _controllers.values) {
      if (controller.value.isInitialized) {
        await controller.setVolume(_muted ? 0 : 1);
      }
    }

    if (mounted) setState(() {});
  }

  void _toggleLike(ReelItem reel) {
    setState(() {
      if (_likedReels.contains(reel.id)) {
        _likedReels.remove(reel.id);
      } else {
        _likedReels.add(reel.id);
      }
    });
  }

  void _openComments(ReelItem reel) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xff171225),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: SizedBox(
              height: 350,
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  const Text(
                    'التعليقات',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Divider(color: Colors.white12),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'لا توجد تعليقات حالياً',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: TextField(
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'اكتب تعليقاً...',
                        hintStyle: const TextStyle(color: Colors.white54),
                        filled: true,
                        fillColor: background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: BorderSide.none,
                        ),
                        suffixIcon: const Icon(
                          Icons.send_rounded,
                          color: gold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _shareReel(ReelItem reel) async {
    await Clipboard.setData(
      ClipboardData(text: reel.videoUrl),
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم نسخ رابط الفيديو'),
        backgroundColor: purple,
      ),
    );
  }

  Widget _buildVideo(int index) {
    final controller = _controllers[index];

    if (controller == null || !controller.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: gold),
      );
    }

    return GestureDetector(
      onTap: _togglePlay,
      child: SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: controller.value.size.width,
            height: controller.value.size.height,
            child: VideoPlayer(controller),
          ),
        ),
      ),
    );
  }

  Widget _buildReel(ReelItem reel, int index) {
    final bool liked = _likedReels.contains(reel.id);
    final controller = _controllers[index];

    return Stack(
      fit: StackFit.expand,
      children: [
        background == background
            ? Container(color: background)
            : const SizedBox(),

        _buildVideo(index),

        if (controller != null &&
            controller.value.isInitialized &&
            !controller.value.isPlaying)
          const Center(
            child: Icon(
              Icons.play_arrow_rounded,
              color: Colors.white70,
              size: 75,
            ),
          ),

        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 12,
              ),
              child: Row(
                children: [
                  const Text(
                    'RAYID',
                    style: TextStyle(
                      color: gold,
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: _toggleMute,
                    icon: Icon(
                      _muted
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                      color: Colors.white,
                      size: 27,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        Positioned(
          right: 13,
          bottom: 105,
          child: Column(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: purple,
                backgroundImage: reel.avatarUrl != null
                    ? NetworkImage(reel.avatarUrl!)
                    : null,
                child: reel.avatarUrl == null
                    ? const Icon(Icons.person, color: Colors.white)
                    : null,
              ),

              const SizedBox(height: 23),

              IconButton(
                onPressed: () => _toggleLike(reel),
                icon: Icon(
                  liked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: liked ? Colors.red : Colors.white,
                  size: 34,
                ),
              ),

              Text(
                '${reel.likes + (liked ? 1 : 0)}',
                style: const TextStyle(color: Colors.white),
              ),

              const SizedBox(height: 19),

              IconButton(
                onPressed: () => _openComments(reel),
                icon: const Icon(
                  Icons.mode_comment_outlined,
                  color: Colors.white,
                  size: 29,
                ),
              ),

              Text(
                '${reel.comments}',
                style: const TextStyle(color: Colors.white),
              ),

              const SizedBox(height: 19),

              IconButton(
                onPressed: () => _shareReel(reel),
                icon: const Icon(
                  Icons.share_rounded,
                  color: Colors.white,
                  size: 29,
                ),
              ),

              const SizedBox(height: 19),

              const Icon(
                Icons.music_note_rounded,
                color: gold,
                size: 29,
              ),
            ],
          ),
        ),

        Positioned(
          left: 17,
          right: 82,
          bottom: 34,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '@${reel.username}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 9),

              Text(
                reel.caption,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 11),

              Row(
                children: [
                  const Icon(
                    Icons.music_note_rounded,
                    color: gold,
                    size: 16,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      reel.musicTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        if (controller != null && controller.value.isInitialized)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: VideoProgressIndicator(
              controller,
              allowScrubbing: true,
              colors: const VideoProgressColors(
                playedColor: purple,
                bufferedColor: Colors.white30,
                backgroundColor: Colors.white12,
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
  if (_isLoadingReels) {
  return const Scaffold(
    backgroundColor: Color(0xFF090711),
    body: Center(
      child: CircularProgressIndicator(
        color: Color(0xFF8B5CF6),
      ),
    ),
  );
  }
    if (_reels.isEmpty) {
      return Scaffold(
        backgroundColor: background,
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(
                  Icons.video_library_outlined,
                  color: purple,
                  size: 65,
                ),
                SizedBox(height: 15),
                Text(
                  'لا توجد فيديوهات حالياً',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'كن أول من ينشر فيديو في RAYID',
                  style: TextStyle(color: Colors.white60),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: background,
      body: PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.vertical,
        itemCount: _reels.length,
        onPageChanged: _changePage,
        itemBuilder: (context, index) {
        return _buildReel(_reels[index], index);
        },
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();

    for (final controller in _controllers.values) {
      controller.dispose();
    }

    _controllers.clear();

    super.dispose();
  }
}
