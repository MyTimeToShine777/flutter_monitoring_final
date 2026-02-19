import 'package:equatable/equatable.dart';

enum PairingStatus {
  initial,
  generatingCode,
  waitingForPairing,
  paired,
  error,
}

class PairingState extends Equatable {
  final PairingStatus status;
  final String? pairingCode;
  final String? parentId;
  final String? errorMessage;
  final DateTime? codeExpiryTime;

  const PairingState({
    this.status = PairingStatus.initial,
    this.pairingCode,
    this.parentId,
    this.errorMessage,
    this.codeExpiryTime,
  });

  PairingState copyWith({
    PairingStatus? status,
    String? pairingCode,
    String? parentId,
    String? errorMessage,
    DateTime? codeExpiryTime,
  }) {
    return PairingState(
      status: status ?? this.status,
      pairingCode: pairingCode ?? this.pairingCode,
      parentId: parentId ?? this.parentId,
      errorMessage: errorMessage,
      codeExpiryTime: codeExpiryTime ?? this.codeExpiryTime,
    );
  }

  @override
  List<Object?> get props => [
        status,
        pairingCode,
        parentId,
        errorMessage,
        codeExpiryTime,
      ];
}
