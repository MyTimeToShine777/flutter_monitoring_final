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

class ScreenRecordingsScreen extends StatefulWidget {
  final String deviceId;
  const ScreenRecordingsScreen({super.key, required this.deviceId});

  @override
  State<ScreenRecordingsScreen> createState() => _ScreenRecordingsScreenState();
}

class _ScreenRecordingsScreenState extends State<ScreenRecordingsScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  List<ScreenRecording> _recordings = [];
  bool _isLoading = true;
  bool _isSendingCommand = false;
  StreamSubscription? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = _firebaseService.getScreenRecordingsStream(widget.deviceId).listen((recordings) {
      if (mounted) {
        setState(() {
          _recordings = recordings;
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

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.clayBackground,
      child: Column(
        children: [
          // Action buttons at top
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            child: Row(
              children: [
                Expanded(
                  child: _ActionButton(
                    icon: Icons.screenshot_rounded,
                    label: 'Take Screenshot',
                    color: const Color(0xFF00BCD4),
                    isLoading: _isSendingCommand,
                    onTap: () => _sendCaptureCommand(CommandType.takeScreenshot),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: _ActionButton(
                    icon: Icons.screen_share_rounded,
                    label: 'Record Screen',
                    color: const Color(0xFF9C27B0),
                    isLoading: _isSendingCommand,
                    onTap: () => _sendCaptureCommand(CommandType.recordScreen),
                  ),
                ),
              ],
            ),
          ),
          // Content
          Expanded(
            child: _isLoading
                ? const ClayLoadingState()
                : _recordings.isEmpty
                    ? const ClayEmptyState(
                        icon: Icons.videocam_rounded,
                        title: 'No Screen Captures',
                        subtitle: 'Use the buttons above to capture the screen',
                      )
                    : GridView.builder(
                        padding: EdgeInsets.all(10.w),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 10.w,
                          mainAxisSpacing: 10.h,
                        ),
                        itemCount: _recordings.length,
                        itemBuilder: (context, index) =>
                            _buildRecordingItem(_recordings[index]),
                      ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendCaptureCommand(CommandType type) async {
    setState(() => _isSendingCommand = true);
    try {
      final command = RemoteCommand(
        id: '',
        type: type,
        data: {},
        status: CommandStatus.pending,
        createdAt: DateTime.now(),
      );
      await _firebaseService.sendRemoteCommand(widget.deviceId, command);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(type == CommandType.takeScreenshot
                ? 'Screenshot command sent!'
                : 'Screen recording started!'),
            backgroundColor: AppTheme.primaryColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed: $e'),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
    if (mounted) setState(() => _isSendingCommand = false);
  }

  Widget _buildRecordingItem(ScreenRecording recording) {
    return GestureDetector(
      onTap: () => _openRecording(recording),
      child: Container(
        decoration: AppTheme.clayRaised(radius: 14),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              recording.thumbnailUrl.isNotEmpty
                  ? recording.thumbnailUrl
                  : recording.fileUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Center(
                child: Icon(Icons.broken_image_rounded,
                    size: 40, color: AppTheme.textSecondaryLight),
              ),
            ),
            if (recording.isVideo)
              Center(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.black45,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.play_arrow_rounded,
                      color: Colors.white, size: 32),
                ),
              ),
            // Type badge
            Positioned(
              top: 6,
              left: 6,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: recording.isScreenshot
                      ? const Color(0xFF00BCD4)
                      : const Color(0xFF9C27B0),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  recording.isScreenshot ? 'SCREENSHOT' : 'VIDEO',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 8.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.all(8.w),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withOpacity(0.8),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recording.appName ?? 'Screen',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      DateFormat('MMM d, h:mm a').format(recording.timestamp),
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 9.sp,
                      ),
                    ),
                    if (recording.isVideo && recording.formattedDuration.isNotEmpty)
                      Text(
                        recording.formattedDuration,
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 9.sp,
                        ),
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

  void _openRecording(ScreenRecording recording) {
    if (recording.isScreenshot) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => Scaffold(
            appBar: AppBar(
              title: Text(recording.appName ?? 'Screenshot'),
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
            ),
            backgroundColor: Colors.black,
            body: PhotoView(
              imageProvider: NetworkImage(recording.fileUrl),
              minScale: PhotoViewComputedScale.contained,
              maxScale: PhotoViewComputedScale.covered * 2,
              backgroundDecoration:
                  const BoxDecoration(color: Colors.black),
              loadingBuilder: (context, event) => const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
              errorBuilder: (context, error, stackTrace) => const Center(
                child: Icon(Icons.broken_image,
                    color: Colors.white, size: 64),
              ),
            ),
          ),
        ),
      );
    } else if (recording.isVideo) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => _VideoPlayerPage(recording: recording),
        ),
      );
    }
  }
}

/// ─── Action Button ──────────────────────────────────────────
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool isLoading;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 14.h),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color, color.withOpacity(0.7)],
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isLoading)
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white.withOpacity(0.8),
                ),
              )
            else
              Icon(icon, color: Colors.white, size: 20),
            SizedBox(width: 8.w),
            Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 13.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ─── Video Player Page ──────────────────────────────────────
class _VideoPlayerPage extends StatefulWidget {
  final ScreenRecording recording;
  const _VideoPlayerPage({required this.recording});

  @override
  State<_VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<_VideoPlayerPage> {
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
      Uri.parse(widget.recording.fileUrl),
    );
    try {
      await _videoController.initialize();
      _chewieController = ChewieController(
        videoPlayerController: _videoController,
        autoPlay: true,
        looping: false,
        aspectRatio: _videoController.value.aspectRatio,
        errorBuilder: (context, errorMessage) => Center(
          child:
              Text(errorMessage, style: const TextStyle(color: Colors.white)),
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
        title: Text(widget.recording.appName ?? 'Recording'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      backgroundColor: Colors.black,
      body: _hasError
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_rounded,
                      color: AppTheme.error, size: 48),
                  const SizedBox(height: 16),
                  const Text('Failed to load video',
                      style: TextStyle(color: Colors.white)),
                ],
              ),
            )
          : _chewieController != null
              ? Chewie(controller: _chewieController!)
              : const Center(
                  child:
                      CircularProgressIndicator(color: Colors.white),
                ),
    );
  }
}
