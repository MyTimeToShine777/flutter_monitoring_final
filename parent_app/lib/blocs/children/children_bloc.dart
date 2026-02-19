import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../models/models.dart';
import '../../services/firebase_service.dart';

part 'children_event.dart';
part 'children_state.dart';

class ChildrenBloc extends Bloc<ChildrenEvent, ChildrenState> {
  final FirebaseService _firebaseService;

  ChildrenBloc(this._firebaseService) : super(ChildrenInitial()) {
    on<LoadChildren>(_onLoadChildren);
    on<AddChild>(_onAddChild);
    on<RemoveChild>(_onRemoveChild);
    on<UpdateChildSettings>(_onUpdateChildSettings);
    on<ChildrenUpdated>(_onChildrenUpdated);
  }

  Future<void> _onLoadChildren(LoadChildren event, Emitter<ChildrenState> emit) async {
    emit(ChildrenLoading());
    try {
      await emit.forEach(
        _firebaseService.getChildrenStream(event.parentId),
        onData: (children) => ChildrenLoaded(children),
        onError: (error, _) => ChildrenError(error.toString()),
      );
    } catch (e) {
      emit(ChildrenError(e.toString()));
    }
  }

  Future<void> _onAddChild(AddChild event, Emitter<ChildrenState> emit) async {
    try {
      await _firebaseService.pairDevice(event.deviceCode, event.name);
    } catch (e) {
      emit(ChildrenError(e.toString()));
    }
  }

  Future<void> _onRemoveChild(RemoveChild event, Emitter<ChildrenState> emit) async {
    try {
      await _firebaseService.unpairDevice(event.deviceId);
    } catch (e) {
      emit(ChildrenError(e.toString()));
    }
  }

  Future<void> _onUpdateChildSettings(
    UpdateChildSettings event,
    Emitter<ChildrenState> emit,
  ) async {
    try {
      await _firebaseService.updateDeviceSettings(
        event.deviceId,
        event.settings,
      );
    } catch (e) {
      emit(ChildrenError(e.toString()));
    }
  }

  void _onChildrenUpdated(ChildrenUpdated event, Emitter<ChildrenState> emit) {
    emit(ChildrenLoaded(event.children));
  }
}
