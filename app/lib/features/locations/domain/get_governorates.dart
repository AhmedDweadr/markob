import 'governorate.dart';
import 'locations_repository.dart';

class GetGovernorates {
  const GetGovernorates(this._repository);
  final LocationsRepository _repository;

  Future<List<Governorate>> call(String languageCode) =>
      _repository.getGovernorates(languageCode);
}
