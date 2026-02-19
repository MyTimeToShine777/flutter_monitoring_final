/*
 * WiFi Network Model
 * ==================
 * Stores WiFi connection history from monitored device
 */

import 'package:cloud_firestore/cloud_firestore.dart';

class WiFiNetwork {
  final String id;
  final String ssid;
  final String? bssid;
  final String? password; // Only if saved on device
  final int signalStrength; // dBm
  final String securityType; // WPA2, WPA3, Open, etc.
  final DateTime firstConnected;
  final DateTime lastConnected;
  final int connectionCount;
  final bool isHidden;
  final GeoPoint? location; // GPS coordinates when connected

  WiFiNetwork({
    required this.id,
    required this.ssid,
    this.bssid,
    this.password,
    required this.signalStrength,
    required this.securityType,
    required this.firstConnected,
    required this.lastConnected,
    required this.connectionCount,
    required this.isHidden,
    this.location,
  });

  factory WiFiNetwork.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return WiFiNetwork(
      id: doc.id,
      ssid: data['ssid'] ?? '',
      bssid: data['bssid'],
      password: data['password'],
      signalStrength: data['signalStrength'] ?? -50,
      securityType: data['securityType'] ?? 'Unknown',
      firstConnected: (data['firstConnected'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastConnected: (data['lastConnected'] as Timestamp?)?.toDate() ?? DateTime.now(),
      connectionCount: data['connectionCount'] ?? 1,
      isHidden: data['isHidden'] ?? false,
      location: data['location'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ssid': ssid,
      'bssid': bssid,
      'password': password,
      'signalStrength': signalStrength,
      'securityType': securityType,
      'firstConnected': Timestamp.fromDate(firstConnected),
      'lastConnected': Timestamp.fromDate(lastConnected),
      'connectionCount': connectionCount,
      'isHidden': isHidden,
      'location': location,
    };
  }

  String get signalBars {
    if (signalStrength >= -50) return '▓▓▓▓';
    if (signalStrength >= -60) return '▓▓▓░';
    if (signalStrength >= -70) return '▓▓░░';
    return '▓░░░';
  }

  bool get isSecure => securityType != 'Open' && securityType != 'Unknown';
}

/*
 * Blocked WiFi Network Model
 */
class BlockedWiFiNetwork {
  final String id;
  final String ssid;
  final String? reason;
  final DateTime blockedAt;
  final bool isActive;

  BlockedWiFiNetwork({
    required this.id,
    required this.ssid,
    this.reason,
    required this.blockedAt,
    required this.isActive,
  });

  factory BlockedWiFiNetwork.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return BlockedWiFiNetwork(
      id: doc.id,
      ssid: data['ssid'] ?? '',
      reason: data['reason'],
      blockedAt: (data['blockedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ssid': ssid,
      'reason': reason,
      'blockedAt': Timestamp.fromDate(blockedAt),
      'isActive': isActive,
    };
  }
}
