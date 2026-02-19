import 'package:equatable/equatable.dart';

enum ChildAuthStatus {
  initial,
  loading,
  unauthenticated,
  authenticated,
  error,
}

class ChildAuthState extends Equatable {
  final ChildAuthStatus status;
  final String? deviceId;
  final String? errorMessage;
  final bool isPaired;

  const ChildAuthState({
    this.status = ChildAuthStatus.initial,
    this.deviceId,
    this.errorMessage,
    this.isPaired = false,
  });

  ChildAuthState copyWith({
    ChildAuthStatus? status,
    String? deviceId,
    String? errorMessage,
    bool? isPaired,
  }) {
    return ChildAuthState(
      status: status ?? this.status,
      deviceId: deviceId ?? this.deviceId,
      errorMessage: errorMessage,
      isPaired: isPaired ?? this.isPaired,
    );
  }

  @override
  List<Object?> get props => [status, deviceId, errorMessage, isPaired];
}
