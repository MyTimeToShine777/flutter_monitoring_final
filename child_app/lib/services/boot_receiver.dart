/*
 * Boot Receiver - Auto-start on device boot
 * =========================================
 * Automatically starts the monitoring service when device restarts
 */

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';

class BootReceiver {
  static const String _isPairedKey = 'is_paired';
  static const String _deviceIdKey = 'device_id';
  
  /*
   * Request auto-start permission for OEM devices
   * (Xiaomi, Huawei, Oppo, Vivo, etc.)
   */
  static Future<void> requestAutoStartPermission() async {
    try {
      // Auto-start permission for OEM devices (Xiaomi, Huawei, etc.)
      // Uses platform channel if available
      const platform = MethodChannel('com.safeguard.child/autostart');
      await platform.invokeMethod('requestAutoStart');
    } on PlatformException catch (e) {
      print('Auto-start permission not available: $e');
    } on MissingPluginException catch (_) {
      // Plugin not available on this platform, skip
    }
  }
  
  /*
   * Check if device was previously paired
   * Used to determine if we should auto-start monitoring
   */
  static Future<bool> wasPreviouslyPaired() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isPairedKey) ?? false;
  }
  
  /*
   * Get saved device ID
   */
  static Future<String?> getSavedDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_deviceIdKey);
  }
  
  /*
   * Save pairing status
   */
  static Future<void> savePairingStatus(String deviceId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isPairedKey, true);
    await prefs.setString(_deviceIdKey, deviceId);
  }
  
  /*
   * Clear pairing status (on unpair)
   */
  static Future<void> clearPairingStatus() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_isPairedKey);
    await prefs.remove(_deviceIdKey);
  }
  
  /*
   * Initialize auto-start on boot
   * Call this when device is paired
   */
  static Future<void> initializeAutoStart(String deviceId) async {
    await savePairingStatus(deviceId);
    
    // Request auto-start permission
    await requestAutoStartPermission();
  }
}
