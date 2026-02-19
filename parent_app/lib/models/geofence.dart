/*
 * Geofence Model
 * =============
 * Defines virtual boundaries for location-based alerts.
 */

import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

class Geofence {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final double radius; // in meters
  final String type; // 'home', 'school', 'restricted', 'safe'
  final bool notifyOnEnter;
  final bool notifyOnExit;
  final DateTime createdAt;
  final bool isActive;

  Geofence({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radius,
    required this.type,
    required this.notifyOnEnter,
    required this.notifyOnExit,
    required this.createdAt,
    required this.isActive,
  });

  factory Geofence.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return Geofence(
      id: doc.id,
      name: data['name'] ?? 'Unnamed',
      latitude: data['latitude'] ?? 0.0,
      longitude: data['longitude'] ?? 0.0,
      radius: data['radius'] ?? 100.0,
      type: data['type'] ?? 'safe',
      notifyOnEnter: data['notifyOnEnter'] ?? true,
      notifyOnExit: data['notifyOnExit'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'radius': radius,
      'type': type,
      'notifyOnEnter': notifyOnEnter,
      'notifyOnExit': notifyOnExit,
      'createdAt': Timestamp.fromDate(createdAt),
      'isActive': isActive,
    };
  }

  bool containsLocation(double lat, double lng) {
    final distance = _calculateDistance(latitude, longitude, lat, lng);
    return distance <= radius;
  }

  double _calculateDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371000; // meters

    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final c = 2 * asin(sqrt(a));

    return earthRadius * c;
  }

  double _toRadians(double degrees) => degrees * 3.14159265359 / 180;
}

class GeofenceEvent {
  final String id;
  final String geofenceId;
  final String geofenceName;
  final String eventType; // 'enter' or 'exit'
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final String deviceId;

  GeofenceEvent({
    required this.id,
    required this.geofenceId,
    required this.geofenceName,
    required this.eventType,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    required this.deviceId,
  });

  factory GeofenceEvent.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return GeofenceEvent(
      id: doc.id,
      geofenceId: data['geofenceId'] ?? '',
      geofenceName: data['geofenceName'] ?? '',
      eventType: data['eventType'] ?? 'enter',
      latitude: data['latitude'] ?? 0.0,
      longitude: data['longitude'] ?? 0.0,
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      deviceId: data['deviceId'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'geofenceId': geofenceId,
      'geofenceName': geofenceName,
      'eventType': eventType,
      'latitude': latitude,
      'longitude': longitude,
      'timestamp': Timestamp.fromDate(timestamp),
      'deviceId': deviceId,
    };
  }

  String get eventLabel => eventType == 'enter' ? 'Entered' : 'Exited';
  String get eventIcon => eventType == 'enter' ? '⬇️' : '⬆️';
}
