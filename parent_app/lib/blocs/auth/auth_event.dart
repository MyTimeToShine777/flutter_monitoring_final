part of 'auth_bloc.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AppStarted extends AuthEvent {}

class LoggedIn extends AuthEvent {
  final String email;
  final String password;

  const LoggedIn(this.email, this.password);

  @override
  List<Object?> get props => [email, password];
}

class LoggedOut extends AuthEvent {}

class Registered extends AuthEvent {
  final String email;
  final String password;
  final String name;

  const Registered(this.email, this.password, this.name);

  @override
  List<Object?> get props => [email, password, name];
}
