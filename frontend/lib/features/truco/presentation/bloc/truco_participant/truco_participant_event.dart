import 'package:equatable/equatable.dart';

abstract class TrucoParticipantEvent extends Equatable {
  const TrucoParticipantEvent();

  @override
  List<Object?> get props => [];
}

class FetchTrucoParticipantsEvent extends TrucoParticipantEvent {
  const FetchTrucoParticipantsEvent();
}

class CreateTrucoParticipantEvent extends TrucoParticipantEvent {
  final String name;
  final String? email;

  const CreateTrucoParticipantEvent(this.name, {this.email});

  @override
  List<Object?> get props => [name, email];
}

class UpdateTrucoParticipantEvent extends TrucoParticipantEvent {
  final String id;
  final String name;

  /// Null or blank clears the email.
  final String? email;

  const UpdateTrucoParticipantEvent(this.id, this.name, {this.email});

  @override
  List<Object?> get props => [id, name, email];
}

class DeleteTrucoParticipantEvent extends TrucoParticipantEvent {
  final String id;

  const DeleteTrucoParticipantEvent(this.id);

  @override
  List<Object?> get props => [id];
}

class CheckTrucoAdminStatusEvent extends TrucoParticipantEvent {
  const CheckTrucoAdminStatusEvent();
}
