
import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:wechat_assets_picker/wechat_assets_picker.dart';

class MediaPickerScreen extends StatefulWidget {
  const MediaPickerScreen({super.key});

  @override
  State<MediaPickerScreen> createState() => _MediaPickerScreenState();
}

class _MediaPickerScreenState extends State<MediaPickerScreen> {
  static const Color _background = Color(0xFF090711);
  static const Color _purple = Color(0xFF8B5CF6);
  static const Color _pink = Color(0xFFFF477E);

  final ScrollController _scrollController = ScrollController();
  final List<AssetEntity> _assets = [];
  final List<AssetEntity> _selected = [];

  List<AssetPathEntity> _albums = [];
  AssetPathEntity? _currentAlbum;

  int _tabIndex = 0;
  int _page = 0;
  int _galleryRequestId = 0;

  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  bool _multipleSelection = true;

  static const int _pageSize = 60;
  static const int _maxSelection = 20;

  RequestType get _requestType {
    switch (_tabIndex) {
      case 1:
        return RequestType.video;
      case 2:
        return RequestType.image;
      default:
        return RequestType.common;
    }
  }

  @override
  void initState() {
    super.initState();
    _initializeGallery();

    _scrollController.addListener(() {
      if (!_scrollController.hasClients) return;

      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 300) {
        _loadMore();
      }
    });
  }

  Future<void> _initializeGallery() async {
    final requestId = ++_galleryRequestId;

    try {
      final permission =
          await PhotoManager.requestPermissionExtend();

      if (!mounted || requestId != _galleryRequestId) return;

      if (!permission.hasAccess) {
        setState(() => _loading = false);
        return;
      }

      final albums = await PhotoManager.getAssetPathList(
        type: _requestType,
        hasAll: true,
        onlyAll: false,
      );

      if (!mounted || requestId != _galleryRequestId) return;

      setState(() {
        _albums = albums;
        _currentAlbum = albums.isNotEmpty ? albums.first : null;
      });

      if (_currentAlbum != null) {
        await _loadAssets(reset: true, requestId: requestId);
      } else {
        setState(() => _loading = false);
      }
    } catch (e) {
      if (!mounted || requestId != _galleryRequestId) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _loadAssets({
    bool reset = false,
    int? requestId,
  }) async {
    final album = _currentAlbum;
    final activeRequestId = requestId ?? _galleryRequestId;

    if (album == null) return;

    if (reset) {
      _page = 0;
      _hasMore = true;
      _assets.clear();
      _loading = true;
    } else {
      if (_loadingMore || !_hasMore || _loading) return;
      _loadingMore = true;
    }

    if (mounted) setState(() {});

    try {
      final result = await album.getAssetListPaged(
        page: _page,
        size: _pageSize,
      );

      if (!mounted ||
          activeRequestId != _galleryRequestId ||
          album.id != _currentAlbum?.id) {
        return;
      }

      setState(() {
        _assets.addAll(result);
        _page++;
        _hasMore = result.length == _pageSize;
        _loading = false;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted || activeRequestId != _galleryRequestId) return;

      setState(() {
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  Future<void> _loadMore() async {
    await _loadAssets();
  }

  Future<void> _changeTab(int index) async {
    if (index == _tabIndex) return;

    setState(() {
      _tabIndex = index;
      _loading = true;
      _loadingMore = false;
      _hasMore = true;
      _page = 0;
      _assets.clear();
      _albums.clear();
      _currentAlbum = null;
    });

    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }

    await _initializeGallery();
  }

  List<AssetEntity> get _visibleAssets {
    if (_tabIndex == 1) {
      return _assets
          .where((asset) => asset.type == AssetType.video)
          .toList();
    }

    if (_tabIndex == 2) {
      return _assets
          .where((asset) => asset.type == AssetType.image)
          .toList();
    }

    return _assets;
  }

  int get _selectedVideoSeconds {
    return _selected
        .where((asset) => asset.type == AssetType.video)
        .fold<int>(
          0,
          (total, asset) => total + asset.videoDuration.inSeconds,
        );
  }

  bool _isSelected(AssetEntity asset) {
    return _selected.any((item) => item.id == asset.id);
  }

  int _selectionNumber(AssetEntity asset) {
    return _selected.indexWhere((item) => item.id == asset.id) + 1;
  }

  void _toggleAsset(AssetEntity asset) {
    if (_isSelected(asset)) {
      setState(() {
        _selected.removeWhere((item) => item.id == asset.id);
      });
      return;
    }

    if (!_multipleSelection) {
      setState(() {
        _selected.clear();
        _selected.add(asset);
      });
      return;
    }

    if (_selected.length >= _maxSelection) {
      _showMessage('يمكنك اختيار 20 ملفاً كحد أقصى');
      return;
    }

    if (asset.type == AssetType.video) {
      final nextDuration =
          _selectedVideoSeconds + asset.videoDuration.inSeconds;

      if (nextDuration > 60) {
        _showMessage(
          'مجموع مدة الفيديوهات لا يمكن أن يتجاوز 60 ثانية',
        );
        return;
      }
    }

    setState(() {
      _selected.add(asset);
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF241A35),
      ),
    );
  }

  Future<void> _showAlbums() async {
    if (_albums.isEmpty) return;

    final selectedAlbum = await showModalBottomSheet<AssetPathEntity>(
      context: context,
      backgroundColor: const Color(0xFF171225),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: SizedBox(
            height: 420,
            child: Column(
              children: [
                const SizedBox(height: 16),
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white30,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.all(18),
                  child: Text(
                    'اختيار الألبوم',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _albums.length,
                    itemBuilder: (context, index) {
                      final album = _albums[index];
                      final isCurrent =
                          album.id == _currentAlbum?.id;

                      return ListTile(
                        leading: const Icon(
                          Icons.photo_library_outlined,
                          color: Colors.white70,
                        ),
                        title: Text(
                          album.name,
                          style: const TextStyle(
                            color: Colors.white,
                          ),
                        ),
                        trailing: isCurrent
                            ? const Icon(
                                Icons.check_circle,
                                color: _pink,
                              )
                            : null,
                        onTap: () {
                          Navigator.pop(context, album);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selectedAlbum == null || !mounted) return;

    setState(() {
      _currentAlbum = selectedAlbum;
      _selected.clear();
    });

    await _loadAssets(reset: true);
  }

  void _continue() {
    if (_selected.isEmpty) return;

    Navigator.pop<List<AssetEntity>>(
      context,
      List<AssetEntity>.from(_selected),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.close,
              color: Colors.white,
              size: 29,
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: _showAlbums,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 11,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFF24202C),
                borderRadius: BorderRadius.circular(25),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.keyboard_arrow_down,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _currentAlbum?.name ?? 'الأحدث',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    const tabs = ['الكل', 'الفيديوهات', 'الصور'];

    return SizedBox(
      height: 52,
      child: Row(
        children: List.generate(tabs.length, (index) {
          final active = _tabIndex == index;

          return Expanded(
            child: GestureDetector(
              onTap: () => _changeTab(index),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    tabs[index],
                    style: TextStyle(
                      color: active ? Colors.white : Colors.white54,
                      fontSize: 15,
                      fontWeight:
                          active ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    height: 3,
                    width: 58,
                    decoration: BoxDecoration(
                      color: active ? _purple : Colors.transparent,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildAssetTile(AssetEntity asset) {
    final selected = _isSelected(asset);
    final number = _selectionNumber(asset);

    return GestureDetector(
      onTap: () => _toggleAsset(asset),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AssetEntityImage(
            asset,
            isOriginal: false,
            fit: BoxFit.cover,
            thumbnailSize: const ThumbnailSize.square(300),
          ),
          if (selected)
            Container(
              color: _purple.withValues(alpha: 0.25),
            ),
          if (asset.type == AssetType.video)
            Positioned(
              left: 7,
              bottom: 7,
              child: Text(
                _formatDuration(asset.videoDuration),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  shadows: [
                    Shadow(
                      color: Colors.black,
                      blurRadius: 5,
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              width: 25,
              height: 25,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? _pink : Colors.black26,
                border: Border.all(
                  color: selected ? _pink : Colors.white70,
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: selected
                  ? Text(
                      '$number',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;

    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  Widget _buildGallery() {
    final assets = _visibleAssets;

    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: _purple),
      );
    }

    if (_albums.isEmpty || assets.isEmpty) {
      return Center(
        child: Text(
          _albums.isEmpty
              ? 'لا توجد صلاحية للوصول إلى الصور والفيديوهات'
              : 'لا توجد ملفات في هذا القسم',
          style: const TextStyle(color: Colors.white70),
          textAlign: TextAlign.center,
        ),
      );
    }

    return GridView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(2),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 3,
        mainAxisSpacing: 3,
      ),
      itemCount: assets.length + (_loadingMore ? 3 : 0),
      itemBuilder: (context, index) {
        if (index >= assets.length) {
          return const Center(
            child: CircularProgressIndicator(
              color: _purple,
            ),
          );
        }

        return _buildAssetTile(assets[index]);
      },
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 15, 18, 18),
      decoration: const BoxDecoration(
        color: _background,
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _multipleSelection = !_multipleSelection;

                  if (!_multipleSelection && _selected.length > 1) {
                    final lastSelected = _selected.last;
                    _selected
                      ..clear()
                      ..add(lastSelected);
                  }
                });
              },
              child: Row(
                children: [
                  Container(
                    width: 23,
                    height: 23,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _multipleSelection
                          ? _pink
                          : Colors.transparent,
                      border: Border.all(
                        color: _multipleSelection
                            ? _pink
                            : Colors.white54,
                      ),
                    ),
                    child: _multipleSelection
                        ? const Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 16,
                          )
                        : null,
                  ),
                  const SizedBox(width: 9),
                  const Flexible(
                    child: Text(
                      'اختيار متعدد',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  if (_selected.isNotEmpty)
                    Text(
                      ' (${_selected.length})',
                      style: const TextStyle(
                        color: _pink,
                        fontSize: 13,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _selected.isEmpty ? null : _continue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _pink,
                  disabledBackgroundColor: const Color(0xFF51414A),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  _selected.isEmpty
                      ? 'التالي'
                      : 'التالي (${_selected.length})',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _background,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildTabs(),
              const Divider(
                height: 1,
                color: Colors.white12,
              ),
              Expanded(child: _buildGallery()),
              _buildBottomBar(),
            ],
          ),
        ),
      ),
    );
  }
}
