import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/get_governorates.dart';
import '../../domain/governorate.dart';
import '../../domain/locations_failure.dart';

sealed class LocationsState extends Equatable {
  const LocationsState();

  @override
  List<Object?> get props => [];
}

final class LocationsInitial extends LocationsState {
  const LocationsInitial();
}

final class LocationsLoading extends LocationsState {
  const LocationsLoading();
}

final class LocationsFailed extends LocationsState {
  const LocationsFailed(this.failure);

  final LocationsFailure failure;

  @override
  List<Object?> get props => [failure];
}

final class LocationsEmpty extends LocationsState {
  const LocationsEmpty();
}

/// [center] is always one of [governorate]'s centers.
final class LocationsLoaded extends LocationsState {
  const LocationsLoaded(this.governorates, {this.governorate, this.center});

  final List<Governorate> governorates;
  final Governorate? governorate;
  final LocationCenter? center;

  @override
  List<Object?> get props => [governorates, governorate, center];
}

/// Loads the governorates, then holds the chosen governorate and center.
class LocationsCubit extends Cubit<LocationsState> {
  LocationsCubit(this._getGovernorates) : super(const LocationsInitial());

  final GetGovernorates _getGovernorates;

  Future<void> load(String languageCode) async {
    if (state is LocationsLoading) return;
    emit(const LocationsLoading());
    try {
      final governorates = await _getGovernorates(languageCode);
      if (isClosed) return;
      emit(
        governorates.isEmpty
            ? const LocationsEmpty()
            : LocationsLoaded(governorates),
      );
    } on LocationsFailure catch (failure) {
      if (!isClosed) emit(LocationsFailed(failure));
    }
  }

  /// Clears the center, because it belonged to the previous governorate.
  void selectGovernorate(Governorate governorate) {
    if (state case LocationsLoaded(:final governorates)) {
      emit(LocationsLoaded(governorates, governorate: governorate));
    }
  }

  void selectCenter(LocationCenter center) {
    if (state case LocationsLoaded(
      :final governorates,
      :final governorate?,
    ) when governorate.centers.contains(center)) {
      emit(
        LocationsLoaded(governorates, governorate: governorate, center: center),
      );
    }
  }
}
