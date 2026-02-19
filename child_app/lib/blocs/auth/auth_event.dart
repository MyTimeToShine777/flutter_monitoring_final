import 'package:equatable/equatable.dart';

abstract class ChildAuthEvent extends Equatable {
  const ChildAuthEvent();

  @override
  List<Object?> get props => [];
}

class ChildAuthCheckRequested extends ChildAuthEvent {
  const ChildAuthCheckRequested();
}

class ChildAuthDeviceRegistered extends ChildAuthEvent {
  final String deviceName;
  final String deviceModel;

  const ChildAuthDeviceRegistered({
    required this.deviceName,
    required this.deviceModel,
  });

  @override
  List<Object?> get props => [deviceName, deviceModel];
}

class ChildAuthSignedOut extends ChildAuthEvent {
  const ChildAuthSignedOut();
}
