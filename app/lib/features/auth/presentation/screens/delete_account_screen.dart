import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_use_cases.dart';
import '../auth_messages.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/form_cubits.dart';
import '../widgets/form_fields.dart';

class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) =>
          DeleteAccountCubit(DeleteAccount(context.read<AuthRepository>())),
      child: BlocConsumer<DeleteAccountCubit, SubmitState<void>>(
        listener: (context, state) {
          if (state is SubmitDone<void>) context.read<AuthCubit>().signedOut();
        },
        builder: (context, state) => Scaffold(
          appBar: AppBar(title: Text(l.deleteAccount)),
          body: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(l.deleteAccountBody),
                const SizedBox(height: 14),
                PasswordField(controller: _password, label: l.password),
                const SizedBox(height: 14),
                if (state case SubmitFailed(:final failure))
                  ErrorText(failureText(l, failure)),
                const SizedBox(height: 14),
                SubmitButton(
                  label: l.deleteAccountConfirm,
                  danger: true,
                  busy: state is Submitting,
                  onPressed: () {
                    if (!_form.currentState!.validate()) return;
                    context.read<DeleteAccountCubit>().submit(_password.text);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
