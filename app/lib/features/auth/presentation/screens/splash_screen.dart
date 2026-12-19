import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../cubits/auth_cubit.dart';
import '../widgets/form_fields.dart';

/// Shown while the saved session is checked, with a retry when that fails.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, this.failed = false});

  final bool failed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 24,
            children: [
              Text(
                l.appName,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              if (failed) ...[
                ErrorText(l.networkFailure),
                OutlinedButton(
                  onPressed: () => context.read<AuthCubit>().restore(),
                  child: Text(l.retry),
                ),
              ] else
                const CircularProgressIndicator(),
            ],
          ),
        ),
      ),
    );
  }
}
