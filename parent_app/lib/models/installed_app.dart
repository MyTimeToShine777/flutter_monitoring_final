/*
 * Installed App Model
 * ===================
 * Stores information about apps installed on monitored device
 */

import 'package:cloud_firestore/cloud_firestore.dart';

class InstalledApp {
  final String id;
  final String appName;
  final String packageName;
  final String? appIcon;
  final String? version;
  final DateTime? installedAt;
  final DateTime? updatedAt;
  final int? appSize; // in bytes
  final bool isSystemApp;
  final bool isEnabled;
  final String category;
  final List<String>? permissions;

  InstalledApp({
    required this.id,
    required this.appName,
    required this.packageName,
    this.appIcon,
    this.version,
    this.installedAt,
    this.updatedAt,
    this.appSize,
    required this.isSystemApp,
    required this.isEnabled,
    required this.category,
    this.permissions,
  });

  factory InstalledApp.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return InstalledApp(
      id: doc.id,
      appName: data['appName'] ?? 'Unknown',
      packageName: data['packageName'] ?? '',
      appIcon: data['appIcon'],
      version: data['version'],
      installedAt: (data['installedAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      appSize: data['appSize'],
      isSystemApp: data['isSystemApp'] ?? false,
      isEnabled: data['isEnabled'] ?? true,
      category: data['category'] ?? 'Other',
      permissions: data['permissions'] != null
          ? List<String>.from(data['permissions'])
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'appName': appName,
      'packageName': packageName,
      'appIcon': appIcon,
      'version': version,
      'installedAt': installedAt != null ? Timestamp.fromDate(installedAt!) : null,
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'appSize': appSize,
      'isSystemApp': isSystemApp,
      'isEnabled': isEnabled,
      'category': category,
      'permissions': permissions,
    };
  }

  String get formattedSize {
    if (appSize == null) return 'Unknown';
    if (appSize! < 1024 * 1024) return '${(appSize! / 1024).toStringAsFixed(1)} KB';
    return '${(appSize! / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  bool get isSocialMedia => 
    category.toLowerCase() == 'social' ||
    packageName.contains('facebook') ||
    packageName.contains('instagram') ||
    packageName.contains('whatsapp') ||
    packageName.contains('snapchat') ||
    packageName.contains('twitter') ||
    packageName.contains('tiktok');

  bool get isGame => category.toLowerCase() == 'game';
  bool get isProductivity => category.toLowerCase() == 'productivity';
}

/*
 * Blocked App Model
 */
class BlockedApp {
  final String id;
  final String packageName;
  final String appName;
  final String? reason;
  final DateTime blockedAt;
  final bool isActive;
  final List<String>? schedule; // Times when app is blocked

  BlockedApp({
    required this.id,
    required this.packageName,
    required this.appName,
    this.reason,
    required this.blockedAt,
    required this.isActive,
    this.schedule,
  });

  factory BlockedApp.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return BlockedApp(
      id: doc.id,
      packageName: data['packageName'] ?? '',
      appName: data['appName'] ?? '',
      reason: data['reason'],
      blockedAt: (data['blockedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isActive: data['isActive'] ?? true,
      schedule: data['schedule'] != null ? List<String>.from(data['schedule']) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'packageName': packageName,
      'appName': appName,
      'reason': reason,
      'blockedAt': Timestamp.fromDate(blockedAt),
      'isActive': isActive,
      'schedule': schedule,
    };
  }
}
