import 'package:equatable/equatable.dart';

class Governorate extends Equatable {
  const Governorate({
    required this.id,
    required this.name,
    required this.centers,
  });

  final int id;

  /// In the language the governorates were requested in.
  final String name;
  final List<LocationCenter> centers;

  @override
  List<Object?> get props => [id, name, centers];
}

/// A center (CENTERS row). Not named `Center`, which is a Flutter widget.
class LocationCenter extends Equatable {
  const LocationCenter({required this.id, required this.name});

  final int id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}
