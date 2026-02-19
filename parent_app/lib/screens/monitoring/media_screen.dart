import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:photo_view/photo_view.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import '../../services/firebase_service.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/clay_list_helpers.dart';

class MediaScreen extends StatefulWidget {
  final String deviceId;
  const MediaScreen({super.key, required this.deviceId});

  @override
  State<MediaScreen> createState() => _MediaScreenState();
}

class _MediaScreenState extends State<MediaScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  List<MediaFile> _files = [];
  bool _isLoading = true;
  bool _isSyncing = false;
  StreamSubscription? _subscription;
  String _filterType = 'all'; // all, image, video

  @override
  void initState() {
    super.initState();
    _subscription = _firebaseService.getMediaFilesStream(widget.deviceId).listen((files) {
      if (mounted) {
        setState(() {
          _files = files;
          _isLoading = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _syncNow() async {
    setState(() => _isSyncing = true);
    try {
      final command = RemoteCommand(
        id: '',
        type: CommandType.syncData,
        data: {'target': 'media'},
        status: CommandStatus.pending,
        createdAt: DateTime.now(),
      );
      await _firebaseService.sendRemoteCommand(widget.deviceId, command);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Sync command sent!'),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (_) {}
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _isSyncing = false);
  }

  List<MediaFile> get _filteredFiles {
    if (_filterType == 'all') return _files;
    if (_filterType == 'image') return _files.where((f) => f.isImage).toList();
    if (_filterType == 'video') return _files.where((f) => f.isVideo).toList();
    return _files;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isSyncing ? null : _syncNow,
        icon: _isSyncing
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : const Icon(Icons.sync_rounded),
        label: Text(_isSyncing ? 'Syncing...' : 'Sync Now'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const ClayLoadingState();
    if (_files.isEmpty) {
      return const ClayEmptyState(
        icon: Icons.photo_library_rounded,
        title: 'No Media Found',
        subtitle: 'Photos and videos will appear here',
      );
    }

    final imageCount = _files.where((f) => f.isImage).length;
    final videoCount = _files.where((f) => f.isVideo).length;

    return Container(
      color: AppTheme.clayBackground,
      child: Column(
        children: [
          // Filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.all(10.w),
            child: Row(
              children: [
                _buildChip('All (${_files.length})', _filterType == 'all',
                    () => setState(() => _filterType = 'all')),
                SizedBox(width: 8.w),
                _buildChip('Photos ($imageCount)', _filterType == 'image',
                    () => setState(() => _filterType = 'image')),
                SizedBox(width: 8.w),
                _buildChip('Videos ($videoCount)', _filterType == 'video',
                    () => setState(() => _filterType = 'video')),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: EdgeInsets.all(6.w),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 4.w,
                mainAxisSpacing: 4.h,
              ),
              itemCount: _filteredFiles.length,
              itemBuilder: (context, index) =>
                  _buildMediaItem(_filteredFiles[index], index),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        decoration: selected
            ? BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              )
            : AppTheme.clayFlat(radius: 20),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.sp,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppTheme.textSecondaryLight,
          ),
        ),
      ),
    );
  }

  Widget _buildMediaItem(MediaFile file, int index) {
    return GestureDetector(
      onTap: () => _openMedia(file, index),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              file.thumbnailUrl.isNotEmpty ? file.thumbnailUrl : file.fileUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: AppTheme.primaryColor.withOpacity(0.08),
                child: Center(
                  child: Icon(
                    file.isVideo ? Icons.videocam_rounded : Icons.image_rounded,
                    size: 28,
                    color: AppTheme.primaryColor.withOpacity(0.4),
                  ),
                ),
              ),
            ),
            if (file.isVideo) ...[
              Center(
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black45,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
              if (file.duration != null)
                Positioned(
                  bottom: 4,
                  right: 4,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      _formatDuration(file.duration!),
                      style: TextStyle(color: Colors.white, fontSize: 9.sp),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  void _openMedia(MediaFile file, int index) {
    if (file.isImage) {
      // Open full-screen zoomable image viewer
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => Scaffold(
            appBar: AppBar(
              title: Text(file.fileName, overflow: TextOverflow.ellipsis),
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              actions: [
                Padding(
                  padding: EdgeInsets.only(right: 12.w),
                  child: Center(
                    child: Text(
                      file.formattedSize,
                      style: TextStyle(fontSize: 12.sp, color: Colors.white70),
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.black,
            body: PhotoView(
              imageProvider: NetworkImage(file.fileUrl),
              minScale: PhotoViewComputedScale.contained,
              maxScale: PhotoViewComputedScale.covered * 3,
              backgroundDecoration: const BoxDecoration(color: Colors.black),
              loadingBuilder: (context, event) => const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
              errorBuilder: (context, error, stackTrace) => const Center(
                child: Icon(Icons.broken_image, color: Colors.white, size: 64),
              ),
            ),
          ),
        ),
      );
    } else if (file.isVideo) {
      // Open video player
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => _MediaVideoPlayer(file: file),
        ),
      );
    }
  }

  String _formatDuration(int seconds) {
    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }
}

/// ─── Media Video Player ─────────────────────────────────────
class _MediaVideoPlayer extends StatefulWidget {
  final MediaFile file;
  const _MediaVideoPlayer({required this.file});

  @override
  State<_MediaVideoPlayer> createState() => _MediaVideoPlayerState();
}

class _MediaVideoPlayerState extends State<_MediaVideoPlayer> {
  late VideoPlayerController _videoController;
  ChewieController? _chewieController;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    _videoController = VideoPlayerController.networkUrl(
      Uri.parse(widget.file.fileUrl),
    );
    try {
      await _videoController.initialize();
      _chewieController = ChewieController(
        videoPlayerController: _videoController,
        autoPlay: true,
        looping: false,
        aspectRatio: _videoController.value.aspectRatio,
        errorBuilder: (context, errorMessage) => Center(
          child: Text(errorMessage, style: const TextStyle(color: Colors.white)),
        ),
      );
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) setState(() => _hasError = true);
    }
  }

  @override
  void dispose() {
    _chewieController?.dispose();
    _videoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.file.fileName, overflow: TextOverflow.ellipsis),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      backgroundColor: Colors.black,
      body: _hasError
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_rounded, color: AppTheme.error, size: 48),
                  const SizedBox(height: 16),
                  const Text('Failed to load video',
                      style: TextStyle(color: Colors.white)),
                ],
              ),
            )
          : _chewieController != null
              ? Chewie(controller: _chewieController!)
              : const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
    );
  }
}
