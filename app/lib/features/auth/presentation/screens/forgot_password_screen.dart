import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../widgets/auth_layout.dart';

class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AuthLayout(
      title: l.forgotPassword,
      children: [Text(l.forgotPasswordBody)],
    );
  }
}
