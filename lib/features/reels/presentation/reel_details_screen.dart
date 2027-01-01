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
  State<ReelDetailsScreen> createState() => _ReelDetailsScreenState();
}

class _ReelDetailsScreenState extends State<ReelDetailsScreen> {
  late final VideoPlayerController _videoController;

  final TextEditingController _captionController =
      TextEditingController();

  final TextEditingController _hashtagsController =
      TextEditingController();

  String _visibility = 'عام';
  bool _videoReady = false;
  bool _isSubmitting = false;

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

      setState(() => _videoReady = true);
      await _videoController.play();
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

  void _submitPost() {
    if (!_videoReady || _isSubmitting) return;

    setState(() => _isSubmitting = true);

    Navigator.pop<Map<String, dynamic>>(context, {
      'caption': _captionController.text.trim(),
      'hashtags': _hashtagsController.text.trim(),
      'visibility': _visibility,
      'videoPath': widget.videoFile.path,
      'readyToUpload': true,
    });
  }

  InputDecoration _decoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white38),
      filled: true,
      fillColor: const Color(0xff171225),
      contentPadding: const EdgeInsets.all(15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const background = Color(0xff090711);
    const purple = Color(0xff8B5CF6);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: background,
        appBar: AppBar(
          backgroundColor: background,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          title: const Text('تجهيز المنشور'),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: 300,
                        decoration: BoxDecoration(
                          color: const Color(0xff171225),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _videoReady
                            ? GestureDetector(
                                onTap: () {
                                  if (_videoController.value.isPlaying) {
                                    _videoController.pause();
                                  } else {
                                    _videoController.play();
                                  }
                                  setState(() {});
                                },
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Center(
                                      child: AspectRatio(
                                        aspectRatio: _videoController
                                            .value.aspectRatio,
                                        child: VideoPlayer(
                                          _videoController,
                                        ),
                                      ),
                                    ),
                                    if (!_videoController.value.isPlaying)
                                      const Icon(
                                        Icons.play_circle_fill_rounded,
                                        color: Colors.white,
                                        size: 58,
                                      ),
                                  ],
                                ),
                              )
                            : const Center(
                                child: CircularProgressIndicator(
                                  color: purple,
                                ),
                              ),
                      ),

                      const SizedBox(height: 22),

                      _sectionTitle('الوصف'),

                      TextField(
                        controller: _captionController,
                        maxLines: 4,
                        minLines: 3,
                        maxLength: 500,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                        ),
                        decoration: _decoration(
                          'اكتب وصف الفيديو...',
                        ),
                      ),

                      const SizedBox(height: 14),

                      _sectionTitle('الهاشتاكات'),

                      TextField(
                        controller: _hashtagsController,
                        maxLines: 2,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                        ),
                        decoration: _decoration(
                          '#العراق  #ريلز  #fyp',
                        ),
                      ),

                      const SizedBox(height: 20),

                      _sectionTitle(
                        'من يستطيع مشاهدة هذا الفيديو؟',
                      ),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xff171225),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _visibility,
                            isExpanded: true,
                            dropdownColor: const Color(0xff171225),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'عام',
                                child: Text('عام - الجميع'),
                              ),
                              DropdownMenuItem(
                                value: 'الأصدقاء',
                                child: Text('الأصدقاء'),
                              ),
                              DropdownMenuItem(
                                value: 'خاص',
                                child: Text('خاص - أنا فقط'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _visibility = value;
                                });
                              }
                            },
                          ),
                        ),
                      ),

                      const SizedBox(height: 15),

                      const Text(
                        'إعدادات المنشور ستُحفظ عند ربط خدمة رفع الفيديو.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white38,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              Container(
                padding: const EdgeInsets.fromLTRB(
                  16, 12, 16, 16,
                ),
                decoration: const BoxDecoration(
                  color: background,
                  border: Border(
                    top: BorderSide(color: Colors.white12),
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed:
                        _videoReady && !_isSubmitting
                            ? _submitPost
                            : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: purple,
                      disabledBackgroundColor:
                          const Color(0xff403650),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isSubmitting
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                          )
                        : const Text(
                            'نشر',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
