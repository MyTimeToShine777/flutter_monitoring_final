import 'package:equatable/equatable.dart';

enum TrackingServiceStatus {
  initial,
  starting,
  running,
  stopped,
  error,
}

class TrackingState extends Equatable {
  final TrackingServiceStatus status;
  final String? deviceId;
  final String? parentId;
  final Map<String, dynamic>? lastLocation;
  final int? batteryLevel;
  final bool? isCharging;
  final List<Map<String, dynamic>> appUsage;
  final int screenTimeMinutes;
  final String? errorMessage;
  final DateTime? lastSyncTime;

  const TrackingState({
    this.status = TrackingServiceStatus.initial,
    this.deviceId,
    this.parentId,
    this.lastLocation,
    this.batteryLevel,
    this.isCharging,
    this.appUsage = const [],
    this.screenTimeMinutes = 0,
    this.errorMessage,
    this.lastSyncTime,
  });

  TrackingState copyWith({
    TrackingServiceStatus? status,
    String? deviceId,
    String? parentId,
    Map<String, dynamic>? lastLocation,
    int? batteryLevel,
    bool? isCharging,
    List<Map<String, dynamic>>? appUsage,
    int? screenTimeMinutes,
    String? errorMessage,
    DateTime? lastSyncTime,
  }) {
    return TrackingState(
      status: status ?? this.status,
      deviceId: deviceId ?? this.deviceId,
      parentId: parentId ?? this.parentId,
      lastLocation: lastLocation ?? this.lastLocation,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      isCharging: isCharging ?? this.isCharging,
      appUsage: appUsage ?? this.appUsage,
      screenTimeMinutes: screenTimeMinutes ?? this.screenTimeMinutes,
      errorMessage: errorMessage,
      lastSyncTime: lastSyncTime ?? this.lastSyncTime,
    );
  }

  @override
  List<Object?> get props => [
        status,
        deviceId,
        parentId,
        lastLocation,
        batteryLevel,
        isCharging,
        appUsage,
        screenTimeMinutes,
        errorMessage,
        lastSyncTime,
      ];
}
