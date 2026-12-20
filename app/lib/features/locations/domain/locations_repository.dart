import 'governorate.dart';

/// Throws [LocationsFailure] when it fails.
abstract interface class LocationsRepository {
  /// Every governorate with its centers, names in [languageCode] (`ar` or
  /// `en`).
  Future<List<Governorate>> getGovernorates(String languageCode);
}
