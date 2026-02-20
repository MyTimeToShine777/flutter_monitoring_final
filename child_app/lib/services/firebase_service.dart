/*
 * Firebase Service - Child App (Comprehensive)
 * =============================================
 * Handles ALL Firebase operations for the child device
 * including SMS, Calls, Contacts, Apps, Browser, WiFi,
 * Media, Keystrokes, Social Media, Location, Battery.
 */

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? _deviceId;

  /// Get or load the device ID from SharedPreferences
  Future<String?> _getDeviceId() async {
    if (_deviceId != null) return _deviceId;
    final prefs = await SharedPreferences.getInstance();
    _deviceId = prefs.getString('device_id');
    return _deviceId;
  }

  /// Helper to get device doc reference
  Future<DocumentReference?> _deviceDoc() async {
    final deviceId = await _getDeviceId();
    if (deviceId == null) return null;
    return _firestore.collection('devices').doc(deviceId);
  }

  // ═══════════════════════════════════════════
  // STATUS & REGISTRATION
  // ═══════════════════════════════════════════

  /// Generates a new unique ID for a device document
  String getNewDeviceId() {
    return _firestore.collection('devices').doc().id;
  }

  Future<void> updateOnlineStatus(bool isOnline) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      await doc.set({
        'isOnline': isOnline,
        'lastSeen': FieldValue.serverTimestamp(),
        'status': isOnline ? 'active' : 'offline',
      }, SetOptions(merge: true));
    } catch (e) {
      print('Failed to update online status: $e');
    }
  }

  Future<void> registerDevice({
    required String deviceId,
    required String deviceName,
    required String deviceModel,
    String? pairingCode,
  }) async {
    try {
      await _firestore.collection('devices').doc(deviceId).set({
        'name': deviceName,
        'deviceModel': deviceModel,
        'androidVersion': 'Unknown',
        'status': 'waiting',
        'pairingCode': pairingCode,
        'isOnline': true,
        'createdAt': FieldValue.serverTimestamp(),
        'lastSeen': FieldValue.serverTimestamp(),
      });
      _deviceId = deviceId;
    } catch (e) {
      print('Failed to register device: $e');
      rethrow; // Added rethrow to catch errors in Bloc
    }
  }

  // ═══════════════════════════════════════════
  // LOCATION
  // ═══════════════════════════════════════════

  Future<void> updateLocation({
    required double latitude,
    required double longitude,
    required double accuracy,
    double? altitude,
    double? speed,
    String? address,
  }) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      final locationData = {
        'latitude': latitude,
        'longitude': longitude,
        'accuracy': accuracy,
        'altitude': altitude,
        'speed': speed,
        'address': address,
        'timestamp': FieldValue.serverTimestamp(),
      };
      await doc.set({
        'lastLocation': locationData,
        'lastSeen': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await doc.collection('locationHistory').add(locationData);
    } catch (e) {
      print('Failed to update location: $e');
    }
  }

  // ═══════════════════════════════════════════
  // BATTERY
  // ═══════════════════════════════════════════

  Future<void> updateBatteryStatus(int level, bool isCharging) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      await doc.set({
        'batteryStatus': {
          'level': level,
          'isCharging': isCharging,
          'timestamp': FieldValue.serverTimestamp(),
        },
        'lastSeen': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      print('Failed to update battery status: $e');
    }
  }

  // ═══════════════════════════════════════════
  // SMS MESSAGES
  // ═══════════════════════════════════════════

  Future<void> syncSmsMessages(List<Map<String, dynamic>> messages) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      final batch = _firestore.batch();
      final collection = doc.collection('smsMessages');

      for (final msg in messages) {
        final docId = 'sms_${msg['date'] ?? DateTime.now().millisecondsSinceEpoch}';
        final docRef = collection.doc(docId);
        batch.set(
            docRef,
            {
              'address': msg['address'] ?? 'Unknown',
              'sender': msg['address'] ?? 'Unknown',
              'recipient': msg['address'] ?? 'Unknown',
              'body': msg['body'] ?? '',
              'type': msg['type']?.toString() ?? 'received',
              'date': msg['date'] != null
                  ? Timestamp.fromMillisecondsSinceEpoch(
                      int.tryParse(msg['date'].toString()) ?? 0)
                  : FieldValue.serverTimestamp(),
              'timestamp': msg['date'] != null
                  ? Timestamp.fromMillisecondsSinceEpoch(
                      int.tryParse(msg['date'].toString()) ?? 0)
                  : FieldValue.serverTimestamp(),
              'isRead': msg['read'] == '1',
              'contactName': msg['address'] ?? 'Unknown',
              'threadId': msg['thread_id']?.toString() ?? msg['address'] ?? 'unknown',
              'deviceId': await _getDeviceId(),
            },
            SetOptions(merge: true));
      }

      await batch.commit();
      await doc.set({
        'lastSmsSync': FieldValue.serverTimestamp(),
        'smsCount': messages.length,
      }, SetOptions(merge: true));
    } catch (e) {
      print('Failed to sync SMS: $e');
    }
  }

  // ═══════════════════════════════════════════
  // CALL LOGS
  // ═══════════════════════════════════════════

  Future<void> syncCallLogs(List<Map<String, dynamic>> calls) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      final batch = _firestore.batch();
      final collection = doc.collection('callLogs');

      for (final call in calls) {
        final docRef = collection.doc(
            'call_${call['date'] ?? DateTime.now().millisecondsSinceEpoch}');
        // Kotlin returns type as string ('incoming', 'outgoing', 'missed', etc.)
        String callType = call['type']?.toString() ?? 'unknown';
        batch.set(
            docRef,
            {
              'number': call['number'] ?? 'Unknown',
              'contactName': call['name'] ?? call['number'] ?? 'Unknown',
              'type': callType,
              'duration':
                  int.tryParse(call['duration']?.toString() ?? '0') ?? 0,
              'timestamp': call['date'] != null
                  ? Timestamp.fromMillisecondsSinceEpoch(
                      int.tryParse(call['date'].toString()) ?? 0)
                  : FieldValue.serverTimestamp(),
              'deviceId': await _getDeviceId(),
            },
            SetOptions(merge: true));
      }

      await batch.commit();
      await doc.set({
        'lastCallSync': FieldValue.serverTimestamp(),
        'callLogCount': calls.length,
      }, SetOptions(merge: true));
    } catch (e) {
      print('Failed to sync call logs: $e');
    }
  }

  // ═══════════════════════════════════════════
  // CONTACTS
  // ═══════════════════════════════════════════

  Future<void> syncContacts(List<Map<String, dynamic>> contacts) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      final batch = _firestore.batch();
      final collection = doc.collection('contacts');
      // Align field names with parent app expectations

      for (final contact in contacts) {
        final name = contact['name']?.toString() ?? 'Unknown';
        final docRef = collection.doc('contact_${name.hashCode.abs()}');
        batch.set(
            docRef,
            {
              'name': name,
              'displayName': name,
              'phoneNumber': (contact['phones'] is List && (contact['phones'] as List).isNotEmpty)
                  ? (contact['phones'] as List).first.toString()
                  : (contact['phone']?.toString() ?? ''),
              'phones': contact['phones'] ?? [],
              'email': (contact['emails'] is List && (contact['emails'] as List).isNotEmpty)
                  ? (contact['emails'] as List).first.toString()
                  : (contact['email']?.toString() ?? ''),
              'emails': contact['emails'] ?? [],
              'isDeleted': false,
              'lastUpdated': FieldValue.serverTimestamp(),
              'deviceId': await _getDeviceId(),
            },
            SetOptions(merge: true));
      }

      await batch.commit();
      await doc.set({
        'lastContactSync': FieldValue.serverTimestamp(),
        'contactCount': contacts.length,
      }, SetOptions(merge: true));
    } catch (e) {
      print('Failed to sync contacts: $e');
    }
  }

  // ═══════════════════════════════════════════
  // INSTALLED APPS
  // ═══════════════════════════════════════════

  Future<void> syncInstalledApps(List<Map<String, dynamic>> apps) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      final batch = _firestore.batch();
      final collection = doc.collection('installedApps');

      for (final app in apps) {
        final packageName = app['packageName']?.toString() ?? '';
        if (packageName.isEmpty) continue;
        final docRef = collection.doc(packageName.replaceAll('.', '_'));
        batch.set(
            docRef,
            {
              'appName': app['appName'] ?? packageName,
              'packageName': packageName,
              'versionName': app['versionName'] ?? '',
              'isSystemApp': app['isSystemApp'] ?? false,
              'installedDate': (app['installedAt'] ?? app['firstInstallTime']) != null
                  ? Timestamp.fromMillisecondsSinceEpoch(
                      int.tryParse((app['installedAt'] ?? app['firstInstallTime']).toString()) ?? 0)
                  : null,
              'lastUpdated': FieldValue.serverTimestamp(),
              'deviceId': await _getDeviceId(),
            },
            SetOptions(merge: true));
      }

      await batch.commit();
      await doc.set({
        'lastAppSync': FieldValue.serverTimestamp(),
        'installedAppCount': apps.length,
      }, SetOptions(merge: true));
    } catch (e) {
      print('Failed to sync installed apps: $e');
    }
  }

  // ═══════════════════════════════════════════
  // BROWSER HISTORY
  // ═══════════════════════════════════════════

  Future<void> syncBrowserHistory(List<Map<String, dynamic>> history) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      final batch = _firestore.batch();
      final collection = doc.collection('browserHistory');

      for (final entry in history) {
        final url = entry['url']?.toString() ?? '';
        final docRef = collection.doc('bh_${url.hashCode.abs()}');
        batch.set(
            docRef,
            {
              'url': url,
              'title': entry['title'] ?? '',
              'visitCount': entry['visits'] ?? 1,
              'visitTime': entry['date'] != null
                  ? Timestamp.fromMillisecondsSinceEpoch(
                      int.tryParse(entry['date'].toString()) ?? 0)
                  : FieldValue.serverTimestamp(),
              'lastVisited': entry['date'] != null
                  ? Timestamp.fromMillisecondsSinceEpoch(
                      int.tryParse(entry['date'].toString()) ?? 0)
                  : FieldValue.serverTimestamp(),
              'browser': entry['browser'] ?? 'Chrome',
              'deviceId': await _getDeviceId(),
            },
            SetOptions(merge: true));
      }

      await batch.commit();
      await doc.set({
        'lastBrowserSync': FieldValue.serverTimestamp(),
        'browserHistoryCount': history.length,
      }, SetOptions(merge: true));
    } catch (e) {
      print('Failed to sync browser history: $e');
    }
  }

  // ═══════════════════════════════════════════
  // WIFI NETWORKS
  // ═══════════════════════════════════════════

  Future<void> syncWifiInfo(Map<String, dynamic> wifiData) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      await doc.set({
        'wifiInfo': {
          ...wifiData,
          'timestamp': FieldValue.serverTimestamp(),
        },
        'lastSeen': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Also add to WiFi history
      final ssid = wifiData['ssid']?.toString() ?? 'Unknown';
      if (ssid.isNotEmpty && ssid != '<unknown ssid>') {
        await doc
            .collection('wifiNetworks')
            .doc('wifi_${ssid.hashCode.abs()}')
            .set({
          'ssid': ssid,
          'bssid': wifiData['bssid'] ?? '',
          'signalStrength': wifiData['rssi'] ?? 0,
          'frequency': wifiData['frequency'] ?? 0,
          'ipAddress': wifiData['ipAddress'] ?? '',
          'lastConnected': FieldValue.serverTimestamp(),
          'deviceId': await _getDeviceId(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      print('Failed to sync WiFi info: $e');
    }
  }

  // ═══════════════════════════════════════════
  // MEDIA FILES
  // ═══════════════════════════════════════════

  Future<void> syncMediaFiles(List<Map<String, dynamic>> mediaFiles) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    final deviceId = await _getDeviceId();
    if (deviceId == null) return;

    try {
      final storage = FirebaseStorage.instance;
      final collection = doc.collection('mediaFiles');

      // Limit to most recent 50 files to avoid excessive uploads
      final recentMedia = mediaFiles.take(50).toList();

      for (final media in recentMedia) {
        final path = media['path']?.toString() ?? media['data']?.toString() ?? '';
        if (path.isEmpty) continue;

        final docId = 'media_${path.hashCode.abs()}';
        final docRef = collection.doc(docId);

        // Check if already uploaded
        final existing = await docRef.get();
        if (existing.exists && existing.data()?['downloadUrl'] != null) {
          continue; // Already uploaded
        }

        final file = File(path);
        if (!await file.exists()) continue;

        final mimeType = media['mimeType']?.toString() ?? '';
        final mediaType = _getMediaType(mimeType);
        String? downloadUrl;

        try {
          // Upload to Firebase Storage
          final fileName = path.split('/').last;
          final storagePath = 'media/$deviceId/$mediaType/$fileName';
          final ref = storage.ref().child(storagePath);

          // Only upload files under 50MB
          final fileSize = await file.length();
          if (fileSize > 50 * 1024 * 1024) continue;

          await ref.putFile(file);
          downloadUrl = await ref.getDownloadURL();
        } catch (e) {
          print('Failed to upload media file: $e');
          // Still save metadata even if upload fails
        }

        await docRef.set(
          {
            'fileName': media['name'] ?? media['displayName'] ?? '',
            'filePath': path,
            'mimeType': mimeType,
            'size': int.tryParse(media['size']?.toString() ?? '0') ?? 0,
            'createdAt': media['dateAdded'] != null
                ? Timestamp.fromMillisecondsSinceEpoch(
                    int.tryParse(media['dateAdded'].toString()) ?? 0)
                : FieldValue.serverTimestamp(),
            'dateAdded': media['dateAdded'] != null
                ? Timestamp.fromMillisecondsSinceEpoch(
                    int.tryParse(media['dateAdded'].toString()) ?? 0)
                : null,
            'type': mediaType,
            'albumName': media['bucket_display_name'] ?? media['relativePath']?.toString().split('/').first ?? 'Default',
            'isDeleted': false,
            'deviceId': deviceId,
            if (downloadUrl != null) 'downloadUrl': downloadUrl,
          },
          SetOptions(merge: true),
        );
      }

      await doc.set({
        'lastMediaSync': FieldValue.serverTimestamp(),
        'mediaFileCount': mediaFiles.length,
      }, SetOptions(merge: true));
    } catch (e) {
      print('Failed to sync media files: $e');
    }
  }

  String _getMediaType(String mimeType) {
    if (mimeType.startsWith('image/')) return 'photo';
    if (mimeType.startsWith('video/')) return 'video';
    if (mimeType.startsWith('audio/')) return 'audio';
    return 'document';
  }

  // ═══════════════════════════════════════════
  // DEVICE INFO
  // ═══════════════════════════════════════════

  Future<void> syncDeviceInfo(Map<String, dynamic> info) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      await doc.set({
        'deviceInfo': {
          ...info,
          'lastUpdated': FieldValue.serverTimestamp(),
        },
        'deviceModel': info['model'] ?? 'Unknown',
        'androidVersion': info['version'] ?? 'Unknown',
        'lastSeen': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      print('Failed to sync device info: $e');
    }
  }

  // ═══════════════════════════════════════════
  // APP USAGE (from plugin)
  // ═══════════════════════════════════════════

  Future<void> updateAppUsage(List<Map<String, dynamic>> appUsage) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      await doc.set({
        'appUsage': appUsage,
        'lastSeen': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Also save individual app usage records
      final batch = _firestore.batch();
      final collection = doc.collection('appUsage');
      for (final app in appUsage) {
        final pkg = app['packageName']?.toString() ?? '';
        if (pkg.isEmpty) continue;
        final docRef = collection.doc(pkg.replaceAll('.', '_'));
        batch.set(
            docRef,
            {
              ...app,
              'lastUpdated': FieldValue.serverTimestamp(),
              'deviceId': await _getDeviceId(),
            },
            SetOptions(merge: true));
      }
      await batch.commit();
    } catch (e) {
      print('Failed to update app usage: $e');
    }
  }

  // ═══════════════════════════════════════════
  // SCREEN TIME
  // ═══════════════════════════════════════════

  Future<void> updateScreenTime(int totalMinutes) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      await doc.set({
        'screenTime': {
          'totalMinutesToday': totalMinutes,
          'date': FieldValue.serverTimestamp(),
        },
        'lastSeen': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      print('Failed to update screen time: $e');
    }
  }

  // ═══════════════════════════════════════════
  // LEGACY COMPAT (used by old code paths)
  // ═══════════════════════════════════════════

  Future<void> logSms({
    required String phoneNumber,
    required String message,
    required String type,
    required DateTime timestamp,
  }) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      await doc.collection('smsMessages').add({
        'sender': phoneNumber,
        'address': phoneNumber,
        'body': message,
        'type': type,
        'date': Timestamp.fromDate(timestamp),
        'timestamp': Timestamp.fromDate(timestamp),
        'deviceId': await _getDeviceId(),
      });
    } catch (e) {
      print('Failed to log SMS: $e');
    }
  }

  Future<void> logCall({
    required String phoneNumber,
    required String type,
    required int duration,
    required DateTime timestamp,
  }) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      await doc.collection('callLogs').add({
        'number': phoneNumber,
        'type': type,
        'duration': duration,
        'timestamp': Timestamp.fromDate(timestamp),
        'deviceId': await _getDeviceId(),
      });
    } catch (e) {
      print('Failed to log call: $e');
    }
  }

  // ═══════════════════════════════════════════
  // REMOTE COMMANDS (Listen from parent)
  // ═══════════════════════════════════════════

  Stream<QuerySnapshot>? listenForCommands() {
    final deviceId = _deviceId;
    if (deviceId == null) return null;
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('commands')
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  Future<void> updateCommandStatus(String commandId, String status, {Map<String, dynamic>? result}) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      await doc.collection('commands').doc(commandId).update({
        'status': status,
        'executedAt': FieldValue.serverTimestamp(),
        if (result != null) 'result': result,
      });
    } catch (e) {
      print('Failed to update command status: $e');
    }
  }

  // ═══════════════════════════════════════════
  // KEYSTROKE LOGGING
  // ═══════════════════════════════════════════

  Future<void> logKeystroke({
    required String appName,
    required String packageName,
    required String text,
  }) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      await doc.collection('keystrokeLogs').add({
        'appName': appName,
        'packageName': packageName,
        'text': text,
        'timestamp': FieldValue.serverTimestamp(),
        'deviceId': await _getDeviceId(),
      });
    } catch (e) {
      print('Failed to log keystroke: $e');
    }
  }

  // ═══════════════════════════════════════════
  // SCREEN RECORDINGS
  // ═══════════════════════════════════════════

  Future<void> syncScreenRecording({
    required String filePath,
    required String type, // 'screenshot' or 'recording'
    String? downloadUrl,
  }) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      await doc.collection('screenRecordings').add({
        'filePath': filePath,
        'type': type,
        'timestamp': FieldValue.serverTimestamp(),
        'downloadUrl': downloadUrl,
        'deviceId': await _getDeviceId(),
      });
    } catch (e) {
      print('Failed to sync screen recording: $e');
    }
  }

  // ═══════════════════════════════════════════
  // SCREEN TIME (to subcollection)
  // ═══════════════════════════════════════════

  Future<void> syncScreenTimeDaily(int totalMinutes) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      final now = DateTime.now();
      final docId = '${now.year}-${now.month}-${now.day}';
      await doc.collection('screenTime').doc(docId).set({
        'totalMinutes': totalMinutes,
        'date': Timestamp.fromDate(DateTime(now.year, now.month, now.day)),
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      print('Failed to sync screen time: $e');
    }
  }

  // ═══════════════════════════════════════════
  // REMOTE PHOTOS / AUDIO (upload results)
  // ═══════════════════════════════════════════

  // ═══════════════════════════════════════════
  // REMOTE PHOTOS / AUDIO / FILES (Upload Helpers)
  // ═══════════════════════════════════════════

  Future<String?> uploadPhoto(File file, String folder) async {
    try {
      final deviceId = await _getDeviceId();
      if (deviceId == null) return null;
      
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final storagePath = 'media/$deviceId/$folder/$fileName';
      final ref = FirebaseStorage.instance.ref().child(storagePath);
      
      await ref.putFile(file);
      return await ref.getDownloadURL();
    } catch (e) {
      print('Failed to upload photo: $e');
      return null;
    }
  }

  Future<String?> uploadAudio(File file, String folder) async {
    try {
      final deviceId = await _getDeviceId();
      if (deviceId == null) return null;
      
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.m4a';
      final storagePath = 'media/$deviceId/$folder/$fileName';
      final ref = FirebaseStorage.instance.ref().child(storagePath);
      
      await ref.putFile(file);
      return await ref.getDownloadURL();
    } catch (e) {
      print('Failed to upload audio: $e');
      return null;
    }
  }
  
  Future<void> saveLiveCameraPhoto({
    required String downloadUrl,
    required String camera,
  }) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      await doc.collection('liveCameraPhotos').add({
        'downloadUrl': downloadUrl,
        'camera': camera,
        'capturedAt': FieldValue.serverTimestamp(),
        'deviceId': await _getDeviceId(),
      });
    } catch (e) {
      print('Failed to save live camera photo: $e');
    }
  }

  Future<void> saveRemotePhoto({
    required String downloadUrl,
    required String camera, // 'front' or 'back'
  }) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      await doc.collection('remotePhotos').add({
        'downloadUrl': downloadUrl,
        'camera': camera,
        'capturedAt': FieldValue.serverTimestamp(),
        'deviceId': await _getDeviceId(),
      });
    } catch (e) {
      print('Failed to save remote photo: $e');
    }
  }

  Future<void> saveAudioRecording({
    required String downloadUrl,
    required int durationSeconds,
  }) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      await doc.collection('audioRecordings').add({
        'downloadUrl': downloadUrl,
        'duration': durationSeconds,
        'startedAt': FieldValue.serverTimestamp(),
        'status': 'completed',
        'deviceId': await _getDeviceId(),
      });
    } catch (e) {
      print('Failed to save audio recording: $e');
    }
  }

  // ═══════════════════════════════════════════
  // CALENDAR EVENTS SYNC
  // ═══════════════════════════════════════════

  Future<void> syncCalendarEvents(List<Map<String, dynamic>> events) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      final batch = _firestore.batch();
      for (var event in events) {
        final eventId = event['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString();
        final ref = doc.collection('calendarEvents').doc(eventId);
        batch.set(ref, {
          'title': event['title'] ?? 'Untitled',
          'description': event['description'] ?? '',
          'location': event['location'],
          'startTime': event['startTime'] is int
              ? Timestamp.fromMillisecondsSinceEpoch(event['startTime'])
              : (event['startTime'] is DateTime
                  ? Timestamp.fromDate(event['startTime'])
                  : FieldValue.serverTimestamp()),
          'endTime': event['endTime'] is int
              ? Timestamp.fromMillisecondsSinceEpoch(event['endTime'])
              : (event['endTime'] is DateTime
                  ? Timestamp.fromDate(event['endTime'])
                  : FieldValue.serverTimestamp()),
          'isAllDay': event['isAllDay'] ?? false,
          'calendarName': event['calendarName'] ?? 'Default',
          'isDeleted': event['isDeleted'] ?? false,
          'lastSynced': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      await batch.commit();
      print('Synced ${events.length} calendar events');
    } catch (e) {
      print('Failed to sync calendar events: $e');
    }
  }

  // ═══════════════════════════════════════════
  // BOOKMARKS SYNC
  // ═══════════════════════════════════════════

  Future<void> syncBookmarks(List<Map<String, dynamic>> bookmarks) async {
    final doc = await _deviceDoc();
    if (doc == null) return;
    try {
      final batch = _firestore.batch();
      for (var bookmark in bookmarks) {
        final bookmarkId = bookmark['url'].hashCode.toString();
        final ref = doc.collection('bookmarks').doc(bookmarkId);
        batch.set(ref, {
          'title': bookmark['title'] ?? '',
          'url': bookmark['url'] ?? '',
          'folder': bookmark['folder'] ?? '',
          'addedAt': bookmark['dateAdded'] is int
              ? Timestamp.fromMillisecondsSinceEpoch(bookmark['dateAdded'])
              : (bookmark['addedAt'] is DateTime
                  ? Timestamp.fromDate(bookmark['addedAt'])
                  : FieldValue.serverTimestamp()),
          'lastSynced': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      await batch.commit();
      print('Synced ${bookmarks.length} bookmarks');
    } catch (e) {
      print('Failed to sync bookmarks: $e');
    }
  }

}

