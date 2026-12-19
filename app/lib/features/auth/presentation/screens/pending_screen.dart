import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../widgets/auth_layout.dart';

/// A company admin whose application is waiting for review.
class PendingScreen extends StatelessWidget {
  const PendingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AuthLayout(
      title: l.pendingTitle,
      children: [
        Text(l.pendingBody),
        OutlinedButton(
          onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
          child: Text(l.backToSignIn),
        ),
      ],
    );
  }
}
