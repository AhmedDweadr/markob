import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_use_cases.dart';
import '../../domain/phone_number.dart';
import '../auth_messages.dart';
import '../cubits/form_cubits.dart';
import '../widgets/auth_layout.dart';
import '../widgets/form_fields.dart';
import 'pending_screen.dart';

/// A rejected company application, with the reason and a form to resend it.
class RejectedScreen extends StatefulWidget {
  const RejectedScreen({
    super.key,
    required this.reason,
    required this.phone,
    required this.password,
  });

  final String? reason;

  /// What the admin signed in with; the server needs it to resend.
  final PhoneNumber phone;
  final String password;

  @override
  State<RejectedScreen> createState() => _RejectedScreenState();
}

class _RejectedScreenState extends State<RejectedScreen> {
  final _form = GlobalKey<FormState>();
  final _company = CompanyControllers();

  @override
  void dispose() {
    _company.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) =>
          ResubmitCubit(ResubmitApplication(context.read<AuthRepository>())),
      child: BlocConsumer<ResubmitCubit, SubmitState<void>>(
        listener: (context, state) {
          if (state is SubmitDone<void>) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const PendingScreen()),
            );
          }
        },
        builder: (context, state) => Form(
          key: _form,
          child: AuthLayout(
            title: l.rejectedTitle,
            children: [
              if (widget.reason case final reason?)
                Text(l.rejectedReason(reason)),
              CompanyFields(controllers: _company),
              if (state case SubmitFailed(:final failure))
                ErrorText(failureText(l, failure)),
              SubmitButton(
                label: l.resubmit,
                busy: state is Submitting,
                onPressed: () {
                  if (!_form.currentState!.validate()) return;
                  context.read<ResubmitCubit>().submit(
                    phone: widget.phone,
                    password: widget.password,
                    company: _company.toDetails(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
