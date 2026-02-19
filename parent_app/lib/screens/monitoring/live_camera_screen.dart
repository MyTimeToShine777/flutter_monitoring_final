/*
 * Live Camera Screen — CCTV-Style Video + Photo Capture
 * =====================================================
 * Provides real-time video streaming from child device camera
 * using WebRTC, plus on-demand silent photo capture.
 */

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:photo_view/photo_view.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../services/firebase_service.dart';
import '../../services/config_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/clay_list_helpers.dart';

class LiveCameraScreen extends StatefulWidget {
  final String deviceId;
  const LiveCameraScreen({super.key, required this.deviceId});

  @override
  State<LiveCameraScreen> createState() => _LiveCameraScreenState();
}

class _LiveCameraScreenState extends State<LiveCameraScreen>
    with SingleTickerProviderStateMixin {
  final FirebaseService _firebaseService = FirebaseService();

  // -- Tab controller --
  late TabController _tabController;

  // -- Photo capture --
  bool _isCapturing = false;
  String _selectedCamera = 'back';

  // -- Video stream --
  RTCPeerConnection? _peerConnection;
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();
  bool _isConnecting = false;
  bool _isStreaming = false;
  String? _sessionId;
  String _streamStatus = 'idle'; // idle, connecting, streaming, ended, failed
  Timer? _elapsedTimer;
  int _elapsedSeconds = 0;
  StreamSubscription? _sessionSub;
  StreamSubscription? _iceSub;

  // STUN & TURN config
  // Dynamic RTC Config
  // STUN & TURN servers
  List<Map<String, dynamic>> _iceServers = [
    {'urls': 'stun:stun.l.google.com:19302'},
    {'urls': 'stun:stun1.l.google.com:19302'},
  ];
  bool _isLoadingIce = true;

  Future<void> _fetchIceServers() async {
     try {
       // Use API Key if available
       final apiKey = ConfigService.meteredApiKey;
       if (apiKey != null && apiKey.isNotEmpty) {
           final response = await http.get(Uri.parse('https://monitor.metered.live/api/v1/turn/credentials?apiKey=$apiKey'));
           if (response.statusCode == 200) {
             final List<dynamic> servers = json.decode(response.body);
             _iceServers = servers.cast<Map<String, dynamic>>();
             print("Fetched ${servers.length} ICE servers from Metered API");
             return; // Success
           }
       }
       
       // Fallback to manual if set
       if (ConfigService.turnUrl != null && ConfigService.turnUrl!.isNotEmpty) {
         _iceServers.add({
           'urls': ConfigService.turnUrl,
           'username': ConfigService.turnUsername,
           'credential': ConfigService.turnCredential,
         });
       }
     } catch (e) {
       print("Error fetching ICE servers: $e");
     }
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _remoteRenderer.initialize();
    
    _fetchIceServers().then((_) {
      if (mounted) setState(() => _isLoadingIce = false);
    });
  }

  @override
  void dispose() {
    _stopStream();
    _remoteRenderer.dispose();
    _tabController.dispose();
    _elapsedTimer?.cancel();
    super.dispose();
  }

  // ═══════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    if (_isLoadingIce) {
      return const Center(child: CircularProgressIndicator());
    }
    return Column(
      children: [
        // Tab bar
        Container(
          margin: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
          decoration: AppTheme.clayFlat(radius: 14),
          child: TabBar(
            controller: _tabController,
            dividerColor: Colors.transparent,
            indicatorSize: TabBarIndicatorSize.tab,
            indicator: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(12),
            ),
            labelColor: Colors.white,
            unselectedLabelColor: AppTheme.textSecondaryLight,
            labelStyle: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600),
            padding: const EdgeInsets.all(3),
            tabs: const [
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.videocam_rounded, size: 18),
                    SizedBox(width: 6),
                    Text('Live Video'),
                  ],
                ),
              ),
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.camera_alt_rounded, size: 18),
                    SizedBox(width: 6),
                    Text('Photos'),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Tab views
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildVideoTab(),
              _buildPhotosTab(),
            ],
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════
  // VIDEO TAB — CCTV Style
  // ═══════════════════════════════════════════

  Widget _buildVideoTab() {
    return Column(
      children: [
        // Video display area
        Expanded(
          child: Container(
            margin: EdgeInsets.symmetric(horizontal: 12.w),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Video or placeholder
                if (_isStreaming)
                  RTCVideoView(
                    _remoteRenderer,
                    objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                    mirror: _selectedCamera == 'front',
                  )
                else
                  _buildVideoPlaceholder(),

                // CCTV overlay
                _buildCCTVOverlay(),

                // Connection status badge
                Positioned(
                  top: 10,
                  right: 10,
                  child: _buildStatusBadge(),
                ),
              ],
            ),
          ),
        ),

        SizedBox(height: 10.h),

        // Controls
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.w),
          child: Row(
            children: [
              // Camera toggle
              _buildControlButton(
                icon: _selectedCamera == 'front'
                    ? Icons.camera_front_rounded
                    : Icons.camera_rear_rounded,
                label: _selectedCamera == 'front' ? 'Front' : 'Back',
                onTap: _isConnecting
                    ? null
                    : () {
                        setState(() {
                          _selectedCamera =
                              _selectedCamera == 'front' ? 'back' : 'front';
                        });
                      },
              ),
              SizedBox(width: 10.w),

              // Start/Stop button
              Expanded(
                child: GestureDetector(
                  onTap: _isConnecting
                      ? null
                      : (_isStreaming ? _stopStream : _startStream),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    decoration: BoxDecoration(
                      gradient: _isStreaming
                          ? LinearGradient(colors: [
                              AppTheme.error,
                              AppTheme.error.withOpacity(0.7),
                            ])
                          : _isConnecting
                              ? LinearGradient(colors: [
                                  AppTheme.textSecondaryLight,
                                  AppTheme.textSecondaryLight.withOpacity(0.7),
                                ])
                              : AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: _isConnecting
                          ? []
                          : [
                              BoxShadow(
                                color: (_isStreaming
                                        ? AppTheme.error
                                        : AppTheme.primaryColor)
                                    .withOpacity(0.4),
                                offset: const Offset(0, 4),
                                blurRadius: 12,
                              ),
                            ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_isConnecting)
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white.withOpacity(0.7),
                            ),
                          )
                        else
                          Icon(
                            _isStreaming
                                ? Icons.stop_rounded
                                : Icons.videocam_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        SizedBox(width: 8.w),
                        Text(
                          _isConnecting
                              ? 'Connecting...'
                              : _isStreaming
                                  ? 'Stop Stream'
                                  : 'Start Live Stream',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Stream info
        if (_isStreaming || _streamStatus == 'ended')
          Container(
            margin: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
            padding: EdgeInsets.all(8.w),
            decoration: AppTheme.claySunken(radius: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isStreaming) ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: 6.w),
                  Text(
                    'REC  ${_formatDuration(_elapsedSeconds)}',
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.error,
                      fontFamily: 'monospace',
                    ),
                  ),
                ] else ...[
                  Icon(Icons.info_outline_rounded,
                      size: 14, color: AppTheme.textSecondaryLight),
                  SizedBox(width: 6.w),
                  Text(
                    'Stream ended after ${_formatDuration(_elapsedSeconds)}',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: AppTheme.textSecondaryLight,
                    ),
                  ),
                ],
              ],
            ),
          ),

        // Silent note
        Container(
          margin: EdgeInsets.fromLTRB(12.w, 0, 12.w, 8.h),
          padding: EdgeInsets.all(8.w),
          decoration: AppTheme.claySunken(radius: 10),
          child: Row(
            children: [
              Icon(Icons.visibility_off_rounded,
                  size: 14, color: AppTheme.info),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  'Silent — no notification on child device',
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: AppTheme.textSecondaryLight,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVideoPlaceholder() {
    return Container(
      color: const Color(0xFF1A1A2E),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _streamStatus == 'failed'
                  ? Icons.videocam_off_rounded
                  : Icons.videocam_rounded,
              size: 56,
              color: Colors.white.withOpacity(0.2),
            ),
            SizedBox(height: 12.h),
            Text(
              _streamStatus == 'failed'
                  ? 'Connection Failed'
                  : _streamStatus == 'ended'
                      ? 'Stream Ended'
                      : 'Tap Start to begin live stream',
              style: TextStyle(
                color: Colors.white.withOpacity(0.4),
                fontSize: 13.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCCTVOverlay() {
    if (!_isStreaming) return const SizedBox.shrink();
    return Positioned(
      top: 10,
      left: 10,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.6),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(width: 4.w),
            Text(
              'LIVE  •  ${_selectedCamera.toUpperCase()} CAM',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10.sp,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge() {
    Color color;
    String label;
    switch (_streamStatus) {
      case 'connecting':
        color = AppTheme.warning;
        label = 'CONNECTING';
        break;
      case 'streaming':
        color = AppTheme.success;
        label = 'LIVE';
        break;
      case 'failed':
        color = AppTheme.error;
        label = 'FAILED';
        break;
      case 'ended':
        color = AppTheme.textSecondaryLight;
        label = 'ENDED';
        break;
      default:
        return const SizedBox.shrink();
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10.sp,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        decoration: AppTheme.clayRaised(radius: 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: AppTheme.primaryColor),
            SizedBox(height: 2.h),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.sp,
                color: AppTheme.textSecondaryLight,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════
  // PHOTOS TAB
  // ═══════════════════════════════════════════

  Widget _buildPhotosTab() {
    return Column(
      children: [
        // Capture button
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
          child: GestureDetector(
            onTap: _isCapturing ? null : _capturePhoto,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: EdgeInsets.symmetric(vertical: 12.h),
              decoration: BoxDecoration(
                gradient: _isCapturing
                    ? LinearGradient(colors: [
                        AppTheme.textSecondaryLight,
                        AppTheme.textSecondaryLight.withOpacity(0.7),
                      ])
                    : AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(14),
                boxShadow: _isCapturing
                    ? []
                    : [
                        BoxShadow(
                          color: AppTheme.primaryColor.withOpacity(0.4),
                          offset: const Offset(0, 4),
                          blurRadius: 12,
                        ),
                      ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_isCapturing)
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white.withOpacity(0.7),
                      ),
                    )
                  else
                    const Icon(Icons.camera_alt_rounded,
                        color: Colors.white, size: 22),
                  SizedBox(width: 8.w),
                  Text(
                    _isCapturing ? 'Capturing...' : 'Capture Silent Photo',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.sp,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Photo gallery
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _firebaseService.getLiveCameraPhotosStream(widget.deviceId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const ClayLoadingState();
              }

              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return const ClayEmptyState(
                  icon: Icons.no_photography_rounded,
                  title: 'No Photos Yet',
                  subtitle: 'Tap capture to take a silent photo',
                );
              }

              return GridView.builder(
                padding: EdgeInsets.all(10.w),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 8.w,
                  mainAxisSpacing: 8.h,
                  childAspectRatio: 0.75,
                ),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  return _buildPhotoCard(data);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPhotoCard(Map<String, dynamic> data) {
    final url = data['downloadUrl'] as String? ?? '';
    final camera = data['camera'] as String? ?? 'back';
    final capturedAt = (data['capturedAt'] as Timestamp?)?.toDate();

    return GestureDetector(
      onTap: () => _viewPhoto(url, camera, capturedAt),
      child: Container(
        decoration: AppTheme.clayRaised(radius: 14),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              url,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return Center(
                  child: CircularProgressIndicator(
                    value: progress.expectedTotalBytes != null
                        ? progress.cumulativeBytesLoaded /
                            progress.expectedTotalBytes!
                        : null,
                    color: AppTheme.primaryColor,
                    strokeWidth: 2,
                  ),
                );
              },
              errorBuilder: (_, __, ___) => Center(
                child: Icon(Icons.broken_image_rounded,
                    size: 28, color: AppTheme.textSecondaryLight),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.all(6.w),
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
                child: Row(
                  children: [
                    Icon(
                      camera == 'front'
                          ? Icons.camera_front_rounded
                          : Icons.camera_rear_rounded,
                      size: 12,
                      color: Colors.white70,
                    ),
                    SizedBox(width: 3.w),
                    Text(
                      camera == 'front' ? 'Front' : 'Back',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    if (capturedAt != null)
                      Text(
                        DateFormat('HH:mm').format(capturedAt),
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 10.sp,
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

  // ═══════════════════════════════════════════
  // WebRTC STREAM LOGIC
  // ═══════════════════════════════════════════

  Future<void> _startStream() async {
    setState(() {
      _isConnecting = true;
      _streamStatus = 'connecting';
      _elapsedSeconds = 0;
    });

    try {
      // Create peer connection
      _peerConnection = await createPeerConnection({
        'iceServers': _iceServers,
      });

      // Handle incoming remote stream (child's camera)
      _peerConnection!.onTrack = (RTCTrackEvent event) {
        if (event.streams.isNotEmpty) {
          setState(() {
            _remoteRenderer.srcObject = event.streams[0];
            _isStreaming = true;
            _isConnecting = false;
            _streamStatus = 'streaming';
          });
          _startElapsedTimer();
        }
      };

      // Handle ICE candidates
      _peerConnection!.onIceCandidate = (RTCIceCandidate candidate) {
        if (_sessionId != null) {
          _firebaseService.addParentIceCandidate(
            widget.deviceId,
            _sessionId!,
            {
              'candidate': candidate.candidate,
              'sdpMid': candidate.sdpMid,
              'sdpMLineIndex': candidate.sdpMLineIndex,
            },
          );
        }
      };

      _peerConnection!.onIceConnectionState = (state) {
        if (state == RTCIceConnectionState.RTCIceConnectionStateFailed) {
          _onStreamFailed();
        } else if (state ==
            RTCIceConnectionState.RTCIceConnectionStateDisconnected) {
          _stopStream();
        }
      };

      // Add a transceiver to receive video
      await _peerConnection!.addTransceiver(
        kind: RTCRtpMediaType.RTCRtpMediaTypeVideo,
        init: RTCRtpTransceiverInit(direction: TransceiverDirection.RecvOnly),
      );

      // Create SDP offer
      final offer = await _peerConnection!.createOffer();
      await _peerConnection!.setLocalDescription(offer);

      // Send offer to Firestore — child will pick it up
      _sessionId = await _firebaseService.createLiveVideoSession(
        widget.deviceId,
        offer.sdp!,
        _selectedCamera,
      );

      // Listen for child's SDP answer
      _sessionSub = _firebaseService
          .getLiveVideoSessionStream(widget.deviceId, _sessionId!)
          .listen((snapshot) async {
        final data = snapshot.data() as Map<String, dynamic>?;
        if (data == null) return;

        if (data['status'] == 'answer_ready' && data['sdpAnswer'] != null) {
          final answer = RTCSessionDescription(data['sdpAnswer'], 'answer');
          await _peerConnection?.setRemoteDescription(answer);
        } else if (data['status'] == 'ended' ||
            data['status'] == 'failed' ||
            data['status'] == 'rejected') {
          if (_isStreaming || _isConnecting) {
            _stopStream();
          }
        }
      });

      // Listen for child's ICE candidates
      _iceSub = _firebaseService
          .getChildIceCandidates(widget.deviceId, _sessionId!)
          .listen((snapshot) {
        for (final change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final data = change.doc.data() as Map<String, dynamic>?;
            if (data != null) {
              final candidate = RTCIceCandidate(
                data['candidate'],
                data['sdpMid'],
                data['sdpMLineIndex'],
              );
              _peerConnection?.addCandidate(candidate);
            }
          }
        }
      });

    } catch (e) {
      print('Stream start error: $e');
      _onStreamFailed();
    }
  }

  void _onStreamFailed() {
    if (mounted) {
      setState(() {
        _isConnecting = false;
        _isStreaming = false;
        _streamStatus = 'failed';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Failed to connect to camera'),
          backgroundColor: AppTheme.error,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  Future<void> _stopStream() async {
    _elapsedTimer?.cancel();
    _sessionSub?.cancel();
    _iceSub?.cancel();

    if (_peerConnection != null) {
      await _peerConnection!.close();
      _peerConnection = null;
    }

    _remoteRenderer.srcObject = null;

    // End session in Firestore
    if (_sessionId != null) {
      try {
        await _firebaseService.endLiveVideoSession(
            widget.deviceId, _sessionId!);
      } catch (_) {}
      _sessionId = null;
    }

    if (mounted) {
      setState(() {
        _isConnecting = false;
        _isStreaming = false;
        _streamStatus = _elapsedSeconds > 0 ? 'ended' : 'idle';
      });
    }
  }

  void _startElapsedTimer() {
    _elapsedTimer?.cancel();
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() => _elapsedSeconds++);
      }
    });
  }

  String _formatDuration(int seconds) {
    if (seconds < 0) seconds = 0;
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ═══════════════════════════════════════════
  // PHOTO CAPTURE + VIEW
  // ═══════════════════════════════════════════

  Future<void> _capturePhoto() async {
    setState(() => _isCapturing = true);
    try {
      await _firebaseService.sendLiveCameraCommand(
          widget.deviceId, _selectedCamera);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Capture sent! Photo will appear shortly.'),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } finally {
      if (mounted) {
        await Future.delayed(const Duration(seconds: 2));
        setState(() => _isCapturing = false);
      }
    }
  }

  void _viewPhoto(String url, String camera, DateTime? capturedAt) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(
              '${camera == 'front' ? 'Front' : 'Back'} Camera${capturedAt != null ? ' • ${DateFormat('MMM d, h:mm a').format(capturedAt)}' : ''}',
            ),
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
          ),
          backgroundColor: Colors.black,
          body: PhotoView(
            imageProvider: NetworkImage(url),
            minScale: PhotoViewComputedScale.contained,
            maxScale: PhotoViewComputedScale.covered * 2,
            backgroundDecoration: const BoxDecoration(color: Colors.black),
            loadingBuilder: (context, event) => const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}
