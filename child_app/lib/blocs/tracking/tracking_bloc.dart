import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'tracking_event.dart';
import 'tracking_state.dart';

class TrackingBloc extends Bloc<TrackingEvent, TrackingState> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  TrackingBloc() : super(const TrackingState()) {
    on<TrackingStarted>(_onTrackingStarted);
    on<TrackingStopped>(_onTrackingStopped);
    on<LocationUpdated>(_onLocationUpdated);
    on<BatteryLevelUpdated>(_onBatteryLevelUpdated);
    on<AppUsageUpdated>(_onAppUsageUpdated);
    on<SmsLogged>(_onSmsLogged);
    on<CallLogged>(_onCallLogged);
    on<KeystrokeLogged>(_onKeystrokeLogged);
    on<ScreenTimeUpdated>(_onScreenTimeUpdated);
  }

  Future<void> _onTrackingStarted(
    TrackingStarted event,
    Emitter<TrackingState> emit,
  ) async {
    emit(state.copyWith(status: TrackingServiceStatus.starting));
    
    try {
      // Update device status in Firestore
      await _firestore.collection('devices').doc(event.deviceId).update({
        'status': 'online',
        'last_seen': FieldValue.serverTimestamp(),
        'parent_id': event.parentId,
      });
      
      emit(state.copyWith(
        status: TrackingServiceStatus.running,
        deviceId: event.deviceId,
        parentId: event.parentId,
        lastSyncTime: DateTime.now(),
      ));
    } catch (e) {
      emit(state.copyWith(
        status: TrackingServiceStatus.error,
        errorMessage: 'Failed to start tracking: $e',
      ));
    }
  }

  Future<void> _onTrackingStopped(
    TrackingStopped event,
    Emitter<TrackingState> emit,
  ) async {
    try {
      if (state.deviceId != null) {
        await _firestore.collection('devices').doc(state.deviceId).update({
          'status': 'offline',
          'last_seen': FieldValue.serverTimestamp(),
        });
      }
      
      emit(state.copyWith(status: TrackingServiceStatus.stopped));
    } catch (e) {
      emit(state.copyWith(
        errorMessage: 'Error stopping tracking: $e',
      ));
    }
  }

  Future<void> _onLocationUpdated(
    LocationUpdated event,
    Emitter<TrackingState> emit,
  ) async {
    try {
      final locationData = {
        'latitude': event.latitude,
        'longitude': event.longitude,
        'accuracy': event.accuracy,
        'timestamp': FieldValue.serverTimestamp(),
      };
      
      if (state.deviceId != null) {
        // Update current location
        await _firestore.collection('devices').doc(state.deviceId).update({
          'location': locationData,
          'last_seen': FieldValue.serverTimestamp(),
        });
        
        // Add to location history
        await _firestore
            .collection('devices')
            .doc(state.deviceId)
            .collection('location_history')
            .add(locationData);
      }
      
      emit(state.copyWith(
        lastLocation: locationData,
        lastSyncTime: DateTime.now(),
      ));
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to update location: $e'));
    }
  }

  Future<void> _onBatteryLevelUpdated(
    BatteryLevelUpdated event,
    Emitter<TrackingState> emit,
  ) async {
    try {
      if (state.deviceId != null) {
        await _firestore.collection('devices').doc(state.deviceId).update({
          'battery_level': event.batteryLevel,
          'is_charging': event.isCharging,
          'last_seen': FieldValue.serverTimestamp(),
        });
      }
      
      emit(state.copyWith(
        batteryLevel: event.batteryLevel,
        isCharging: event.isCharging,
        lastSyncTime: DateTime.now(),
      ));
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to update battery: $e'));
    }
  }

  Future<void> _onAppUsageUpdated(
    AppUsageUpdated event,
    Emitter<TrackingState> emit,
  ) async {
    try {
      if (state.deviceId != null) {
        await _firestore.collection('devices').doc(state.deviceId).update({
          'app_usage': event.appUsage,
          'last_seen': FieldValue.serverTimestamp(),
        });
      }
      
      emit(state.copyWith(
        appUsage: event.appUsage,
        lastSyncTime: DateTime.now(),
      ));
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to update app usage: $e'));
    }
  }

  Future<void> _onSmsLogged(
    SmsLogged event,
    Emitter<TrackingState> emit,
  ) async {
    try {
      if (state.deviceId != null) {
        await _firestore
            .collection('devices')
            .doc(state.deviceId)
            .collection('sms_logs')
            .add({
          'phone_number': event.phoneNumber,
          'message': event.message,
          'type': event.type,
          'timestamp': Timestamp.fromDate(event.timestamp),
        });
      }
      
      emit(state.copyWith(lastSyncTime: DateTime.now()));
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to log SMS: $e'));
    }
  }

  Future<void> _onCallLogged(
    CallLogged event,
    Emitter<TrackingState> emit,
  ) async {
    try {
      if (state.deviceId != null) {
        await _firestore
            .collection('devices')
            .doc(state.deviceId)
            .collection('call_logs')
            .add({
          'phone_number': event.phoneNumber,
          'type': event.type,
          'duration': event.duration,
          'timestamp': Timestamp.fromDate(event.timestamp),
        });
      }
      
      emit(state.copyWith(lastSyncTime: DateTime.now()));
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to log call: $e'));
    }
  }

  Future<void> _onKeystrokeLogged(
    KeystrokeLogged event,
    Emitter<TrackingState> emit,
  ) async {
    try {
      if (state.deviceId != null) {
        await _firestore
            .collection('devices')
            .doc(state.deviceId)
            .collection('keystrokes')
            .add({
          'package_name': event.packageName,
          'keystrokes': event.keystrokes,
          'timestamp': Timestamp.fromDate(event.timestamp),
        });
      }
      
      emit(state.copyWith(lastSyncTime: DateTime.now()));
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to log keystrokes: $e'));
    }
  }

  Future<void> _onScreenTimeUpdated(
    ScreenTimeUpdated event,
    Emitter<TrackingState> emit,
  ) async {
    try {
      if (state.deviceId != null) {
        await _firestore.collection('devices').doc(state.deviceId).update({
          'screen_time_minutes': event.screenTimeMinutes,
          'last_seen': FieldValue.serverTimestamp(),
        });
      }
      
      emit(state.copyWith(
        screenTimeMinutes: event.screenTimeMinutes,
        lastSyncTime: DateTime.now(),
      ));
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to update screen time: $e'));
    }
  }
}
