part of 'children_bloc.dart';

abstract class ChildrenEvent extends Equatable {
  const ChildrenEvent();

  @override
  List<Object?> get props => [];
}

class LoadChildren extends ChildrenEvent {
  final String parentId;

  const LoadChildren(this.parentId);

  @override
  List<Object?> get props => [parentId];
}

class AddChild extends ChildrenEvent {
  final String deviceCode;
  final String name;

  const AddChild(this.deviceCode, this.name);

  @override
  List<Object?> get props => [deviceCode, name];
}

class RemoveChild extends ChildrenEvent {
  final String deviceId;

  const RemoveChild(this.deviceId);

  @override
  List<Object?> get props => [deviceId];
}

class UpdateChildSettings extends ChildrenEvent {
  final String deviceId;
  final Map<String, dynamic> settings;

  const UpdateChildSettings(this.deviceId, this.settings);

  @override
  List<Object?> get props => [deviceId, settings];
}

class ChildrenUpdated extends ChildrenEvent {
  final List<ChildDevice> children;

  const ChildrenUpdated(this.children);

  @override
  List<Object?> get props => [children];
}
