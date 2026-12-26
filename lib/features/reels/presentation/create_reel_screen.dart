import 'dart:io';

import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:video_player/video_player.dart';
import 'package:photo_manager/photo_manager.dart';
import '../../../core/network/backend_api_service.dart';
import 'media_picker_screen.dart';
import 'reel_details_screen.dart';

class CreateReelScreen extends StatefulWidget {
  const CreateReelScreen({super.key});

  @override
  State<CreateReelScreen> createState() => _CreateReelScreenState();
}

class _CreateReelScreenState extends State<CreateReelScreen> {
  CameraController? _cameraController;
  VideoPlayerController? _videoController;

  List<CameraDescription> _cameras = [];

  File? _previewVideoFile;

  CameraLensDirection _lensDirection = CameraLensDirection.back;

  bool _isCameraReady = false;
  bool _isInitializing = true;
  bool _isRecording = false;
  bool _isVideoPreview = false;
  bool _flashOn = false;
  bool _isOpeningPage = false;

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
      debugPrint('Camera error: $e');

      if (!mounted) return;

      setState(() {
        _isInitializing = false;
        _isCameraReady = false;
      });
    }
  }

  Future<void> _startCamera() async {
    if (_cameras.isEmpty) return;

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
      _isVideoPreview = false;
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

    if (controller == null ||
        !controller.value.isInitialized) {
      return;
    }

    try {
      final newValue = !_flashOn;

      await controller.setFlashMode(
        newValue ? FlashMode.torch : FlashMode.off,
      );

      if (!mounted) return;

      setState(() {
        _flashOn = newValue;
      });
    } catch (e) {
      _showMessage('الفلاش غير متاح لهذه الكاميرا');
    }
  }

  Future<void> _toggleRecording() async {
    final controller = _cameraController;

    if (controller == null ||
        !controller.value.isInitialized ||
        _isOpeningPage) {
      return;
    }

    try {
      if (!_isRecording) {
        await controller.startVideoRecording();

        if (!mounted) return;

        setState(() {
          _isRecording = true;
        });
      } else {
        final video = await controller.stopVideoRecording();

        if (!mounted) return;

        setState(() {
          _isRecording = false;
          _isCameraReady = false;
          _isInitializing = true;
        });

        await _cameraController?.dispose();
        _cameraController = null;

        await _showVideoPreview(File(video.path));
      }
    } catch (e) {
      debugPrint('Recording error: $e');

      if (!mounted) return;

      setState(() {
        _isRecording = false;
      });

      _showMessage('تعذر تسجيل الفيديو');
    }
  }

  Future<void> _openGallery() async {
    if (_isRecording || _isOpeningPage) return;

    setState(() {
      _isCameraReady = false;
      _isInitializing = true;
    });

    await _cameraController?.dispose();
    _cameraController = null;

    if (!mounted) return;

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
      _showMessage('يرجى اختيار فيديو');
      await _startCamera();
      return;
    }

    final file = await videos.first.file;

    if (file == null) {
      _showMessage('تعذر قراءة ملف الفيديو');
      await _startCamera();
      return;
    }

    await _showVideoPreview(file);
  }

  Future<void> _showVideoPreview(File file) async {
    try {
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
      debugPrint('Preview error: $e');

      if (!mounted) return;

      _showMessage('تعذر تشغيل معاينة الفيديو');

      await _videoController?.dispose();
      _videoController = null;
      _previewVideoFile = null;

      await _startCamera();
    }
  }

  
 
Future<void> _openReelDetails() async {
  final file = _previewVideoFile;

  if (file == null || _isOpeningPage) return;

  _isOpeningPage = true;

  await _videoController?.pause();

  try {
    // فتح صفحة تفاصيل الفيديو
    final details = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => ReelDetailsScreen(
          videoFile: file,
        ),
      ),
    );

    if (!mounted) return;

    // إذا المستخدم رجع بدون نشر
    if (details != null) {
      final fileSize = await file.length();

      // المرحلة الأولى: إنشاء رابط الرفع
      final uploadData = await BackendApiService.post(
        endpoint: '/reels/create-upload',
        body: {
          'fileSize': fileSize,
          'caption': details['caption'] ?? '',
          'hashtags': details['hashtags'] ?? '',
          'visibility': details['visibility'] ?? 'عام',
        },
      );

      final uploadUrl = uploadData['uploadUrl'];
      final videoUid = uploadData['videoUid'];

      if (uploadUrl is! String || videoUid is! String) {
        throw Exception('بيانات رابط الرفع غير مكتملة');
      }

      // المرحلة الثانية: رفع الفيديو فعلياً
      await BackendApiService.uploadVideo(
        uploadUrl: uploadUrl,
        videoFile: file,
        onProgress: (progress) {
          debugPrint(
            'Video upload: ${(progress * 100).toStringAsFixed(0)}%',
          );
        },
      );

      if (!mounted) return;

      _showMessage('اكتمل الرفع، نتحقق من معالجة الفيديو...');

      // المرحلة الثالثة: فحص حالة الفيديو
      var videoPublished = false;
      var videoFailed = false;

      for (var attempt = 0; attempt < 20; attempt++) {
        try {
          final statusData = await BackendApiService.get(
            endpoint: '/reels/$videoUid/status',
          );

          final status = statusData['status'];

          debugPrint('Reel status: $status');

          if (status == 'published') {
            videoPublished = true;
            break;
          }

          if (status == 'failed') {
            videoFailed = true;
            break;
          }
        } catch (e) {
          debugPrint('Status check error: $e');
        }

        await Future.delayed(const Duration(seconds: 3));
      }

      if (!mounted) return;

       if (videoPublished) {
  _showMessage('تم نشر الفيديو بنجاح');

  Navigator.pop(context, true);
  return;

} else if (videoFailed) {
        _showMessage('تعذرت معالجة الفيديو');
      } else {
        _showMessage('الفيديو رُفع، لكنه ما زال قيد المعالجة');
      }
    }
  } catch (e) {
    if (mounted) {
      _showMessage('فشل رفع الفيديو: $e');
    }
  } finally {
    _isOpeningPage = false;

    if (mounted) {
      await _videoController?.play();
    }
  }
}


  Future<void> _backToCamera() async {
    await _videoController?.dispose();
    _videoController = null;
    _previewVideoFile = null;

    if (!mounted) return;

    setState(() {
      _isVideoPreview = false;
      _isCameraReady = false;
      _isInitializing = true;
    });

    await _startCamera();
  }

  void _addSound() {
    _showMessage('إضافة الصوت ستكون متاحة قريباً');
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xff241a35),
      ),
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _videoController?.dispose();
    super.dispose();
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

  Widget _buildCameraControls() {
    return SafeArea(
      child: Stack(
        children: [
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
    );
  }

  Widget _buildVideoPreviewControls() {
    return SafeArea(
      child: Stack(
        children: [
          Positioned(
            top: 8,
            right: 12,
            child: IconButton(
              onPressed: _backToCamera,
              icon: const Icon(
                Icons.close_rounded,
                color: Colors.white,
                size: 29,
              ),
            ),
          ),

          Positioned(
            bottom: 22,
            left: 18,
            right: 18,
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _backToCamera,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 54),
                      foregroundColor: Colors.white,
                      side: const BorderSide(
                        color: Colors.white70,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'تغيير الفيديو',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: ElevatedButton(
                    onPressed: _openReelDetails,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff8B5CF6),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 54),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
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
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff090711),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_isVideoPreview &&
              _videoController != null &&
              _videoController!.value.isInitialized)
            Center(
              child: AspectRatio(
                aspectRatio:
                    _videoController!.value.aspectRatio,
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

          if (_isVideoPreview)
            _buildVideoPreviewControls()
          else if (_isCameraReady)
            _buildCameraControls(),
        ],
      ),
    );
  }
}
