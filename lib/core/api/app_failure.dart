sealed class AppFailure implements Exception {
  final String message;
  final String? correlationId;

  const AppFailure(this.message, {this.correlationId});
}

class ValidationFailure extends AppFailure {
  final Map<String, List<String>> fields;
  const ValidationFailure(super.message, this.fields, {super.correlationId});
}

class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure(super.message, {super.correlationId});
}

class ForbiddenFailure extends AppFailure {
  const ForbiddenFailure(super.message, {super.correlationId});
}

class NotFoundFailure extends AppFailure {
  const NotFoundFailure(super.message, {super.correlationId});
}

class ConflictFailure extends AppFailure {
  const ConflictFailure(super.message, {super.correlationId});
}

class NetworkFailure extends AppFailure {
  const NetworkFailure(super.message, {super.correlationId});
}

class ServerFailure extends AppFailure {
  const ServerFailure(super.message, {super.correlationId});
}

class RateLimitedFailure extends AppFailure {
  const RateLimitedFailure(super.message, {super.correlationId});
}

class LockedFailure extends AppFailure {
  const LockedFailure(super.message, {super.correlationId});
}
