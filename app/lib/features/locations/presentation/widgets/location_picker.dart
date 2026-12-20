import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../domain/governorate.dart';
import '../../domain/locations_failure.dart';
import '../cubits/locations_cubit.dart';

/// Governorate first, then only its centers. Needs a [LocationsCubit]
/// above it:
///
/// ```dart
/// BlocProvider(
///   create: (_) => LocationsCubit(GetGovernorates(repository)),
///   child: const LocationPicker(),
/// )
/// ```
///
/// The choice is read from the cubit's [LocationsLoaded] state.
class LocationPicker extends StatefulWidget {
  const LocationPicker({super.key});

  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  String? _language;

  /// Loads in the app language, and again when the language changes,
  /// because the names come from the server in one language.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = Localizations.localeOf(context).languageCode;
    if (language == _language) return;
    _language = language;
    context.read<LocationsCubit>().load(language);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cubit = context.read<LocationsCubit>();
    return BlocBuilder<LocationsCubit, LocationsState>(
      builder: (context, state) => switch (state) {
        LocationsInitial() ||
        LocationsLoading() => const Center(child: CircularProgressIndicator()),
        LocationsFailed(:final failure) => Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            Text(
              switch (failure) {
                LocationsOffline() => l.networkFailure,
                LocationsServerError() => l.serverFailure,
              },
              style: TextStyle(color: Theme.of(context).colorScheme.error),
              textAlign: TextAlign.center,
            ),
            OutlinedButton(
              onPressed: () => cubit.load(_language!),
              child: Text(l.retry),
            ),
          ],
        ),
        LocationsEmpty() => Text(l.noGovernorates, textAlign: TextAlign.center),
        LocationsLoaded(:final governorates, :final governorate) => Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            DropdownButtonFormField<Governorate>(
              initialValue: governorate,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.governorate),
              items: [
                for (final g in governorates)
                  DropdownMenuItem(value: g, child: Text(g.name)),
              ],
              onChanged: (g) => cubit.selectGovernorate(g!),
            ),
            DropdownButtonFormField<LocationCenter>(
              // A new governorate starts a new, empty center field.
              key: ValueKey(governorate?.id),
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l.center,
                helperText: governorate != null && governorate.centers.isEmpty
                    ? l.noCenters
                    : null,
              ),
              items: [
                for (final c in governorate?.centers ?? <LocationCenter>[])
                  DropdownMenuItem(value: c, child: Text(c.name)),
              ],
              // Disabled until a governorate is chosen.
              onChanged: governorate == null
                  ? null
                  : (c) => cubit.selectCenter(c!),
            ),
          ],
        ),
      },
    );
  }
}
