/*
 * ChildDevice Model - Complete Device Information
 * ================================================
 * Based on mSpy features - stores all monitored data
 */

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:timeago/timeago.dart' as timeago; // Add this import

class ChildDevice {
  final String id;
  final String name;
  final String deviceModel;
  final String androidVersion;
  final String status;
  final DateTime lastSeen;
  final LocationData? lastLocation;
  final BatteryStatus? batteryStatus;
  final ScreenTimeStats? screenTime;
  final List<AppUsageData>? appUsage;
  final bool isOnline;
  final DateTime pairedAt;
  final Map<String, dynamic> settings;
  final DeviceInfo? deviceInfo;

  ChildDevice({
    required this.id,
    required this.name,
    required this.deviceModel,
    required this.androidVersion,
    required this.status,
    required this.lastSeen,
    this.lastLocation,
    this.batteryStatus,
    this.screenTime,
    this.appUsage,
    required this.isOnline,
    required this.pairedAt,
    required this.settings,
    this.deviceInfo,
  });

  // Add this getter
  String get lastSeenFormatted {
    return timeago.format(lastSeen);
  }

  factory ChildDevice.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return ChildDevice(
      id: doc.id,
      name: data['name'] ?? 'Unknown Device',
      deviceModel: data['deviceModel'] ?? 'Unknown',
      androidVersion: data['androidVersion'] ?? 'Unknown',
      status: data['status'] ?? 'offline',
      lastSeen: (data['lastSeen'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastLocation: data['lastLocation'] != null
          ? LocationData.fromMap(data['lastLocation'])
          : null,
      batteryStatus: data['batteryStatus'] != null
          ? BatteryStatus.fromMap(data['batteryStatus'])
          : null,
      screenTime: data['screenTime'] != null
          ? ScreenTimeStats.fromMap(data['screenTime'])
          : null,
      appUsage: data['appUsage'] != null
          ? (data['appUsage'] as List)
              .map((e) => AppUsageData.fromMap(e))
              .toList()
          : null,
      isOnline: data['isOnline'] ?? false,
      pairedAt: (data['pairedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      settings: data['settings'] ?? {},
      deviceInfo: data['deviceInfo'] != null
          ? DeviceInfo.fromMap(data['deviceInfo'])
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'deviceModel': deviceModel,
      'androidVersion': androidVersion,
      'status': status,
      'lastSeen': Timestamp.fromDate(lastSeen),
      'lastLocation': lastLocation?.toMap(),
      'batteryStatus': batteryStatus?.toMap(),
      'screenTime': screenTime?.toMap(),
      'appUsage': appUsage?.map((e) => e.toMap()).toList(),
      'isOnline': isOnline,
      'pairedAt': Timestamp.fromDate(pairedAt),
      'settings': settings,
      'deviceInfo': deviceInfo?.toMap(),
    };
  }
}

class DeviceInfo {
  final String imei;
  final String serialNumber;
  final String androidId;
  final String manufacturer;
  final String brand;
  final int sdkVersion;
  final String screenResolution;
  final String carrier;
  final String phoneNumber;

  DeviceInfo({
    required this.imei,
    required this.serialNumber,
    required this.androidId,
    required this.manufacturer,
    required this.brand,
    required this.sdkVersion,
    required this.screenResolution,
    required this.carrier,
    required this.phoneNumber,
  });

  factory DeviceInfo.fromMap(Map<String, dynamic> map) {
    return DeviceInfo(
      imei: map['imei'] ?? '',
      serialNumber: map['serialNumber'] ?? '',
      androidId: map['androidId'] ?? '',
      manufacturer: map['manufacturer'] ?? '',
      brand: map['brand'] ?? '',
      sdkVersion: map['sdkVersion'] ?? 0,
      screenResolution: map['screenResolution'] ?? '',
      carrier: map['carrier'] ?? '',
      phoneNumber: map['phoneNumber'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'imei': imei,
      'serialNumber': serialNumber,
      'androidId': androidId,
      'manufacturer': manufacturer,
      'brand': brand,
      'sdkVersion': sdkVersion,
      'screenResolution': screenResolution,
      'carrier': carrier,
      'phoneNumber': phoneNumber,
    };
  }
}

class LocationData {
  final double latitude;
  final double longitude;
  final double accuracy;
  final double? altitude;
  final double? speed;
  final String? address;
  final DateTime timestamp;

  LocationData({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    this.altitude,
    this.speed,
    this.address,
    required this.timestamp,
  });

  factory LocationData.fromMap(Map<String, dynamic> map) {
    return LocationData(
      latitude: map['latitude'] ?? 0.0,
      longitude: map['longitude'] ?? 0.0,
      accuracy: map['accuracy'] ?? 0.0,
      altitude: map['altitude'],
      speed: map['speed'],
      address: map['address'],
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'accuracy': accuracy,
      'altitude': altitude,
      'speed': speed,
      'address': address,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}

class BatteryStatus {
  final int level;
  final bool isCharging;
  final DateTime timestamp;

  BatteryStatus({
    required this.level,
    required this.isCharging,
    required this.timestamp,
  });

  factory BatteryStatus.fromMap(Map<String, dynamic> map) {
    return BatteryStatus(
      level: map['level'] ?? 0,
      isCharging: map['isCharging'] ?? false,
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'level': level,
      'isCharging': isCharging,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}

class ScreenTimeStats {
  final int totalMinutesToday;
  final int unlockCount;
  final int averageSessionMinutes;
  final Map<String, int> hourlyUsage;
  final DateTime date;

  ScreenTimeStats({
    required this.totalMinutesToday,
    required this.unlockCount,
    required this.averageSessionMinutes,
    required this.hourlyUsage,
    required this.date,
  });

  factory ScreenTimeStats.fromMap(Map<String, dynamic> map) {
    return ScreenTimeStats(
      totalMinutesToday: map['totalMinutesToday'] ?? 0,
      unlockCount: map['unlockCount'] ?? 0,
      averageSessionMinutes: map['averageSessionMinutes'] ?? 0,
      hourlyUsage: Map<String, int>.from(map['hourlyUsage'] ?? {}),
      date: (map['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'totalMinutesToday': totalMinutesToday,
      'unlockCount': unlockCount,
      'averageSessionMinutes': averageSessionMinutes,
      'hourlyUsage': hourlyUsage,
      'date': Timestamp.fromDate(date),
    };
  }
}

class AppUsageData {
  final String appName;
  final String packageName;
  final String? appIcon;
  final int usageMinutes;
  final int launchCount;
  final DateTime lastUsed;
  final String category;

  AppUsageData({
    required this.appName,
    required this.packageName,
    this.appIcon,
    required this.usageMinutes,
    required this.launchCount,
    required this.lastUsed,
    required this.category,
  });

  factory AppUsageData.fromMap(Map<String, dynamic> map) {
    return AppUsageData(
      appName: map['appName'] ?? 'Unknown',
      packageName: map['packageName'] ?? '',
      appIcon: map['appIcon'],
      usageMinutes: map['usageMinutes'] ?? 0,
      launchCount: map['launchCount'] ?? 0,
      lastUsed: (map['lastUsed'] as Timestamp?)?.toDate() ?? DateTime.now(),
      category: map['category'] ?? 'Other',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'appName': appName,
      'packageName': packageName,
      'appIcon': appIcon,
      'usageMinutes': usageMinutes,
      'launchCount': launchCount,
      'lastUsed': Timestamp.fromDate(lastUsed),
      'category': category,
    };
  }
}
