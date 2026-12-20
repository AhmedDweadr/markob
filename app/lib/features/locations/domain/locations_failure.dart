import 'package:equatable/equatable.dart';

/// Every way loading locations can fail. The repository throws only these.
sealed class LocationsFailure extends Equatable implements Exception {
  const LocationsFailure();

  @override
  List<Object?> get props => [];
}

final class LocationsOffline extends LocationsFailure {
  const LocationsOffline();
}

/// The server answered with an error or a body that breaks the contract.
/// A 401 or 403 also ends here: the interceptor has already ended the
/// session by then.
final class LocationsServerError extends LocationsFailure {
  const LocationsServerError();
}
