import '../domain/governorate.dart';

typedef Json = Map<String, dynamic>;

/// The `Governorate` array of the contract.
List<Governorate> governoratesFromJson(List<dynamic> json) => [
  for (final g in json.cast<Json>())
    Governorate(
      id: g['id'] as int,
      name: g['name'] as String,
      centers: [
        for (final c in (g['centers'] as List).cast<Json>())
          LocationCenter(id: c['id'] as int, name: c['name'] as String),
      ],
    ),
];
