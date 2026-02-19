import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../services/firebase_service.dart';
import '../../services/firestore_seeder.dart'; // Add this import

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final FirebaseService _firebaseService;

  AuthBloc(this._firebaseService) : super(AuthInitial()) {
    on<AppStarted>(_onAppStarted);
    on<LoggedIn>(_onLoggedIn);
    on<LoggedOut>(_onLoggedOut);
    on<Registered>(_onRegistered);
  }

  Future<void> _onAppStarted(AppStarted event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final user = _firebaseService.getCurrentUser();
      if (user != null) {
        emit(Authenticated(user.uid, user.email ?? '', user.displayName ?? ''));
      } else {
        emit(Unauthenticated());
      }
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onLoggedIn(LoggedIn event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final user = await _firebaseService.signInWithEmailAndPassword(
        event.email,
        event.password,
      );
      emit(Authenticated(user.uid, user.email ?? '', user.displayName ?? ''));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onRegistered(Registered event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final user = await _firebaseService.registerWithEmailAndPassword(
        event.email,
        event.password,
        event.name,
      );

      // Seed initial data for new users
      try {
        await FirestoreSeeder.seed();
      } catch (e) {
        print(
            'Seeding failed: $e'); // Don't block registration on seeding error
      }

      emit(Authenticated(user.uid, user.email ?? '', user.displayName ?? ''));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onLoggedOut(LoggedOut event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      await _firebaseService.signOut();
      emit(Unauthenticated());
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }
}
