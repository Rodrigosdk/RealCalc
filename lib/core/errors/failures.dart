import 'package:equatable/equatable.dart';

import '../seed_works/error.dart';

sealed class Failure extends Equatable {
  final List<ErrorMessages> message;

  const Failure({required this.message});

  @override
  List<Object?> get props {
    return [message];
  }
}

class ValidationFailure extends Failure {
  const ValidationFailure({required super.message});
}
