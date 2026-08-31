import 'package:equatable/equatable.dart';

/// Base type for all recoverable failures surfaced from the data layer to
/// the presentation layer. Kept intentionally small and serialisable so
/// BLoCs can display meaningful messages without leaking storage details.
abstract class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];

  @override
  String toString() => message;
}

/// Raised when a local (Hive) storage operation fails.
class StorageFailure extends Failure {
  const StorageFailure([super.message = 'Something went wrong. Please try again.']);
}

/// Raised when a requested entity cannot be located.
class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'The requested item could not be found.']);
}

/// Raised when caller-supplied data fails validation before being
/// persisted.
class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// A lightweight Result-style wrapper avoiding throwing exceptions across
/// layer boundaries. Repositories that can fail in an expected way return
/// this instead of throwing, while genuinely unexpected errors are still
/// caught and converted to a [StorageFailure] by the caller.
class RepositoryException implements Exception {
  RepositoryException(this.failure);

  final Failure failure;

  @override
  String toString() => failure.message;
}
