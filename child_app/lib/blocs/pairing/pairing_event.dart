import 'package:equatable/equatable.dart';

abstract class PairingEvent extends Equatable {
  const PairingEvent();

  @override
  List<Object?> get props => [];
}

class PairingCodeGenerated extends PairingEvent {
  final String deviceId;

  const PairingCodeGenerated({required this.deviceId});

  @override
  List<Object?> get props => [deviceId];
}

class PairingStatusChecked extends PairingEvent {
  final String deviceId;

  const PairingStatusChecked({required this.deviceId});

  @override
  List<Object?> get props => [deviceId];
}

class PairingCompleted extends PairingEvent {
  final String parentId;

  const PairingCompleted({required this.parentId});

  @override
  List<Object?> get props => [parentId];
}

class PairingCancelled extends PairingEvent {
  const PairingCancelled();
}
