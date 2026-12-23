
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class ReelDetailsScreen extends StatefulWidget {
  final File videoFile;

  const ReelDetailsScreen({
    super.key,
    required this.videoFile,
  });

  @override
  State<ReelDetailsScreen> createState() =>
      _ReelDetailsScreenState();
}

class _ReelDetailsScreenState extends State<ReelDetailsScreen> {
  late VideoPlayerController _videoController;

  final TextEditingController _captionController =
      TextEditingController();

  final TextEditingController _hashtagsController =
      TextEditingController();

  String _visibility = 'عام';
  bool _videoReady = false;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    _videoController =
        VideoPlayerController.file(widget.videoFile);

    try {
      await _videoController.initialize();
      await _videoController.setLooping(true);

      if (!mounted) return;

      setState(() {
        _videoReady = true;
      });

      _videoController.play();
    } catch (e) {
      debugPrint('Video preview error: $e');
    }
  }

  @override
  void dispose() {
    _videoController.dispose();
    _captionController.dispose();
    _hashtagsController.dispose();
    super.dispose();
  }

  void _continue() {
    Navigator.pop(context, {
      'caption': _captionController.text.trim(),
      'hashtags': _hashtagsController.text.trim(),
      'visibility': _visibility,
    });
  }

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF090711);
    const purple = Color(0xFF8B5CF6);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: background,
        appBar: AppBar(
          backgroundColor: background,
          foregroundColor: Colors.white,
          title: const Text('تفاصيل الفيديو'),
          centerTitle: true,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 260,
                  decoration: BoxDecoration(
                    color: const Color(0xFF171225),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _videoReady
                      ? Center(
                          child: AspectRatio(
                            aspectRatio:
                                _videoController.value.aspectRatio,
                            child: VideoPlayer(_videoController),
                          ),
                        )
                      : const Center(
                          child: CircularProgressIndicator(
                            color: purple,
                          ),
                        ),
                ),

                const SizedBox(height: 24),

                const Text(
                  'اكتب وصف الفيديو',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                TextField(
                  controller: _captionController,
                  maxLines: 4,
                  maxLength: 500,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'شنو تحب تكتب عن الفيديو؟',
                    hintStyle: const TextStyle(
                      color: Colors.white54,
                    ),
                    filled: true,
                    fillColor: const Color(0xFF171225),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                const Text(
                  'الهاشتاكات',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                TextField(
                  controller: _hashtagsController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: '#العراق #فيديو',
                    hintStyle: const TextStyle(
                      color: Colors.white54,
                    ),
                    filled: true,
                    fillColor: const Color(0xFF171225),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                const Text(
                  'من يستطيع مشاهدة الفيديو؟',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                DropdownButtonFormField<String>(
                  value: _visibility,
                  dropdownColor: const Color(0xFF171225),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: const Color(0xFF171225),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: ['عام', 'الأصدقاء', 'خاص']
                      .map(
                        (value) => DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _visibility = value;
                      });
                    }
                  },
                ),

                const SizedBox(height: 28),

                ElevatedButton(
                  onPressed: _videoReady ? _continue : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: purple,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'التالي',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
