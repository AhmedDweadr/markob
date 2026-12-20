import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markob/features/locations/domain/get_governorates.dart';
import 'package:markob/features/locations/domain/governorate.dart';
import 'package:markob/features/locations/domain/locations_failure.dart';
import 'package:markob/features/locations/presentation/cubits/locations_cubit.dart';
import 'package:markob/features/locations/presentation/widgets/location_picker.dart';
import 'package:markob/l10n/app_localizations.dart';

import 'locations_test.dart' show FakeLocationsRepository;

void main() {
  late FakeLocationsRepository repository;
  late LocationsCubit cubit;

  setUp(() => repository = FakeLocationsRepository());

  Future<void> open(WidgetTester tester, {String language = 'ar'}) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider(
            create: (_) => cubit = LocationsCubit(GetGovernorates(repository)),
            child: const LocationPicker(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String field, String item) async {
    await tester.tap(find.text(field));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item).last);
    await tester.pumpAndSettle();
  }

  testWidgets('asks the API in the app language', (tester) async {
    await open(tester, language: 'en');
    expect(repository.languages, ['en']);
    expect(find.text('Governorate'), findsOneWidget);
  });

  testWidgets('shows only the centers of the chosen governorate', (
    tester,
  ) async {
    await open(tester);

    await choose(tester, 'المحافظة', 'القاهرة');
    await tester.tap(find.text('المركز'));
    await tester.pumpAndSettle();
    expect(find.text('حلوان'), findsWidgets);
    expect(find.text('مدينة نصر'), findsWidgets);
    await tester.tap(find.text('مدينة نصر').last);
    await tester.pumpAndSettle();

    final state = cubit.state as LocationsLoaded;
    expect(state.governorate?.name, 'القاهرة');
    expect(state.center?.name, 'مدينة نصر');
  });

  testWidgets('says so when a governorate has no centers', (tester) async {
    await open(tester);
    await choose(tester, 'المحافظة', 'مطروح');
    expect(find.text('مفيش مراكز في المحافظة دي لسه'), findsOneWidget);
  });

  testWidgets('the center field waits for a governorate', (tester) async {
    await open(tester);
    DropdownButton<LocationCenter> centerField() =>
        tester.widget(find.byType(DropdownButton<LocationCenter>));

    expect(centerField().onChanged, isNull);
    await choose(tester, 'المحافظة', 'القاهرة');
    expect(centerField().onChanged, isNotNull);
  });

  testWidgets('loads again when the app language changes', (tester) async {
    await open(tester);
    await open(tester, language: 'en');
    expect(repository.languages, ['ar', 'en']);
  });

  testWidgets('a failure shows a retry that loads again', (tester) async {
    repository.failure = const LocationsOffline();
    await open(tester);
    expect(find.text('مفيش اتصال بالإنترنت'), findsOneWidget);

    repository.failure = null;
    await tester.tap(find.text('حاول تاني'));
    await tester.pumpAndSettle();
    expect(find.text('المحافظة'), findsOneWidget);
    expect(repository.languages, ['ar', 'ar']);
  });

  testWidgets('says so when there are no governorates', (tester) async {
    repository.governorates = [];
    await open(tester);
    expect(find.text('مفيش محافظات لسه'), findsOneWidget);
  });
}
