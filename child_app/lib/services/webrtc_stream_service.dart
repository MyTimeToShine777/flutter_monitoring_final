/*
 * WebRTC Stream Service — Child App
 * ==================================
 * Handles the child-side of live video streaming.
 * Listens for live video session requests from the parent,
 * opens the camera silently, and streams video via WebRTC.
 * Firestore is used as the signaling server for SDP/ICE exchange.
 */

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'config_service.dart';

class WebRTCStreamService {
  static WebRTCStreamService? _instance;
  static WebRTCStreamService get instance {
    _instance ??= WebRTCStreamService._();
    return _instance!;
  }

  WebRTCStreamService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  StreamSubscription? _sessionListener;
  StreamSubscription? _iceCandidateListener;

  String? _activeSessionId;
  String? _deviceId;
  bool _isStreaming = false;

  // STUN & TURN servers
  // STUN & TURN servers
  // STUN & TURN servers
  static List<Map<String, dynamic>> _iceServers = [
    {'urls': 'stun:stun.l.google.com:19302'},
    {'urls': 'stun:stun1.l.google.com:19302'},
  ];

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
             return;
           } else {
             print("Failed to fetch Metered credentials: ${response.statusCode}");
           }
       }
       
       // Fallback to manual config if API fails or not set
       if (ConfigService.turnUrl != null && ConfigService.turnUrl!.isNotEmpty) {
         _iceServers.add({
           'urls': ConfigService.turnUrl,
           'username': ConfigService.turnUsername,
           'credential': ConfigService.turnCredential,
         });
       }
       
       // Fallback to OpenRelay (Public)
       /* 
       _iceServers.addAll([ ... ]); // Keep OpenRelay as last resort if needed, 
       but for now we trust the API or Manual config.
       */
     } catch (e) {
       print("Error fetching ICE servers: $e");
     }
  }

  Future<Map<String, dynamic>> get _rtcConfig async {
    if (_iceServers.length <= 2) {
      await _fetchIceServers();
    }
    return {'iceServers': _iceServers};
  }

  bool get isStreaming => _isStreaming;

  Future<String?> _getDeviceId() async {
    if (_deviceId != null) return _deviceId;
    final prefs = await SharedPreferences.getInstance();
    _deviceId = prefs.getString('device_id');
    return _deviceId;
  }

  /// Start listening for live video session requests
  Future<void> startListening() async {
    final deviceId = await _getDeviceId();
    if (deviceId == null) return;

    _sessionListener?.cancel();
    _sessionListener = _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('liveVideoSessions')
        .where('status', isEqualTo: 'offer_ready')
        .snapshots()
        .listen((snapshot) {
      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data();
          if (data != null) {
            _handleSessionRequest(change.doc.id, data);
          }
        }
      }
    });
  }

  /// Handle an incoming session request from parent
  Future<void> _handleSessionRequest(
      String sessionId, Map<String, dynamic> data) async {
    if (_isStreaming) {
      // Already streaming, reject
      await _updateSessionStatus(sessionId, 'rejected',
          reason: 'Already streaming');
      return;
    }

    try {
      _activeSessionId = sessionId;
      _isStreaming = true;

      final camera = data['camera'] ?? 'back';
      final sdpOffer = data['sdpOffer'] as String?;
      if (sdpOffer == null) {
        await _updateSessionStatus(sessionId, 'failed',
            reason: 'No SDP offer');
        _isStreaming = false;
        return;
      }

      // Open camera silently
      await _openCamera(camera);

      // Create peer connection
      await _createPeerConnection();

      // Add local stream tracks to peer connection
      if (_localStream != null) {
        for (final track in _localStream!.getTracks()) {
          await _peerConnection!.addTrack(track, _localStream!);
        }
      }

      // Set remote description (parent's offer)
      final offerDesc = RTCSessionDescription(sdpOffer, 'offer');
      await _peerConnection!.setRemoteDescription(offerDesc);

      // Create answer
      final answer = await _peerConnection!.createAnswer();
      await _peerConnection!.setLocalDescription(answer);

      // Send answer back via Firestore
      final deviceId = await _getDeviceId();
      await _firestore
          .collection('devices')
          .doc(deviceId)
          .collection('liveVideoSessions')
          .doc(sessionId)
          .update({
        'sdpAnswer': answer.sdp,
        'status': 'answer_ready',
        'answeredAt': FieldValue.serverTimestamp(),
      });

      // Listen for parent's ICE candidates
      _listenForIceCandidates(sessionId, 'parentCandidates');

      // Listen for session end
      _listenForSessionEnd(sessionId);

      await _updateSessionStatus(sessionId, 'streaming');
    } catch (e) {
      print('WebRTC session error: $e');
      await _updateSessionStatus(sessionId, 'failed', reason: e.toString());
      await stopStreaming();
    }
  }

  /// Open camera silently using getUserMedia
  Future<void> _openCamera(String camera) async {
    final mediaConstraints = {
      'audio': false,
      'video': {
        'facingMode': camera == 'front' ? 'user' : 'environment',
        'width': {'ideal': 640},
        'height': {'ideal': 480},
        'frameRate': {'ideal': 15, 'max': 24},
      },
    };

    _localStream = await navigator.mediaDevices.getUserMedia(mediaConstraints);
  }

  /// Create WebRTC peer connection
  Future<void> _createPeerConnection() async {
    final config = await _rtcConfig;
    _peerConnection = await createPeerConnection(config);

    // Handle ICE candidates — send to parent via Firestore
    _peerConnection!.onIceCandidate = (RTCIceCandidate candidate) async {
      final deviceId = await _getDeviceId();
      if (deviceId == null || _activeSessionId == null) return;

      await _firestore
          .collection('devices')
          .doc(deviceId)
          .collection('liveVideoSessions')
          .doc(_activeSessionId)
          .collection('childCandidates')
          .add({
        'candidate': candidate.candidate,
        'sdpMid': candidate.sdpMid,
        'sdpMLineIndex': candidate.sdpMLineIndex,
        'timestamp': FieldValue.serverTimestamp(),
      });
    };

    _peerConnection!.onIceConnectionState = (state) {
      print('Child ICE state: $state');
      if (state == RTCIceConnectionState.RTCIceConnectionStateFailed ||
          state == RTCIceConnectionState.RTCIceConnectionStateDisconnected) {
        stopStreaming();
      }
    };
  }

  /// Listen for ICE candidates from parent
  void _listenForIceCandidates(String sessionId, String collection) async {
    final deviceId = await _getDeviceId();
    if (deviceId == null) return;

    _iceCandidateListener = _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('liveVideoSessions')
        .doc(sessionId)
        .collection(collection)
        .snapshots()
        .listen((snapshot) {
      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data();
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
  }

  /// Listen for session end signal from parent
  void _listenForSessionEnd(String sessionId) async {
    final deviceId = await _getDeviceId();
    if (deviceId == null) return;

    _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('liveVideoSessions')
        .doc(sessionId)
        .snapshots()
        .listen((snapshot) {
      final data = snapshot.data();
      if (data != null && data['status'] == 'ended') {
        stopStreaming();
      }
    });
  }

  /// Stop streaming and clean up all resources
  Future<void> stopStreaming() async {
    _iceCandidateListener?.cancel();
    _iceCandidateListener = null;

    // Close peer connection
    if (_peerConnection != null) {
      await _peerConnection!.close();
      _peerConnection = null;
    }

    // Stop camera
    if (_localStream != null) {
      for (final track in _localStream!.getTracks()) {
        await track.stop();
      }
      await _localStream!.dispose();
      _localStream = null;
    }

    // Update session status
    if (_activeSessionId != null) {
      await _updateSessionStatus(_activeSessionId!, 'ended');
      _activeSessionId = null;
    }

    _isStreaming = false;
  }

  /// Switch camera during active stream
  Future<void> switchCamera() async {
    if (_localStream == null) return;
    final videoTrack = _localStream!
        .getVideoTracks()
        .firstOrNull;
    if (videoTrack != null) {
      await Helper.switchCamera(videoTrack);
    }
  }

  Future<void> _updateSessionStatus(String sessionId, String status,
      {String? reason}) async {
    final deviceId = await _getDeviceId();
    if (deviceId == null) return;

    final update = <String, dynamic>{
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (reason != null) update['reason'] = reason;

    try {
      await _firestore
          .collection('devices')
          .doc(deviceId)
          .collection('liveVideoSessions')
          .doc(sessionId)
          .update(update);
    } catch (e) {
      print('Failed to update session status: $e');
    }
  }

  /// Clean up everything
  Future<void> dispose() async {
    _sessionListener?.cancel();
    _sessionListener = null;
    await stopStreaming();
  }
}
