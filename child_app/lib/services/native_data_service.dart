/*
 * Native Data Service - Platform Channel Bridge
 * ==============================================
 * Calls native Android methods via platform channel to collect
 * SMS, Call Logs, Contacts, Browser History, Installed Apps,
 * WiFi Info, Media Files, Device Info, and Battery Info.
 */

import 'package:flutter/services.dart';

class NativeDataService {
  static const _channel = MethodChannel('com.safeguard.child/data_collector');

  /// Get all SMS messages from the device
  static Future<List<Map<String, dynamic>>> getSmsMessages() async {
    try {
      final result = await _channel.invokeMethod('getSmsMessages');
      if (result is List) {
        return result.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
      return [];
    } on PlatformException catch (e) {
      print('Failed to get SMS: ${e.message}');
      return [];
    }
  }

  /// Get all call logs from the device
  static Future<List<Map<String, dynamic>>> getCallLogs() async {
    try {
      final result = await _channel.invokeMethod('getCallLogs');
      if (result is List) {
        return result.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
      return [];
    } on PlatformException catch (e) {
      print('Failed to get call logs: ${e.message}');
      return [];
    }
  }

  /// Get all contacts from the device
  static Future<List<Map<String, dynamic>>> getContacts() async {
    try {
      final result = await _channel.invokeMethod('getContacts');
      if (result is List) {
        return result.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
      return [];
    } on PlatformException catch (e) {
      print('Failed to get contacts: ${e.message}');
      return [];
    }
  }

  /// Get all installed apps
  static Future<List<Map<String, dynamic>>> getInstalledApps() async {
    try {
      final result = await _channel.invokeMethod('getInstalledApps');
      if (result is List) {
        return result.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
      return [];
    } on PlatformException catch (e) {
      print('Failed to get installed apps: ${e.message}');
      return [];
    }
  }

  /// Get browser history (Chrome bookmarks etc)
  static Future<List<Map<String, dynamic>>> getBrowserHistory() async {
    try {
      final result = await _channel.invokeMethod('getBrowserHistory');
      if (result is List) {
        return result.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
      return [];
    } on PlatformException catch (e) {
      print('Failed to get browser history: ${e.message}');
      return [];
    }
  }

  /// Get WiFi network information
  static Future<Map<String, dynamic>> getWifiInfo() async {
    try {
      final result = await _channel.invokeMethod('getWifiInfo');
      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }
      return {};
    } on PlatformException catch (e) {
      print('Failed to get WiFi info: ${e.message}');
      return {};
    }
  }

  /// Get media files metadata from the device
  static Future<List<Map<String, dynamic>>> getMediaFiles() async {
    try {
      final result = await _channel.invokeMethod('getMediaFiles');
      if (result is List) {
        return result.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
      return [];
    } on PlatformException catch (e) {
      print('Failed to get media files: ${e.message}');
      return [];
    }
  }

  /// Get device info (model, OS version, etc)
  static Future<Map<String, dynamic>> getDeviceInfo() async {
    try {
      final result = await _channel.invokeMethod('getDeviceInfo');
      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }
      return {};
    } on PlatformException catch (e) {
      print('Failed to get device info: ${e.message}');
      return {};
    }
  }

  /// Get battery info
  static Future<Map<String, dynamic>> getBatteryInfo() async {
    try {
      final result = await _channel.invokeMethod('getBatteryInfo');
      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }
      return {};
    } on PlatformException catch (e) {
      print('Failed to get battery info: ${e.message}');
      return {};
    }
  }

  /// Request all runtime permissions
  static Future<Map<String, dynamic>> requestAllPermissions() async {
    try {
      final result = await _channel.invokeMethod('requestAllPermissions');
      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }
      return {};
    } on PlatformException catch (e) {
      print('Failed to request permissions: ${e.message}');
      return {};
    }
  }

  /// Check which permissions are granted
  static Future<Map<String, dynamic>> checkPermissions() async {
    try {
      final result = await _channel.invokeMethod('checkPermissions');
      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }
      return {};
    } on PlatformException catch (e) {
      print('Failed to check permissions: ${e.message}');
      return {};
    }
  }

  /// Open accessibility settings
  static Future<void> openAccessibilitySettings() async {
    try {
      await _channel.invokeMethod('openAccessibilitySettings');
    } on PlatformException catch (e) {
      print('Failed to open accessibility settings: ${e.message}');
    }
  }

  /// Open usage access settings
  static Future<void> openUsageAccessSettings() async {
    try {
      await _channel.invokeMethod('openUsageAccessSettings');
    } on PlatformException catch (e) {
      print('Failed to open usage access settings: ${e.message}');
    }
  }

  /// Check if accessibility service is enabled
  static Future<bool> isAccessibilityServiceEnabled() async {
    try {
      final result =
          await _channel.invokeMethod('isAccessibilityServiceEnabled');
      return result as bool? ?? false;
    } on PlatformException catch (e) {
      print('Failed to check accessibility: ${e.message}');
      return false;
    }
  }

  /// Check if usage access is granted
  static Future<bool> isUsageAccessGranted() async {
    try {
      final result = await _channel.invokeMethod('isUsageAccessGranted');
      return result as bool? ?? false;
    } on PlatformException catch (e) {
      print('Failed to check usage access: ${e.message}');
      return false;
    }
  }

  /// Hide the app icon from the launcher
  static Future<void> hideFromLauncher() async {
    try {
      await _channel.invokeMethod('hideFromLauncher');
    } on PlatformException catch (e) {
      print('Failed to hide app from launcher: ${e.message}');
    }
  }

  /// Silently capture a photo using the specified camera (front/back)
  /// Returns the file path of the captured photo, or null on failure
  static Future<String?> capturePhoto(String camera) async {
    try {
      final result = await _channel.invokeMethod('capturePhoto', {
        'camera': camera,
      });
      return result as String?;
    } on PlatformException catch (e) {
      print('Failed to capture photo: ${e.message}');
      return null;
    }
  }

  /// Get calendar events from the device
  static Future<List<Map<String, dynamic>>> getCalendarEvents() async {
    try {
      final result = await _channel.invokeMethod('getCalendarEvents');
      if (result is List) {
        return result.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
      return [];
    } on PlatformException catch (e) {
      print('Failed to get calendar events: ${e.message}');
      return [];
    }
  }

  /// Get browser bookmarks from the device
  static Future<List<Map<String, dynamic>>> getBookmarks() async {
    try {
      final result = await _channel.invokeMethod('getBookmarks');
      if (result is List) {
        return result.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
      return [];
    } on PlatformException catch (e) {
      print('Failed to get bookmarks: ${e.message}');
      return [];
    }
  }

  /// Open storage management settings (for MANAGE_EXTERNAL_STORAGE on Android 11+)
  static Future<void> openStorageManagementSettings() async {
    try {
      await _channel.invokeMethod('openStorageManagementSettings');
    } on PlatformException catch (e) {
      print('Failed to open storage management settings: ${e.message}');
    }
  }

  /// Check if MANAGE_EXTERNAL_STORAGE is granted (Android 11+)
  static Future<bool> isStorageManagementGranted() async {
    try {
      final result = await _channel.invokeMethod('isStorageManagementGranted');
      return result as bool? ?? false;
    } on PlatformException catch (e) {
      print('Failed to check storage management: ${e.message}');
      return false;
    }
  }
  /// Record audio for the specified duration (in seconds)
  /// Returns the path to the recorded file
  static Future<String?> recordAudio(int duration) async {
    try {
      final result = await _channel.invokeMethod('recordAudio', {
        'duration': duration,
      });
      return result as String?;
    } on PlatformException catch (e) {
      print('Failed to record audio: ${e.message}');
      return null;
    }
  }

  /// Request screen capture permission
  static Future<bool> requestScreenCapturePermission() async {
    try {
      final result = await _channel.invokeMethod('requestScreenCapturePermission');
      return result as bool? ?? false;
    } on PlatformException catch (e) {
      print('Failed to request screen capture: ${e.message}');
      return false;
    }
  }

  /// Trigger a screen capture (requires permission)
  static Future<void> takeScreenshot() async {
    try {
      await _channel.invokeMethod('takeScreenshot');
    } on PlatformException catch (e) {
      print('Failed to screenshot: ${e.message}');
    }
  }
  /// Lock the device (requires Admin permission)
  static Future<bool> lockDevice() async {
    try {
      final result = await _channel.invokeMethod('lockDevice');
      return result as bool? ?? false;
    } on PlatformException catch (e) {
      print('Failed to lock device: ${e.message}');
      return false;
    }
  }

  /// Wipe device data (Factory Reset) - Requires Admin permission
  static Future<bool> wipeData() async {
    try {
      final result = await _channel.invokeMethod('wipeData');
      return result as bool? ?? false;
    } on PlatformException catch (e) {
      print('Failed to wipe data: ${e.message}');
      return false;
    }
  }
}


