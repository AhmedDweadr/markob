import 'package:dio/dio.dart';

import '../domain/governorate.dart';
import '../domain/locations_failure.dart';
import '../domain/locations_repository.dart';
import 'locations_json.dart';

class LocationsRepositoryImpl implements LocationsRepository {
  const LocationsRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<Governorate>> getGovernorates(String languageCode) async {
    try {
      final res = await _dio.get<List<dynamic>>(
        '/governorates',
        options: Options(headers: {'Accept-Language': languageCode}),
      );
      return governoratesFromJson(res.data!);
    } on DioException catch (e) {
      throw e.response == null
          ? const LocationsOffline()
          : const LocationsServerError();
    } on TypeError {
      // The server sent a body that does not match the contract.
      throw const LocationsServerError();
    }
  }
}
