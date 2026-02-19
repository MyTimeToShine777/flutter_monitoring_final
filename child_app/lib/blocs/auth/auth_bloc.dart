import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/firebase_service.dart'; // Import FirebaseService
import 'auth_event.dart';
import 'auth_state.dart';

class ChildAuthBloc extends Bloc<ChildAuthEvent, ChildAuthState> {
  final FirebaseService _firebaseService; // Add service dependency

  ChildAuthBloc(this._firebaseService) : super(const ChildAuthState()) {
    // Update constructor
    on<ChildAuthCheckRequested>(_onAuthCheckRequested);
    on<ChildAuthDeviceRegistered>(_onDeviceRegistered);
    on<ChildAuthSignedOut>(_onSignedOut);
  }

  Future<void> _onAuthCheckRequested(
    ChildAuthCheckRequested event,
    Emitter<ChildAuthState> emit,
  ) async {
    emit(state.copyWith(status: ChildAuthStatus.loading));

    try {
      final prefs = await SharedPreferences.getInstance();
      final deviceId = prefs.getString('device_id');
      final isPaired = prefs.getBool('is_paired') ?? false;

      if (deviceId != null && deviceId.isNotEmpty) {
        emit(state.copyWith(
          status: ChildAuthStatus.authenticated,
          deviceId: deviceId,
          isPaired: isPaired,
        ));
      } else {
        emit(state.copyWith(status: ChildAuthStatus.unauthenticated));
      }
    } catch (e) {
      emit(state.copyWith(
        status: ChildAuthStatus.error,
        errorMessage: 'Failed to check auth status: $e',
      ));
    }
  }

  Future<void> _onDeviceRegistered(
    ChildAuthDeviceRegistered event,
    Emitter<ChildAuthState> emit,
  ) async {
    emit(state.copyWith(status: ChildAuthStatus.loading));

    try {
      final prefs = await SharedPreferences.getInstance();
      // Use a more robust unique ID
      final deviceId = _firebaseService.getNewDeviceId();

      // *** FIX: Create the document in Firestore FIRST ***
      await _firebaseService.registerDevice(
        deviceId: deviceId,
        deviceName: event.deviceName,
        deviceModel: event.deviceModel,
      );

      // Then save locally to SharedPreferences
      await prefs.setString('device_id', deviceId);
      await prefs.setString('device_name', event.deviceName);
      await prefs.setString('device_model', event.deviceModel);
      await prefs.setBool('is_paired', false);

      emit(state.copyWith(
        status: ChildAuthStatus.authenticated,
        deviceId: deviceId,
        isPaired: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: ChildAuthStatus.error,
        errorMessage: 'Failed to register device: $e',
      ));
    }
  }

  Future<void> _onSignedOut(
    ChildAuthSignedOut event,
    Emitter<ChildAuthState> emit,
  ) async {
    emit(state.copyWith(status: ChildAuthStatus.loading));

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      emit(const ChildAuthState(status: ChildAuthStatus.unauthenticated));
    } catch (e) {
      emit(state.copyWith(
        status: ChildAuthStatus.error,
        errorMessage: 'Failed to sign out: $e',
      ));
    }
  }
}
