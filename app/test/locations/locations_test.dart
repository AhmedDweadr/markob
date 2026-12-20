import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markob/core/network/api_client.dart';
import 'package:markob/core/session/session_events.dart';
import 'package:markob/core/session/tokens.dart';
import 'package:markob/features/locations/data/locations_repository_impl.dart';
import 'package:markob/features/locations/domain/get_governorates.dart';
import 'package:markob/features/locations/domain/governorate.dart';
import 'package:markob/features/locations/domain/locations_failure.dart';
import 'package:markob/features/locations/domain/locations_repository.dart';
import 'package:markob/features/locations/presentation/cubits/locations_cubit.dart';

import '../support/fakes.dart';

const helwan = LocationCenter(id: 1, name: 'حلوان');
const nasrCity = LocationCenter(id: 2, name: 'مدينة نصر');
const cairo = Governorate(id: 1, name: 'القاهرة', centers: [helwan, nasrCity]);
const matrouh = Governorate(id: 2, name: 'مطروح', centers: []);

/// A repository whose answers each test sets.
class FakeLocationsRepository implements LocationsRepository {
  List<Governorate> governorates = [cairo, matrouh];
  LocationsFailure? failure;
  final languages = <String>[];

  @override
  Future<List<Governorate>> getGovernorates(String languageCode) async {
    languages.add(languageCode);
    if (failure case final f?) throw f;
    return governorates;
  }
}

void main() {
  group('LocationsRepositoryImpl', () {
    late FakeServer server;
    late LocationsRepositoryImpl repository;

    setUp(() {
      server = FakeServer((_) async => const Reply(200, []));
      final dio = createApiClient(
        baseUrl: 'http://test',
        tokens: MemoryTokens(
          const Tokens(access: 'access', refresh: 'refresh'),
        ),
        events: SessionEvents(),
        adapter: server,
      );
      repository = LocationsRepositoryImpl(dio);
    });

    void replyWith(int status, [Object? body]) =>
        server.handler = (_) async => Reply(status, body);

    for (final (language, governorate, center) in [
      ('ar', 'القاهرة', 'حلوان'),
      ('en', 'Cairo', 'Helwan'),
    ]) {
      test('reads the $language example of the contract', () async {
        replyWith(
          200,
          Contract.exampleValue('/governorates', 'get', 200, language),
        );

        final governorates = await repository.getGovernorates(language);

        expect(governorates.single.name, governorate);
        expect(governorates.single.centers.first, isA<LocationCenter>());
        expect(governorates.single.centers.first.name, center);
        final sent = server.requests.single;
        expect(sent.path, '/governorates');
        expect(sent.headers['Accept-Language'], language);
        expect(sent.headers['Authorization'], 'Bearer access');
      });
    }

    test('no connection is LocationsOffline', () async {
      server.offline = true;
      expect(
        repository.getGovernorates('ar'),
        throwsA(const LocationsOffline()),
      );
    });

    test('an error reply is LocationsServerError', () async {
      replyWith(500, {'code': 'INTERNAL_ERROR', 'message': 'x'});
      expect(
        repository.getGovernorates('ar'),
        throwsA(const LocationsServerError()),
      );
    });

    test('a body that breaks the contract is LocationsServerError', () async {
      replyWith(200, [
        {'id': '1', 'name': 'القاهرة', 'centers': []},
      ]);
      expect(
        repository.getGovernorates('ar'),
        throwsA(const LocationsServerError()),
      );
    });
  });

  test('GetGovernorates passes the language to the repository', () async {
    final repository = FakeLocationsRepository();
    expect(await GetGovernorates(repository)('en'), [cairo, matrouh]);
    expect(repository.languages, ['en']);
  });

  group('LocationsCubit', () {
    late FakeLocationsRepository repository;

    setUp(() => repository = FakeLocationsRepository());

    LocationsCubit build() => LocationsCubit(GetGovernorates(repository));

    blocTest<LocationsCubit, LocationsState>(
      'loads the governorates',
      build: build,
      act: (cubit) => cubit.load('ar'),
      expect: () => const [
        LocationsLoading(),
        LocationsLoaded([cairo, matrouh]),
      ],
    );

    blocTest<LocationsCubit, LocationsState>(
      'is empty when there are no governorates',
      setUp: () => repository.governorates = [],
      build: build,
      act: (cubit) => cubit.load('ar'),
      expect: () => const [LocationsLoading(), LocationsEmpty()],
    );

    blocTest<LocationsCubit, LocationsState>(
      'reports the failure, and a retry can succeed',
      setUp: () => repository.failure = const LocationsOffline(),
      build: build,
      act: (cubit) async {
        await cubit.load('ar');
        repository.failure = null;
        await cubit.load('ar');
      },
      expect: () => const [
        LocationsLoading(),
        LocationsFailed(LocationsOffline()),
        LocationsLoading(),
        LocationsLoaded([cairo, matrouh]),
      ],
    );

    blocTest<LocationsCubit, LocationsState>(
      'a new governorate clears the chosen center',
      build: build,
      seed: () => const LocationsLoaded(
        [cairo, matrouh],
        governorate: cairo,
        center: helwan,
      ),
      act: (cubit) => cubit.selectGovernorate(matrouh),
      expect: () => const [
        LocationsLoaded([cairo, matrouh], governorate: matrouh),
      ],
    );

    blocTest<LocationsCubit, LocationsState>(
      'takes a center of the chosen governorate only',
      build: build,
      seed: () => const LocationsLoaded([cairo, matrouh], governorate: cairo),
      act: (cubit) => cubit
        ..selectCenter(const LocationCenter(id: 99, name: 'برة'))
        ..selectCenter(nasrCity),
      expect: () => const [
        LocationsLoaded([cairo, matrouh], governorate: cairo, center: nasrCity),
      ],
    );

    blocTest<LocationsCubit, LocationsState>(
      'takes no center before a governorate',
      build: build,
      seed: () => const LocationsLoaded([cairo, matrouh]),
      act: (cubit) => cubit.selectCenter(helwan),
      expect: () => const <LocationsState>[],
    );
  });
}
