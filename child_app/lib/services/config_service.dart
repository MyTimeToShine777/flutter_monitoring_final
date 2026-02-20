import 'package:shared_preferences/shared_preferences.dart';

class ConfigService {
  static const String _keyFirebaseApiKey = 'firebase_api_key';
  static const String _keyFirebaseAppId = 'firebase_app_id';
  static const String _keyFirebaseMessagingSenderId = 'firebase_messaging_sender_id';
  static const String _keyFirebaseProjectId = 'firebase_project_id';
  static const String _keyFirebaseStorageBucket = 'firebase_storage_bucket';
  
  static const String _keyTurnUrl = 'turn_url';
  static const String _keyTurnUsername = 'turn_username';
  static const String _keyTurnCredential = 'turn_credential';
  static const String _keyMeteredApiKey = 'metered_api_key';
  
  static const String _keyIsConfigured = 'is_configured';

  // Firebase Config
  static String? firebaseApiKey;
  static String? firebaseAppId;
  static String? firebaseMessagingSenderId;
  static String? firebaseProjectId;
  static String? firebaseStorageBucket;

  // TURN Config
  static String? turnUrl;
  static String? turnUsername;
  static String? turnCredential;
  static String? meteredApiKey;

  static bool isConfigured = false;

  static Future<void> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    
    try {
      // Try to load from "FlutterSharedPreferences" specifically if needed, 
      // but standard getInstance usually works for same app.
      // Note: If Parent and Child are sending config properly, this is fine.
      // For now, Child App manages its own config via SETUP too.
      
      firebaseApiKey = prefs.getString(_keyFirebaseApiKey);
      firebaseAppId = prefs.getString(_keyFirebaseAppId);
      firebaseMessagingSenderId = prefs.getString(_keyFirebaseMessagingSenderId);
      firebaseProjectId = prefs.getString(_keyFirebaseProjectId);
      firebaseStorageBucket = prefs.getString(_keyFirebaseStorageBucket);
      
      turnUrl = prefs.getString(_keyTurnUrl);
      turnUsername = prefs.getString(_keyTurnUsername);
      turnCredential = prefs.getString(_keyTurnCredential);
      meteredApiKey = prefs.getString(_keyMeteredApiKey);
      
      isConfigured = prefs.getBool(_keyIsConfigured) ?? false;
    } catch (e) {
      print("Error loading config: $e");
    }
  }

  static Future<void> saveConfig({
    required String apiKey,
    required String appId,
    required String messagingSenderId,
    required String projectId,
    required String storageBucket,
    required String tUrl,
    required String tUsername,
    required String tCredential,
    required String apiKeyMetered,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    
    await prefs.setString(_keyFirebaseApiKey, apiKey);
    await prefs.setString(_keyFirebaseAppId, appId);
    await prefs.setString(_keyFirebaseMessagingSenderId, messagingSenderId);
    await prefs.setString(_keyFirebaseProjectId, projectId);
    await prefs.setString(_keyFirebaseStorageBucket, storageBucket);
    
    await prefs.setString(_keyTurnUrl, tUrl);
    await prefs.setString(_keyTurnUsername, tUsername);
    await prefs.setString(_keyTurnCredential, tCredential);
    await prefs.setString(_keyMeteredApiKey, apiKeyMetered);
    
    await prefs.setBool(_keyIsConfigured, true);
    
    // Update memory
    firebaseApiKey = apiKey;
    firebaseAppId = appId;
    firebaseMessagingSenderId = messagingSenderId;
    firebaseProjectId = projectId;
    firebaseStorageBucket = storageBucket;
    turnUrl = tUrl;
    turnUsername = tUsername;
    turnCredential = tCredential;
    meteredApiKey = apiKeyMetered;
    isConfigured = true;
  }
  static Future<void> clearConfig() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    
    // Clear memory
    firebaseApiKey = null;
    firebaseAppId = null;
    firebaseMessagingSenderId = null;
    firebaseProjectId = null;
    firebaseStorageBucket = null;
    turnUrl = null;
    turnUsername = null;
    turnCredential = null;
    meteredApiKey = null;
    
    isConfigured = false;
  }
}
