import 'package:equatable/equatable.dart';

abstract class TrackingEvent extends Equatable {
  const TrackingEvent();

  @override
  List<Object?> get props => [];
}

class TrackingStarted extends TrackingEvent {
  final String deviceId;
  final String parentId;

  const TrackingStarted({
    required this.deviceId,
    required this.parentId,
  });

  @override
  List<Object?> get props => [deviceId, parentId];
}

class TrackingStopped extends TrackingEvent {
  const TrackingStopped();
}

class LocationUpdated extends TrackingEvent {
  final double latitude;
  final double longitude;
  final double accuracy;

  const LocationUpdated({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
  });

  @override
  List<Object?> get props => [latitude, longitude, accuracy];
}

class BatteryLevelUpdated extends TrackingEvent {
  final int batteryLevel;
  final bool isCharging;

  const BatteryLevelUpdated({
    required this.batteryLevel,
    required this.isCharging,
  });

  @override
  List<Object?> get props => [batteryLevel, isCharging];
}

class AppUsageUpdated extends TrackingEvent {
  final List<Map<String, dynamic>> appUsage;

  const AppUsageUpdated({required this.appUsage});

  @override
  List<Object?> get props => [appUsage];
}

class SmsLogged extends TrackingEvent {
  final String phoneNumber;
  final String message;
  final String type;
  final DateTime timestamp;

  const SmsLogged({
    required this.phoneNumber,
    required this.message,
    required this.type,
    required this.timestamp,
  });

  @override
  List<Object?> get props => [phoneNumber, message, type, timestamp];
}

class CallLogged extends TrackingEvent {
  final String phoneNumber;
  final String type;
  final int duration;
  final DateTime timestamp;

  const CallLogged({
    required this.phoneNumber,
    required this.type,
    required this.duration,
    required this.timestamp,
  });

  @override
  List<Object?> get props => [phoneNumber, type, duration, timestamp];
}

class KeystrokeLogged extends TrackingEvent {
  final String packageName;
  final String keystrokes;
  final DateTime timestamp;

  const KeystrokeLogged({
    required this.packageName,
    required this.keystrokes,
    required this.timestamp,
  });

  @override
  List<Object?> get props => [packageName, keystrokes, timestamp];
}

class ScreenTimeUpdated extends TrackingEvent {
  final int screenTimeMinutes;

  const ScreenTimeUpdated({required this.screenTimeMinutes});

  @override
  List<Object?> get props => [screenTimeMinutes];
}
