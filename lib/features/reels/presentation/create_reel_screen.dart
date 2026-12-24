import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:photo_manager/photo_manager.dart';
import 'media_picker_screen.dart';
import 'reel_details_screen.dart';
class CreateReelScreen extends StatefulWidget {
  const CreateReelScreen({super.key});

  @override
  State<CreateReelScreen> createState() => _CreateReelScreenState();
}

class _CreateReelScreenState extends State<CreateReelScreen> {
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  VideoPlayerController? _videoController;
  File? _previewVideoFile;
  bool _isVideoPreview = false;
  bool _isCameraReady = false;
  bool _isRecording = false;
  bool _flashOn = false;
  bool _isInitializing = true;
  List<AssetEntity> _selectedAssets = [];
  CameraLensDirection _lensDirection = CameraLensDirection.back;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();

      if (_cameras.isEmpty) {
        throw Exception('No camera found');
      }

      await _startCamera();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _isCameraReady = false;
        });
      }
    }
  }

  Future<void> _startCamera() async {
    final camera = _cameras.firstWhere(
      (camera) => camera.lensDirection == _lensDirection,
      orElse: () => _cameras.first,
    );

    final controller = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: true,
    );

    await controller.initialize();

    if (!mounted) {
      await controller.dispose();
      return;
    }

    _cameraController = controller;

    setState(() {
      _isCameraReady = true;
      _isInitializing = false;
    });
  }

  Future<void> _switchCamera() async {
    if (_isRecording || _cameras.length < 2) return;

    setState(() {
      _isCameraReady = false;
      _isInitializing = true;
    });

    await _cameraController?.dispose();
    _cameraController = null;

    _lensDirection =
        _lensDirection == CameraLensDirection.back
            ? CameraLensDirection.front
            : CameraLensDirection.back;

    _flashOn = false;

    await _startCamera();
  }

  Future<void> _toggleFlash() async {
    final controller = _cameraController;

    if (controller == null || !controller.value.isInitialized) {
      return;
    }

    try {
      final newValue = !_flashOn;

      await controller.setFlashMode(
        newValue ? FlashMode.torch : FlashMode.off,
      );

      setState(() {
        _flashOn = newValue;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('الفلاش غير متاح لهذه الكاميرا'),
        ),
      );
    }
  }

  Future<void> _toggleRecording() async {
    final controller = _cameraController;

    if (controller == null || !controller.value.isInitialized) {
      return;
    }

    try {
      if (_isRecording) {
        final video = await controller.stopVideoRecording();

        setState(() {
          _isRecording = false;
        });

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تسجيل الفيديو بنجاح'),
          ),
        );

        debugPrint('Recorded video: ${video.path}');
      } else {
        await controller.startVideoRecording();

        setState(() {
          _isRecording = true;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isRecording = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر تسجيل الفيديو'),
        ),
      );
    }
  }

  Future<void> _openGallery() async {
  if (_isRecording) return;

  await _cameraController?.dispose();
  _cameraController = null;

  if (!mounted) return;

  setState(() {
    _isCameraReady = false;
    _isInitializing = true;
  });

  final selected = await Navigator.push<List<AssetEntity>>(
    context,
    MaterialPageRoute(
      builder: (_) => const MediaPickerScreen(),
    ),
  );

  if (!mounted) return;

  if (selected == null || selected.isEmpty) {
    await _startCamera();
    return;
  }

  final videos = selected
      .where((asset) => asset.type == AssetType.video)
      .toList();

  if (videos.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('يرجى اختيار فيديو')),
    );
    await _startCamera();
    return;
  }

  _selectedAssets = selected;
  await _showVideoPreview(videos.first);
  }


  Future<void> _showVideoPreview(AssetEntity asset) async {
  try {
    final file = await asset.file;

    if (file == null) {
      throw Exception('Video file not found');
    }

    await _videoController?.dispose();
    _previewVideoFile = file;
    final controller = VideoPlayerController.file(file);
    _videoController = controller;

    await controller.initialize();
    await controller.setLooping(true);

    if (!mounted) return;

    setState(() {
      _isVideoPreview = true;
      _isCameraReady = false;
      _isInitializing = false;
    });

    await controller.play();
  } catch (e) {
    if (!mounted) return;

    setState(() {
      _isVideoPreview = false;
      _isInitializing = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تعذر تشغيل معاينة الفيديو'),
      ),
    );

    await _startCamera();
  }
  }


    Future<void> _openReelDetails() async {
  final file = _previewVideoFile;
  if (file == null) return;

  await _videoController?.pause();

  final details = await Navigator.push<Map<String, dynamic>>(
    context,
    MaterialPageRoute(
      builder: (_) => ReelDetailsScreen(videoFile: file),
    ),
  );

  if (!mounted) return;

  if (details != null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم تجهيز تفاصيل الفيديو. النشر غير مفعّل بعد'),
      ),
    );
  }

  await _videoController?.play();
    }
    void _addSound() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('إضافة الصوت ستكون متاحة قريباً'),
      ),
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff090711),
      body: Stack(
        fit: StackFit.expand,      
        children: [


      if (_isVideoPreview)
  Positioned(
    bottom: 100,
    left: 24,
    right: 24,
    child: Center(
      child: SizedBox(
        width: 170,
        height: 50,
        child: ElevatedButton(
          onPressed: _openReelDetails,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF8B5CF6),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(25),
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
      ),
    ),
  ),    
      if (_isVideoPreview &&
    _videoController != null &&
    _videoController!.value.isInitialized)
  Center(
    child: AspectRatio(
      aspectRatio: _videoController!.value.aspectRatio,
      child: VideoPlayer(_videoController!),
    ),
  )
else if (_isCameraReady &&
    _cameraController != null &&
    _cameraController!.value.isInitialized)
  CameraPreview(_cameraController!)
else
            Container(
              color: const Color(0xff090711),
              child: Center(
                child: _isInitializing
                    ? const CircularProgressIndicator(
                        color: Colors.white,
                      )
                    : const Icon(
                        Icons.camera_alt_outlined,
                        color: Colors.white54,
                        size: 55,
                      ),
              ),
            ),

          SafeArea(
            child: Stack(
              children: [
               if (!_isVideoPreview)
                Positioned(
                  top: 12,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: GestureDetector(
                      onTap: _addSound,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.music_note_rounded,
                              color: Colors.white,
                              size: 21,
                            ),
                            SizedBox(width: 7),
                            Text(
                              'إضافة صوت',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                Positioned(
                  top: 12,
                  right: 16,
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 29,
                    ),
                  ),
                ),
                if (!_isVideoPreview)
                Positioned(
                  left: 18,
                  top: 95,
                  child: Column(
                    children: [
                      _cameraButton(
                        icon: Icons.cached_rounded,
                        onTap: _switchCamera,
                      ),
                      const SizedBox(height: 25),
                      _cameraButton(
                        icon: _flashOn
                            ? Icons.flash_on_rounded
                            : Icons.flash_off_rounded,
                        onTap: _toggleFlash,
                      ),
                    ],
                  ),
                ),

                if (!_isVideoPreview)
                Positioned(
                  bottom: 25,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      const SizedBox(width: 65),

                      GestureDetector(
                        onTap: _toggleRecording,
                        child: Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white,
                              width: 5,
                            ),
                          ),
                          padding: const EdgeInsets.all(5),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: _isRecording
                                  ? BoxShape.rectangle
                                  : BoxShape.circle,
                              borderRadius: _isRecording
                                  ? BorderRadius.circular(8)
                                  : null,
                            ),
                          ),
                        ),
                      ),

                      GestureDetector(
                        onTap: _openGallery,
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.white70,
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.photo_library_outlined,
                            color: Colors.white,
                            size: 25,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _cameraButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.4),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: 27,
        ),
      ),
    );
  }
}

