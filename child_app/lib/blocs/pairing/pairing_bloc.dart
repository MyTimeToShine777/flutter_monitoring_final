import 'dart:async';
import 'dart:math';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'pairing_event.dart';
import 'pairing_state.dart';

class PairingBloc extends Bloc<PairingEvent, PairingState> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription<DocumentSnapshot>? _pairingSubscription;

  PairingBloc() : super(const PairingState()) {
    on<PairingCodeGenerated>(_onCodeGenerated);
    on<PairingStatusChecked>(_onStatusChecked);
    on<PairingCompleted>(_onPairingCompleted);
    on<PairingCancelled>(_onPairingCancelled);
  }

  Future<void> _onCodeGenerated(
    PairingCodeGenerated event,
    Emitter<PairingState> emit,
  ) async {
    emit(state.copyWith(status: PairingStatus.generatingCode));

    try {
      // Generate 6-digit pairing code
      final pairingCode = _generatePairingCode();
      final expiryTime = DateTime.now().add(const Duration(minutes: 10));

      // Store pairing request in Firestore with timeout
      await _firestore.collection('pairing_requests').doc(pairingCode).set({
        'device_id': event.deviceId,
        'status': 'waiting',
        'created_at': FieldValue.serverTimestamp(),
        'expires_at': Timestamp.fromDate(expiryTime),
      }).timeout(const Duration(seconds: 10), onTimeout: () {
        throw TimeoutException(
            'Connection to Firestore timed out. Please check your internet or Firebase Security Rules.');
      });

      emit(state.copyWith(
        status: PairingStatus.waitingForPairing,
        pairingCode: pairingCode,
        codeExpiryTime: expiryTime,
      ));

      // Start listening for pairing completion
      _listenForPairingCompletion(pairingCode);
    } catch (e) {
      emit(state.copyWith(
        status: PairingStatus.error,
        errorMessage: 'Failed to generate pairing code: $e',
      ));
    }
  }

  Future<void> _onStatusChecked(
    PairingStatusChecked event,
    Emitter<PairingState> emit,
  ) async {
    try {
      final doc =
          await _firestore.collection('devices').doc(event.deviceId).get();

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        final parentId = data['parent_id'] as String?;

        if (parentId != null && parentId.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('is_paired', true);
          await prefs.setString('parent_id', parentId);

          emit(state.copyWith(
            status: PairingStatus.paired,
            parentId: parentId,
          ));
        }
      }
    } catch (e) {
      emit(state.copyWith(
        errorMessage: 'Failed to check pairing status: $e',
      ));
    }
  }

  Future<void> _onPairingCompleted(
    PairingCompleted event,
    Emitter<PairingState> emit,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('is_paired', true);
      await prefs.setString('parent_id', event.parentId);

      _pairingSubscription?.cancel();

      // *** FIX: Update device document in Firestore ***
      final deviceId = prefs.getString('device_id');
      if (deviceId != null) {
        await _firestore.collection('devices').doc(deviceId).update({
          'parentId': event.parentId,
          'status': 'active',
        });
      }

      emit(state.copyWith(
        status: PairingStatus.paired,
        parentId: event.parentId,
      ));
    } catch (e) {
      emit(state.copyWith(
        errorMessage: 'Failed to complete pairing: $e',
      ));
    }
  }

  Future<void> _onPairingCancelled(
    PairingCancelled event,
    Emitter<PairingState> emit,
  ) async {
    _pairingSubscription?.cancel();

    if (state.pairingCode != null) {
      await _firestore
          .collection('pairing_requests')
          .doc(state.pairingCode)
          .delete();
    }

    emit(const PairingState());
  }

  String _generatePairingCode() {
    final random = Random();
    return (100000 + random.nextInt(900000)).toString();
  }

  void _listenForPairingCompletion(String pairingCode) {
    _pairingSubscription?.cancel();
    _pairingSubscription = _firestore
        .collection('pairing_requests')
        .doc(pairingCode)
        .snapshots()
        .listen((snapshot) async {
      if (snapshot.exists) {
        final data = snapshot.data() as Map<String, dynamic>;
        final status = data['status'] as String?;

        if (status == 'completed') {
          final parentId = data['parent_id'] as String?;
          if (parentId != null) {
            add(PairingCompleted(parentId: parentId));
          }
        }
      }
    });
  }

  @override
  Future<void> close() {
    _pairingSubscription?.cancel();
    return super.close();
  }
}
