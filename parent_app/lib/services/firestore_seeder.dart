/*
 * Firestore Collection Seeder
 * ===========================
 * Run this ONCE to create all required Firestore collections with sample docs.
 * 
 * Usage: Import and call FirestoreSeeder.seed() from your app (e.g. after login),
 *        then remove the call after seeding is complete.
 */

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreSeeder {
  static final _db = FirebaseFirestore.instance;

  /// Seeds all collections. Call once, then remove.
  static Future<void> seed() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      print('❌ No authenticated user. Log in first.');
      return;
    }

    print('🌱 Seeding Firestore collections...');

    try {
      // Check if already seeded to prevent duplicates
      final existingDevices = await _db
          .collection('devices')
          .where('userId', isEqualTo: user.uid)
          .limit(1)
          .get();

      if (existingDevices.docs.isNotEmpty) {
        print('⚠️ Data already seeded for this user. Skipping.');
        return;
      }

      // 1. Users collection
      await _seedUser(user.uid, user.email ?? 'test@safeguard.app');

      // 2. Sample device
      const sampleDeviceId = 'sample_device_001';
      await _seedDevice(user.uid, sampleDeviceId);

      // 3. All sub-collections under device
      await _seedSms(sampleDeviceId);
      await _seedCalls(sampleDeviceId);
      await _seedContacts(sampleDeviceId);
      await _seedLocationHistory(sampleDeviceId);
      await _seedGeofences(sampleDeviceId);
      await _seedGeofenceEvents(sampleDeviceId);
      await _seedMedia(sampleDeviceId);
      await _seedBrowserHistory(sampleDeviceId);
      await _seedInstalledApps(sampleDeviceId);
      await _seedKeystrokes(sampleDeviceId);
      await _seedKeywordAlerts(sampleDeviceId);
      await _seedSocialMessages(sampleDeviceId);
      await _seedCalendarEvents(sampleDeviceId);
      await _seedWifiNetworks(sampleDeviceId);
      await _seedScreenRecordings(sampleDeviceId);
      await _seedEmails(sampleDeviceId);
      await _seedCommands(sampleDeviceId);

      print('✅ All collections seeded successfully!');
    } catch (e) {
      print('❌ Seeding failed: $e');
    }
  }

  // ─── Users ────────────────────────────────────────────────

  static Future<void> _seedUser(String userId, String email) async {
    await _db.collection('users').doc(userId).set({
      'email': email,
      'displayName': 'SafeGuard Parent',
      'createdAt': FieldValue.serverTimestamp(),
    });
    print('  ✓ users');
  }

  // ─── Device ───────────────────────────────────────────────

  static Future<void> _seedDevice(String userId, String deviceId) async {
    // Under users/{uid}/devices
    await _db
        .collection('users')
        .doc(userId)
        .collection('devices')
        .doc(deviceId)
        .set({
      'deviceName': 'Sample Android Phone',
      'model': 'Samsung Galaxy S24',
      'androidVersion': '14',
      'isOnline': true,
      'lastSeen': FieldValue.serverTimestamp(),
      'batteryLevel': 85,
      'pairingCode': 'SG-1234',
    });

    // Top-level devices collection
    await _db.collection('devices').doc(deviceId).set({
      'deviceName': 'Sample Android Phone',
      'model': 'Samsung Galaxy S24',
      'userId': userId,
      'isOnline': true,
      'lastSeen': FieldValue.serverTimestamp(),
      'batteryLevel': 85,
    });
    print('  ✓ devices');
  }

  // ─── SMS ──────────────────────────────────────────────────

  static Future<void> _seedSms(String deviceId) async {
    final col = _db.collection('devices').doc(deviceId).collection('sms');
    await col.add({
      'address': '+1234567890',
      'body': 'Hey, how are you doing?',
      'date': Timestamp.now(),
      'type': 'received',
      'isRead': true,
      'threadId': 'thread_001',
    });
    await col.add({
      'address': '+1234567890',
      'body': 'I am good, thanks!',
      'date': Timestamp.now(),
      'type': 'sent',
      'isRead': true,
      'threadId': 'thread_001',
    });

    // SMS Threads
    final threads =
        _db.collection('devices').doc(deviceId).collection('smsThreads');
    await threads.add({
      'threadId': 'thread_001',
      'address': '+1234567890',
      'contactName': 'John Doe',
      'lastMessage': 'I am good, thanks!',
      'lastMessageTime': Timestamp.now(),
      'lastMessageDate': Timestamp.now(),
      'messageCount': 2,
      'unreadCount': 0,
    });
    print('  ✓ sms / smsThreads');
  }

  // ─── Calls ────────────────────────────────────────────────

  static Future<void> _seedCalls(String deviceId) async {
    final col = _db.collection('devices').doc(deviceId).collection('calls');
    await col.add({
      'number': '+1234567890',
      'name': 'John Doe',
      'type': 'incoming',
      'date': Timestamp.now(),
      'duration': 120,
    });
    await col.add({
      'number': '+0987654321',
      'name': 'Jane Smith',
      'type': 'outgoing',
      'date': Timestamp.now(),
      'duration': 45,
    });
    await col.add({
      'number': '+1122334455',
      'name': null,
      'type': 'missed',
      'date': Timestamp.now(),
      'duration': 0,
    });
    print('  ✓ calls');
  }

  // ─── Contacts ─────────────────────────────────────────────

  static Future<void> _seedContacts(String deviceId) async {
    final col = _db.collection('devices').doc(deviceId).collection('contacts');
    await col.add({
      'name': 'John Doe',
      'phones': ['+1234567890', '+1234567891'],
      'emails': ['john@example.com'],
      'photoUri': null,
    });
    await col.add({
      'name': 'Jane Smith',
      'phones': ['+0987654321'],
      'emails': ['jane@example.com'],
      'photoUri': null,
    });
    print('  ✓ contacts');
  }

  // ─── Location History ─────────────────────────────────────

  static Future<void> _seedLocationHistory(String deviceId) async {
    final col =
        _db.collection('devices').doc(deviceId).collection('locationHistory');
    await col.add({
      'latitude': 37.7749,
      'longitude': -122.4194,
      'accuracy': 15.0,
      'address': '123 Market Street, San Francisco, CA',
      'timestamp': Timestamp.now(),
    });
    print('  ✓ location_history');
  }

  // ─── Geofences ────────────────────────────────────────────

  static Future<void> _seedGeofences(String deviceId) async {
    final col = _db.collection('devices').doc(deviceId).collection('geofences');
    await col.add({
      'name': 'Home',
      'latitude': 37.7749,
      'longitude': -122.4194,
      'radius': 200.0,
      'type': 'safe',
      'isActive': true,
      'notifyOnEnter': true,
      'notifyOnExit': true,
      'createdAt': Timestamp.now(),
    });
    await col.add({
      'name': 'Restricted Area',
      'latitude': 37.7849,
      'longitude': -122.4094,
      'radius': 500.0,
      'type': 'restricted',
      'isActive': true,
      'notifyOnEnter': true,
      'notifyOnExit': false,
      'createdAt': Timestamp.now(),
    });
    print('  ✓ geofences');
  }

  // ─── Geofence Events ─────────────────────────────────────

  static Future<void> _seedGeofenceEvents(String deviceId) async {
    final col =
        _db.collection('devices').doc(deviceId).collection('geofenceEvents');
    await col.add({
      'geofenceId': 'sample_geofence_001',
      'geofenceName': 'Home',
      'eventType': 'enter',
      'eventLabel': 'Entered',
      'timestamp': Timestamp.now(),
    });
    print('  ✓ geofence_events');
  }

  // ─── Media ────────────────────────────────────────────────

  static Future<void> _seedMedia(String deviceId) async {
    final col = _db.collection('devices').doc(deviceId).collection('media');
    await col.add({
      'name': 'photo_001.jpg',
      'path': '/storage/emulated/0/DCIM/photo_001.jpg',
      'type': 'images',
      'mimeType': 'image/jpeg',
      'size': 2048576,
      'dateAdded': Timestamp.now(),
      'albumName': 'Camera',
      'thumbnailUrl': '',
      'fileUrl': '',
    });
    print('  ✓ media');
  }

  // ─── Browser History ──────────────────────────────────────

  static Future<void> _seedBrowserHistory(String deviceId) async {
    final col =
        _db.collection('devices').doc(deviceId).collection('browserHistory');
    await col.add({
      'title': 'Google Search',
      'url': 'https://www.google.com',
      'visitCount': 15,
      'lastVisited': Timestamp.now(),
      'isBookmark': false,
    });
    await col.add({
      'title': 'YouTube',
      'url': 'https://www.youtube.com',
      'visitCount': 8,
      'lastVisited': Timestamp.now(),
      'isBookmark': true,
    });
    print('  ✓ browser_history');
  }

  // ─── Installed Apps ───────────────────────────────────────

  static Future<void> _seedInstalledApps(String deviceId) async {
    final col =
        _db.collection('devices').doc(deviceId).collection('installedApps');
    await col.add({
      'packageName': 'com.whatsapp',
      'appName': 'WhatsApp',
      'versionName': '2.24.1.6',
      'isSystemApp': false,
      'isBlocked': false,
      'category': 'Social',
      'installedAt': Timestamp.now(),
    });
    await col.add({
      'packageName': 'com.instagram.android',
      'appName': 'Instagram',
      'versionName': '320.0.0',
      'isSystemApp': false,
      'isBlocked': false,
      'category': 'Social',
      'installedAt': Timestamp.now(),
    });
    print('  ✓ installed_apps');
  }

  // ─── Keystrokes ───────────────────────────────────────────

  static Future<void> _seedKeystrokes(String deviceId) async {
    final col =
        _db.collection('devices').doc(deviceId).collection('keystrokes');
    await col.add({
      'appPackage': 'com.whatsapp',
      'text': 'Hello, meeting at 5pm',
      'timestamp': Timestamp.now(),
    });
    print('  ✓ keystrokes');
  }

  // ─── Keyword Alerts ───────────────────────────────────────

  static Future<void> _seedKeywordAlerts(String deviceId) async {
    final col =
        _db.collection('devices').doc(deviceId).collection('keywordAlerts');
    await col.add({
      'keyword': 'drugs',
      'createdAt': Timestamp.now(),
    });
    await col.add({
      'keyword': 'meeting',
      'createdAt': Timestamp.now(),
    });
    print('  ✓ keyword_alerts');
  }

  // ─── Social Messages ─────────────────────────────────────

  static Future<void> _seedSocialMessages(String deviceId) async {
    final col =
        _db.collection('devices').doc(deviceId).collection('socialMessages');
    await col.add({
      'platform': 'WhatsApp',
      'contactName': 'John Doe',
      'message': 'See you tomorrow!',
      'timestamp': Timestamp.now(),
      'isOutgoing': false,
    });
    await col.add({
      'platform': 'Instagram',
      'contactName': 'Jane Smith',
      'message': 'Check this post out 🔥',
      'timestamp': Timestamp.now(),
      'isOutgoing': true,
    });
    print('  ✓ social_messages');
  }

  // ─── Calendar Events ─────────────────────────────────────

  static Future<void> _seedCalendarEvents(String deviceId) async {
    final col =
        _db.collection('devices').doc(deviceId).collection('calendarEvents');
    await col.add({
      'title': 'Team Meeting',
      'startTime':
          Timestamp.fromDate(DateTime.now().add(const Duration(hours: 2))),
      'endTime':
          Timestamp.fromDate(DateTime.now().add(const Duration(hours: 3))),
      'location': 'Conference Room A',
      'isAllDay': false,
    });
    await col.add({
      'title': 'Birthday Party',
      'startTime':
          Timestamp.fromDate(DateTime.now().add(const Duration(days: 3))),
      'endTime': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 3, hours: 5))),
      'location': 'Home',
      'isAllDay': true,
    });
    print('  ✓ calendar_events');
  }

  // ─── WiFi Networks ────────────────────────────────────────

  static Future<void> _seedWifiNetworks(String deviceId) async {
    final col =
        _db.collection('devices').doc(deviceId).collection('wifiNetworks');
    await col.add({
      'ssid': 'HomeNetwork_5G',
      'securityType': 'WPA2',
      'signalStrength': -45,
      'lastConnected': Timestamp.now(),
      'connectionCount': 142,
      'isSecure': true,
      'signalBars': '📶',
    });
    await col.add({
      'ssid': 'CoffeeShop_Free',
      'securityType': 'Open',
      'signalStrength': -72,
      'lastConnected':
          Timestamp.fromDate(DateTime.now().subtract(const Duration(days: 2))),
      'connectionCount': 3,
      'isSecure': false,
      'signalBars': '📶',
    });
    print('  ✓ wifi_networks');
  }

  // ─── Screen Recordings ────────────────────────────────────

  static Future<void> _seedScreenRecordings(String deviceId) async {
    final col =
        _db.collection('devices').doc(deviceId).collection('screenRecordings');
    await col.add({
      'fileUrl': '',
      'thumbnailUrl': '',
      'appName': 'WhatsApp',
      'timestamp': Timestamp.now(),
      'duration': 30,
      'type': 'screenshot',
      'formattedDuration': '',
    });
    await col.add({
      'fileUrl': '',
      'thumbnailUrl': '',
      'appName': 'Instagram',
      'timestamp': Timestamp.now(),
      'duration': 120,
      'type': 'recording',
      'formattedDuration': '2:00',
    });
    print('  ✓ screen_recordings');
  }

  // ─── Emails ───────────────────────────────────────────────

  static Future<void> _seedEmails(String deviceId) async {
    final col = _db.collection('devices').doc(deviceId).collection('emails');
    await col.add({
      'from': 'boss@company.com',
      'to': ['user@gmail.com'],
      'subject': 'Project Update Required',
      'body': 'Please send the latest project status by EOD.',
      'account': 'Gmail',
      'timestamp': Timestamp.now(),
      'isRead': false,
      'attachments': [
        {
          'fileName': 'report.pdf',
          'fileUrl': '',
          'mimeType': 'application/pdf',
          'fileSize': 102400
        }
      ],
    });
    await col.add({
      'from': 'newsletter@service.com',
      'to': ['user@outlook.com'],
      'subject': 'Weekly Digest',
      'body': 'Here is your weekly summary of activities.',
      'account': 'Outlook',
      'timestamp': Timestamp.now(),
      'isRead': true,
      'attachments': [],
    });
    print('  ✓ emails');
  }

  // ─── Commands ─────────────────────────────────────────────

  static Future<void> _seedCommands(String deviceId) async {
    final col = _db.collection('devices').doc(deviceId).collection('commands');
    await col.add({
      'type': 'updateLocation',
      'data': {},
      'status': 'completed',
      'createdAt': Timestamp.now(),
      'completedAt': Timestamp.now(),
    });
    await col.add({
      'type': 'takePhoto',
      'data': {'camera': 'front'},
      'status': 'pending',
      'createdAt': Timestamp.now(),
      'completedAt': null,
    });
    print('  ✓ commands');
  }
}
