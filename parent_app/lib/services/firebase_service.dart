/*
 * Firebase Service - Complete Implementation
 * ==========================================
 * Handles all Firebase operations for the parent app.
 */

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../models/models.dart';

class FirebaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  // ==================== AUTHENTICATION ====================

  User? getCurrentUser() => _auth.currentUser;

  Future<User> signInWithEmailAndPassword(String email, String password) async {
    final result = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return result.user!;
  }

  Future<User> registerWithEmailAndPassword(
    String email,
    String password,
    String name,
  ) async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await result.user!.updateDisplayName(name);
    await _firestore.collection('parents').doc(result.user!.uid).set({
      'name': name,
      'email': email,
      'createdAt': Timestamp.now(),
      'fcmToken': await _messaging.getToken(),
    });
    return result.user!;
  }

  Future<void> signOut() async => await _auth.signOut();

  // ==================== DEVICE PAIRING ====================

  Future<void> pairDevice(String deviceCode, String name) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    // Child app stores pairing codes as doc IDs in 'pairing_requests'
    final pairingDoc = await _firestore
        .collection('pairing_requests')
        .doc(deviceCode)
        .get();

    if (!pairingDoc.exists) {
      throw Exception('Invalid pairing code or device already paired');
    }

    final pairingData = pairingDoc.data() as Map<String, dynamic>;
    final status = pairingData['status'] as String?;

    if (status != 'waiting') {
      throw Exception('This pairing code has already been used');
    }

    // Check if the code has expired
    final expiresAt = pairingData['expires_at'] as Timestamp?;
    if (expiresAt != null && expiresAt.toDate().isBefore(DateTime.now())) {
      throw Exception('This pairing code has expired. Please generate a new one on the child device.');
    }

    final deviceId = pairingData['device_id'] as String;

    // Update the device document with parent info
    await _firestore.collection('devices').doc(deviceId).update({
      'parentId': user.uid,
      'name': name,
      'status': 'active',
      'pairedAt': Timestamp.now(),
    });

    // Mark the pairing request as completed so the child app picks it up
    await _firestore.collection('pairing_requests').doc(deviceCode).update({
      'status': 'completed',
      'parent_id': user.uid,
      'completed_at': FieldValue.serverTimestamp(),
    });

    // Add device to parent's children list
    await _firestore.collection('parents').doc(user.uid).set({
      'children': FieldValue.arrayUnion([deviceId]),
    }, SetOptions(merge: true));
  }

  Future<void> unpairDevice(String deviceId) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    await _firestore.collection('devices').doc(deviceId).update({
      'parentId': null,
      'status': 'unpaired',
      'unpairedAt': Timestamp.now(),
    });

    await _firestore.collection('parents').doc(user.uid).update({
      'children': FieldValue.arrayRemove([deviceId]),
    });
  }

  // ==================== REAL-TIME STREAMS ====================

  Stream<List<ChildDevice>> getChildrenStream(String parentId) {
    return _firestore
        .collection('devices')
        .where('parentId', isEqualTo: parentId)
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ChildDevice.fromFirestore(doc))
            .toList());
  }

  Stream<LocationData> getLocationStream(String deviceId) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .snapshots()
        .map((doc) {
      final data = doc.data() as Map<String, dynamic>?;
      if (data?['lastLocation'] != null) {
        return LocationData.fromMap(data!['lastLocation']);
      }
      throw Exception('No location data available');
    });
  }

  // ==================== LOCATION ====================

  Future<List<LocationData>> getLocationHistory(
    String deviceId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('locationHistory')
        .where('timestamp',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
        .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
        .orderBy('timestamp', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => LocationData.fromMap(doc.data()))
        .toList();
  }

  /// Live stream of 24h location history
  Stream<List<LocationData>> getLocationHistoryStream(String deviceId) {
    final cutoff = DateTime.now().subtract(const Duration(days: 1));
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('locationHistory')
        .where('timestamp',
            isGreaterThanOrEqualTo: Timestamp.fromDate(cutoff))
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => LocationData.fromMap(doc.data()))
            .toList());
  }

  // ==================== GEOFENCES ====================

  Future<void> addGeofence(String deviceId, Geofence geofence) async {
    await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('geofences')
        .add({
      ...geofence.toMap(),
      'deviceId': deviceId,
    });
  }

  Future<void> removeGeofence(String deviceId, String geofenceId) async {
    await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('geofences')
        .doc(geofenceId)
        .delete();
  }

  Future<List<Geofence>> getGeofences(String deviceId) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('geofences')
        .where('isActive', isEqualTo: true)
        .get();

    return snapshot.docs.map((doc) => Geofence.fromFirestore(doc)).toList();
  }

  Stream<List<Geofence>> getGeofencesStream(String deviceId) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('geofences')
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Geofence.fromFirestore(doc)).toList());
  }

  Future<void> deleteGeofence(String deviceId, String geofenceId) async {
    return removeGeofence(deviceId, geofenceId);
  }

  Stream<List<GeofenceEvent>> getGeofenceEventsStream(String deviceId) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('geofenceEvents')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => GeofenceEvent.fromFirestore(doc))
            .toList());
  }

  // ==================== SMS MESSAGES ====================

  Future<List<SmsThread>> getSmsThreads(String deviceId) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('smsThreads')
        .orderBy('lastMessageTime', descending: true)
        .get();

    return snapshot.docs.map((doc) => SmsThread.fromMap(doc.data())).toList();
  }

  Future<List<SmsMessage>> getSmsMessages(
      String deviceId, String threadId) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('smsMessages')
        .where('threadId', isEqualTo: threadId)
        .orderBy('date', descending: true)
        .get();

    return snapshot.docs.map((doc) => SmsMessage.fromFirestore(doc)).toList();
  }

  Stream<List<SmsMessage>> getSmsStream(String deviceId) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('smsMessages')
        .orderBy('date', descending: true)
        .limit(100)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => SmsMessage.fromFirestore(doc)).toList());
  }

  // ==================== CALL LOGS ====================

  Future<List<CallLogEntry>> getCallLogs(String deviceId,
      {int limit = 100}) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('callLogs')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs.map((doc) => CallLogEntry.fromFirestore(doc)).toList();
  }

  Stream<List<CallLogEntry>> getCallLogsStream(String deviceId) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('callLogs')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CallLogEntry.fromFirestore(doc))
            .toList());
  }

  // ==================== CONTACTS ====================

  Future<List<Contact>> getContacts(String deviceId) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('contacts')
        .orderBy('displayName')
        .get();

    return snapshot.docs
        .map((doc) => Contact.fromFirestore(doc))
        .where((c) => !c.isDeleted)
        .toList();
  }

  // ==================== MEDIA FILES ====================

  Future<List<MediaAlbum>> getMediaAlbums(String deviceId) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('mediaAlbums')
        .get();

    return snapshot.docs.map((doc) => MediaAlbum.fromMap(doc.data())).toList();
  }

  Future<List<MediaFile>> getMediaFiles(String deviceId, String albumId) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('mediaFiles')
        .where('albumName', isEqualTo: albumId)
        .where('isDeleted', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs.map((doc) => MediaFile.fromFirestore(doc)).toList();
  }

  // ==================== BROWSER HISTORY ====================

  Future<List<BrowserHistoryEntry>> getBrowserHistory(
    String deviceId, {
    int limit = 100,
  }) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('browserHistory')
        .orderBy('visitTime', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs
        .map((doc) => BrowserHistoryEntry.fromFirestore(doc))
        .toList();
  }

  Future<List<Bookmark>> getBookmarks(String deviceId) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('bookmarks')
        .get();

    return snapshot.docs.map((doc) => Bookmark.fromFirestore(doc)).toList();
  }

  // ==================== KEYSTROKE LOGS ====================

  Future<List<KeystrokeLog>> getKeystrokeLogs(String deviceId,
      {int limit = 100}) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('keystrokeLogs')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs.map((doc) => KeystrokeLog.fromFirestore(doc)).toList();
  }

  // ==================== KEYWORD ALERTS ====================

  Future<void> addKeywordAlert(String deviceId, KeywordAlert alert) async {
    await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('keywordAlerts')
        .add(alert.toMap());
  }

  Future<void> removeKeywordAlert(String deviceId, String alertId) async {
    await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('keywordAlerts')
        .doc(alertId)
        .delete();
  }

  Future<List<KeywordAlert>> getKeywordAlerts(String deviceId) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('keywordAlerts')
        .get();

    return snapshot.docs.map((doc) => KeywordAlert.fromFirestore(doc)).toList();
  }

  Stream<List<AlertTrigger>> getAlertTriggersStream(String deviceId) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('alertTriggers')
        .orderBy('triggeredAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AlertTrigger.fromFirestore(doc))
            .toList());
  }

  // ==================== SOCIAL MEDIA ====================

  Future<List<SocialMediaConversation>> getSocialConversations(
      String deviceId) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('socialConversations')
        .orderBy('lastMessageTime', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => SocialMediaConversation.fromMap(doc.data()))
        .toList();
  }

  Future<List<SocialMediaMessage>> getSocialMessages(
    String deviceId,
    String conversationId,
  ) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('socialMessages')
        .where('conversationId', isEqualTo: conversationId)
        .orderBy('timestamp', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => SocialMediaMessage.fromFirestore(doc))
        .toList();
  }

  // ==================== CALENDAR EVENTS ====================

  Future<List<CalendarEvent>> getCalendarEvents(String deviceId) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('calendarEvents')
        .where('isDeleted', isEqualTo: false)
        .orderBy('startTime', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => CalendarEvent.fromFirestore(doc))
        .toList();
  }

  // ==================== WIFI NETWORKS ====================

  Future<List<WiFiNetwork>> getWiFiNetworks(String deviceId) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('wifiNetworks')
        .orderBy('lastConnected', descending: true)
        .get();

    return snapshot.docs.map((doc) => WiFiNetwork.fromFirestore(doc)).toList();
  }

  // ==================== INSTALLED APPS ====================

  Future<List<InstalledApp>> getInstalledApps(String deviceId) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('installedApps')
        .orderBy('appName')
        .get();

    return snapshot.docs.map((doc) => InstalledApp.fromFirestore(doc)).toList();
  }

  // ==================== APP USAGE ====================

  Future<List<AppUsageData>> getAppUsage(String deviceId, DateTime date) async {
    final docId = '${date.year}-${date.month}-${date.day}';
    final doc = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('appUsage')
        .doc(docId)
        .get();

    if (!doc.exists) return [];

    final data = doc.data() as Map<String, dynamic>;
    final apps = data['apps'] as List<dynamic>?;

    if (apps == null) return [];

    return apps
        .map((e) => AppUsageData.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  // ==================== SCREEN TIME ====================

  Future<ScreenTimeStats?> getScreenTime(String deviceId, DateTime date) async {
    final docId = '${date.year}-${date.month}-${date.day}';
    final doc = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('screenTime')
        .doc(docId)
        .get();

    if (!doc.exists) return null;

    return ScreenTimeStats.fromMap(doc.data()!);
  }

  // ==================== SCREEN RECORDINGS ====================

  Future<List<ScreenRecording>> getScreenRecordings(String deviceId,
      {int limit = 50}) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('screenRecordings')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs
        .map((doc) => ScreenRecording.fromFirestore(doc))
        .toList();
  }

  // ==================== REMOTE COMMANDS ====================

  Future<void> sendRemoteCommand(String deviceId, RemoteCommand command) async {
    await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('commands')
        .add(command.toMap());
  }

  Stream<List<RemoteCommand>> getCommandsStream(String deviceId) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('commands')
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => RemoteCommand.fromFirestore(doc))
            .toList());
  }

  // ==================== REMOTE PHOTOS ====================

  Future<List<RemotePhoto>> getRemotePhotos(String deviceId,
      {int limit = 50}) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('remotePhotos')
        .orderBy('capturedAt', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs.map((doc) => RemotePhoto.fromFirestore(doc)).toList();
  }

  // ==================== AUDIO RECORDINGS ====================

  Future<List<AudioRecording>> getAudioRecordings(String deviceId,
      {int limit = 50}) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('audioRecordings')
        .orderBy('startedAt', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs
        .map((doc) => AudioRecording.fromFirestore(doc))
        .toList();
  }

  // ==================== EMAILS ====================

  Future<List<Email>> getEmails(String deviceId, {int limit = 50}) async {
    final snapshot = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('emails')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs.map((doc) => Email.fromFirestore(doc)).toList();
  }

  // ==================== DEVICE SETTINGS ====================

  Future<void> updateDeviceSettings(
    String deviceId,
    Map<String, dynamic> settings,
  ) async {
    await _firestore.collection('devices').doc(deviceId).update({
      'settings': settings,
    });
  }

  // ==================== BLOCKING ====================

  Future<void> blockApp(String deviceId, BlockedApp app) async {
    await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('blockedApps')
        .add(app.toMap());
  }

  Future<void> unblockApp(String deviceId, String blockId) async {
    await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('blockedApps')
        .doc(blockId)
        .update({'isActive': false});
  }

  Future<void> blockWebsite(String deviceId, BlockedWebsite website) async {
    await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('blockedWebsites')
        .add(website.toMap());
  }

  Future<void> unblockWebsite(String deviceId, String blockId) async {
    await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('blockedWebsites')
        .doc(blockId)
        .update({'isActive': false});
  }

  Future<void> blockWiFi(String deviceId, BlockedWiFiNetwork network) async {
    await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('blockedWiFi')
        .add(network.toMap());
  }

  Future<void> unblockWiFi(String deviceId, String blockId) async {
    await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('blockedWiFi')
        .doc(blockId)
        .update({'isActive': false});
  }

  // ===========================================================================
  // LIVE STREAM METHODS (Real-time updates for all monitoring screens)
  // ===========================================================================

  Stream<List<Contact>> getContactsStream(String deviceId) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('contacts')
        .orderBy('displayName')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Contact.fromFirestore(doc))
            .where((c) => !c.isDeleted)
            .toList());
  }

  Stream<List<InstalledApp>> getInstalledAppsStream(String deviceId) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('installedApps')
        .orderBy('appName')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => InstalledApp.fromFirestore(doc))
            .toList());
  }

  Stream<List<BrowserHistoryEntry>> getBrowserHistoryStream(
      String deviceId, {int limit = 100}) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('browserHistory')
        .orderBy('visitTime', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => BrowserHistoryEntry.fromFirestore(doc))
            .toList());
  }

  Stream<List<Bookmark>> getBookmarksStream(String deviceId) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('bookmarks')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Bookmark.fromFirestore(doc))
            .toList());
  }

  Stream<List<WiFiNetwork>> getWiFiNetworksStream(String deviceId) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('wifiNetworks')
        .orderBy('lastConnected', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => WiFiNetwork.fromFirestore(doc))
            .toList());
  }

  Stream<List<MediaFile>> getMediaFilesStream(String deviceId) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('mediaFiles')
        .orderBy('createdAt', descending: true)
        .limit(200)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MediaFile.fromFirestore(doc))
            .where((f) => !f.isDeleted)
            .toList());
  }

  Stream<List<KeystrokeLog>> getKeystrokeLogsStream(String deviceId,
      {int limit = 100}) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('keystrokeLogs')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => KeystrokeLog.fromFirestore(doc))
            .toList());
  }

  Stream<List<KeywordAlert>> getKeywordAlertsStream(String deviceId) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('keywordAlerts')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => KeywordAlert.fromFirestore(doc))
            .toList());
  }

  Stream<List<SocialMediaMessage>> getSocialMessagesStream(String deviceId) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('socialMessages')
        .orderBy('timestamp', descending: true)
        .limit(200)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => SocialMediaMessage.fromFirestore(doc))
            .toList());
  }

  Stream<List<CalendarEvent>> getCalendarEventsStream(String deviceId) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('calendarEvents')
        .orderBy('startTime', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CalendarEvent.fromFirestore(doc))
            .where((e) => !e.isDeleted)
            .toList());
  }

  Stream<List<Email>> getEmailsStream(String deviceId, {int limit = 50}) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('emails')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Email.fromFirestore(doc))
            .toList());
  }

  Stream<List<ScreenRecording>> getScreenRecordingsStream(String deviceId,
      {int limit = 50}) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('screenRecordings')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ScreenRecording.fromFirestore(doc))
            .toList());
  }

  Stream<List<RemotePhoto>> getRemotePhotosStream(String deviceId,
      {int limit = 50}) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('remotePhotos')
        .orderBy('capturedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => RemotePhoto.fromFirestore(doc))
            .toList());
  }

  Stream<List<AudioRecording>> getAudioRecordingsStream(String deviceId,
      {int limit = 50}) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('audioRecordings')
        .orderBy('startedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AudioRecording.fromFirestore(doc))
            .toList());
  }

  Stream<List<CallLogEntry>> getCallLogsStreamLive(String deviceId,
      {int limit = 100}) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('callLogs')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CallLogEntry.fromFirestore(doc))
            .toList());
  }

  Stream<Map<String, dynamic>?> getScreenTimeStream(
      String deviceId, DateTime date) {
    final docId = '${date.year}-${date.month}-${date.day}';
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('screenTime')
        .doc(docId)
        .snapshots()
        .map((doc) => doc.exists ? doc.data() : null);
  }

  // ===========================================================================
  // LIVE CAMERA
  // ===========================================================================

  Stream<QuerySnapshot> getLiveCameraPhotosStream(String deviceId,
      {int limit = 50}) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('liveCameraPhotos')
        .orderBy('capturedAt', descending: true)
        .limit(limit)
        .snapshots();
  }

  Future<void> sendLiveCameraCommand(String deviceId, String camera) async {
    await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('commands')
        .add({
      'type': 'live_camera',
      'camera': camera,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ===========================================================================
  // LIVE VIDEO STREAM (WebRTC)
  // ===========================================================================

  /// Create a live video session with an SDP offer
  Future<String> createLiveVideoSession(
      String deviceId, String sdpOffer, String camera) async {
    final doc = await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('liveVideoSessions')
        .add({
      'sdpOffer': sdpOffer,
      'camera': camera,
      'status': 'offer_ready',
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  /// Listen for session updates (SDP answer, status changes)
  Stream<DocumentSnapshot> getLiveVideoSessionStream(
      String deviceId, String sessionId) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('liveVideoSessions')
        .doc(sessionId)
        .snapshots();
  }

  /// Listen for child's ICE candidates
  Stream<QuerySnapshot> getChildIceCandidates(
      String deviceId, String sessionId) {
    return _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('liveVideoSessions')
        .doc(sessionId)
        .collection('childCandidates')
        .snapshots();
  }

  /// Add parent ICE candidate
  Future<void> addParentIceCandidate(
      String deviceId, String sessionId, Map<String, dynamic> candidate) async {
    await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('liveVideoSessions')
        .doc(sessionId)
        .collection('parentCandidates')
        .add({
      ...candidate,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  /// End a live video session
  Future<void> endLiveVideoSession(String deviceId, String sessionId) async {
    await _firestore
        .collection('devices')
        .doc(deviceId)
        .collection('liveVideoSessions')
        .doc(sessionId)
        .update({
      'status': 'ended',
      'endedAt': FieldValue.serverTimestamp(),
    });
  }
}

