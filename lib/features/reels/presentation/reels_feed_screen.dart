import 'dart:async';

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
  final bool likedByMe;

  const ReelItem({
    required this.id,
    required this.videoUrl,
    required this.username,
    required this.caption,
    this.musicTitle = 'الصوت الأصلي',
    this.avatarUrl,
    this.likes = 0,
    this.comments = 0,
    this.likedByMe = false,
  });
}

class ReelsFeedScreen extends StatefulWidget {
  final List<ReelItem> reels;
  final int initialIndex;

  const ReelsFeedScreen({
    super.key,
    this.reels = const [],
    this.initialIndex = 0,
  });

  @override
  State<ReelsFeedScreen> createState() => _ReelsFeedScreenState();
}

class _ReelsFeedScreenState extends State<ReelsFeedScreen>
    with WidgetsBindingObserver {
  static const Color background = Color(0xff090711);
  static const Color purple = Color(0xff8B5CF6);
  static const Color gold = Color(0xffFFD166);

  late final PageController _pageController;

  final Map<int, VideoPlayerController> _controllers = {};
  final Map<int, Future<void>> _preparingVideos = {};
  final Set<String> _likedReels = {};
  final Set<String> _likingReels = {};
  final Map<String, int> _likeCounts = {};
  final List<ReelItem> _reels = [];

  bool _isLoadingReels = true;
  bool _isAppInForeground = true;
  int _currentIndex = 0;
  bool _muted = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _reels.addAll(widget.reels);

    for (final reel in _reels) {
      _likeCounts[reel.id] = reel.likes;

      if (reel.likedByMe) {
        _likedReels.add(reel.id);
      }
    }

    if (_reels.isNotEmpty) {
      _currentIndex =
          widget.initialIndex.clamp(0, _reels.length - 1).toInt();

      _isLoadingReels = false;

      _pageController = PageController(
        initialPage: _currentIndex,
      );

      _prepareVideo(_currentIndex);
      _prepareVideo(_currentIndex + 1);
    } else {
      _pageController = PageController();
      _loadReels();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _isAppInForeground = false;
      _pauseVideos();
    } else if (state == AppLifecycleState.resumed) {
      _isAppInForeground = true;
      _resumeCurrentVideo();
    }
  }

  Future<void> _pauseVideos() async {
    for (final controller in _controllers.values) {
      try {
        if (controller.value.isInitialized &&
            controller.value.isPlaying) {
          await controller.pause();
        }
      } catch (e) {
        debugPrint('Pause reel error: $e');
      }
    }
  }

  Future<void> _resumeCurrentVideo() async {
    if (!mounted || !_isAppInForeground) return;

    await _prepareVideo(_currentIndex);

    if (!mounted || !_isAppInForeground) return;

    final controller = _controllers[_currentIndex];

    if (controller != null && controller.value.isInitialized) {
      try {
        await controller.setVolume(_muted ? 0 : 1);

        if (!controller.value.isPlaying) {
          await controller.play();
        }
      } catch (e) {
        debugPrint('Resume reel error: $e');

        if (_controllers[_currentIndex] == controller) {
          _controllers.remove(_currentIndex);
          await controller.dispose();
        }

        if (mounted && _isAppInForeground) {
          await _prepareVideo(_currentIndex);
        }
      }
    }

    if (!mounted || !_isAppInForeground) return;

    unawaited(_prepareVideo(_currentIndex + 1));

    setState(() {});
  }

  Future<void> _loadReels() async {
  try {
    final feedStopwatch = Stopwatch()..start();

    debugPrint('[REELS PERF] Feed request started');

    final response = await BackendApiService.get(
      endpoint: '/reels/feed',
    );

    debugPrint(
      '[REELS PERF] Feed response: '
      '${feedStopwatch.elapsedMilliseconds} ms',
    );

      final data = response['reels'];

      final loadedReels = data is List
          ? data.whereType<Map>().map((item) {
              return ReelItem(
                id: item['videoUid']?.toString() ?? '',
                videoUrl: item['playbackUrl']?.toString() ?? '',
                username: 'مستخدم',
                caption: item['caption']?.toString() ?? '',
                likes: int.tryParse(
                      item['likesCount']?.toString() ?? '',
                    ) ??
                    0,
                likedByMe: item['likedByMe'] == true,
              );
            }).where((reel) {
              return reel.id.isNotEmpty &&
                  reel.videoUrl.isNotEmpty;
            }).toList()
          : <ReelItem>[];

      if (!mounted) return;

      setState(() {
        _reels
          ..clear()
          ..addAll(loadedReels);

        _likedReels.clear();
        _likeCounts.clear();

        for (final reel in loadedReels) {
          _likeCounts[reel.id] = reel.likes;

          if (reel.likedByMe) {
            _likedReels.add(reel.id);
          }
        }

        _isLoadingReels = false;
        _currentIndex = 0;
      });

      if (_reels.isNotEmpty) {
        unawaited(_prepareVideo(0));
        unawaited(_prepareVideo(1));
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

    final existing = _controllers[index];

    if (existing != null) {
      final pending = _preparingVideos[index];

      if (pending != null) {
        await pending;
      }

      return;
    }

    final reel = _reels[index];

    final controller = VideoPlayerController.networkUrl(
      Uri.parse(reel.videoUrl),
    );

    _controllers[index] = controller;

    late final Future<void> preparation;

    preparation = _initializeVideo(index, controller).whenComplete(() {
      if (identical(_preparingVideos[index], preparation)) {
        _preparingVideos.remove(index);
      }
    });

    _preparingVideos[index] = preparation;

    await preparation;
  }

  Future<void> _initializeVideo(
    int index,
    VideoPlayerController controller,
  ) async {
    try {
      await controller.initialize();

      if (!mounted || _controllers[index] != controller) {
        await controller.dispose();
        return;
      }

      if (index < _currentIndex - 1 ||
          index > _currentIndex + 2) {
        _controllers.remove(index);
        await controller.dispose();
        return;
      }

      await controller.setLooping(true);
      await controller.setVolume(_muted ? 0 : 1);

      if (_controllers[index] != controller) return;

      if (index == _currentIndex && _isAppInForeground) {
        await controller.play();
      }

      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Reel video error: $e');

      if (_controllers[index] == controller) {
        _controllers.remove(index);
        await controller.dispose();
      }

      if (mounted) setState(() {});
    }
  }

  Future<void> _pauseOtherVideos(int currentIndex) async {
    final entries = _controllers.entries
        .where((entry) => entry.key != currentIndex)
        .toList();

    await Future.wait(entries.map((entry) async {
      try {
        if (entry.key != _currentIndex &&
            entry.value.value.isInitialized &&
            entry.value.value.isPlaying) {
          await entry.value.pause();
        }
      } catch (e) {
        debugPrint('Pause previous reel error: $e');
      }
    }));
  }

  Future<void> _changePage(int index) async {
    if (index < 0 || index >= _reels.length) return;

    _currentIndex = index;

    if (mounted) setState(() {});

    unawaited(_pauseOtherVideos(index));

    // تجهيز الفيديو التالي يبدأ بالتوازي مع الفيديو الحالي.
    unawaited(_prepareVideo(index + 1));

    await _prepareVideo(index);

    if (!mounted || !_isAppInForeground) return;

    final current = _controllers[index];

    if (current != null && current.value.isInitialized) {
      try {
        if (!current.value.isPlaying) {
          await current.play();
        }
      } catch (e) {
        debugPrint('Play current reel error: $e');
      }
    }

    _disposeOldVideos(index);
  }

  void _disposeOldVideos(int currentIndex) {
    final oldIndexes = _controllers.keys
        .where((index) =>
            (index < currentIndex - 1 ||
                index > currentIndex + 2) &&
            !_preparingVideos.containsKey(index))
        .toList();

    for (final index in oldIndexes) {
      final controller = _controllers.remove(index);
      controller?.dispose();
    }
  }

  Future<void> _togglePlay() async {
    final controller = _controllers[_currentIndex];

    if (controller == null ||
        !controller.value.isInitialized ||
        !_isAppInForeground) {
      return;
    }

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

  Future<void> _toggleLike(ReelItem reel) async {
    if (_likingReels.contains(reel.id)) return;

    final bool wasLiked = _likedReels.contains(reel.id);
    final int oldCount = _likeCounts[reel.id] ?? reel.likes;

    final bool newLiked = !wasLiked;
    final int newCount = newLiked
        ? oldCount + 1
        : (oldCount > 0 ? oldCount - 1 : 0);

    setState(() {
      _likingReels.add(reel.id);
      _likeCounts[reel.id] = newCount;

      if (newLiked) {
        _likedReels.add(reel.id);
      } else {
        _likedReels.remove(reel.id);
      }
    });

    try {
      final response = newLiked
          ? await BackendApiService.post(
              endpoint: '/reels/${reel.id}/like',
              body: {},
            )
          : await BackendApiService.delete(
              endpoint: '/reels/${reel.id}/like',
            );

      if (!mounted) return;

      final serverCount = int.tryParse(
        response['likesCount']?.toString() ?? '',
      );

      setState(() {
        if (response['liked'] is bool) {
          if (response['liked'] == true) {
            _likedReels.add(reel.id);
          } else {
            _likedReels.remove(reel.id);
          }
        }

        _likeCounts[reel.id] = serverCount ?? newCount;
        _likingReels.remove(reel.id);
      });
    } catch (e) {
      debugPrint('Like request error: $e');

      if (!mounted) return;

      setState(() {
        _likeCounts[reel.id] = oldCount;

        if (wasLiked) {
          _likedReels.add(reel.id);
        } else {
          _likedReels.remove(reel.id);
        }

        _likingReels.remove(reel.id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر تحديث الإعجاب. حاول مرة أخرى'),
          backgroundColor: purple,
        ),
      );
    }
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
                        hintStyle:
                            const TextStyle(color: Colors.white54),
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

    if (controller == null ||
        !controller.value.isInitialized) {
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
    final int likeCount = _likeCounts[reel.id] ?? reel.likes;
    final bool isLiking = _likingReels.contains(reel.id);
    final controller = _controllers[index];

    return Stack(
      fit: StackFit.expand,
      children: [
        Container(color: background),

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
                    ? const Icon(
                        Icons.person,
                        color: Colors.white,
                      )
                    : null,
              ),

              const SizedBox(height: 23),

              IconButton(
                onPressed: isLiking
                    ? null
                    : () => _toggleLike(reel),
                icon: Icon(
                  liked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: liked ? Colors.red : Colors.white,
                  size: 34,
                ),
              ),

              Text(
                '$likeCount',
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
            ],
          ),
        ),

        Positioned(
          left: 17,
          right: 82,
          bottom: 34,
          child: Text(
            reel.caption,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
            ),
          ),
        ),

        if (controller != null &&
            controller.value.isInitialized)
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
    WidgetsBinding.instance.removeObserver(this);

    _pageController.dispose();

    for (final controller in _controllers.values) {
      controller.dispose();
    }

    _controllers.clear();

    super.dispose();
  }
}
