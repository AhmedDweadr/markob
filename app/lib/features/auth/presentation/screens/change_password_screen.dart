import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_use_cases.dart';
import '../auth_messages.dart';
import '../cubits/form_cubits.dart';
import '../widgets/form_fields.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) =>
          ChangePasswordCubit(ChangePassword(context.read<AuthRepository>())),
      child: BlocConsumer<ChangePasswordCubit, SubmitState<void>>(
        listener: (context, state) {
          if (state is! SubmitDone<void>) return;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l.passwordChanged)));
          Navigator.of(context).pop();
        },
        builder: (context, state) => Scaffold(
          appBar: AppBar(title: Text(l.changePassword)),
          body: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                PasswordField(controller: _current, label: l.currentPassword),
                const SizedBox(height: 14),
                PasswordField(
                  controller: _new,
                  label: l.newPassword,
                  checkStrength: true,
                ),
                const SizedBox(height: 14),
                if (state case SubmitFailed(:final failure))
                  ErrorText(failureText(l, failure)),
                const SizedBox(height: 14),
                SubmitButton(
                  label: l.save,
                  busy: state is Submitting,
                  onPressed: () {
                    if (!_form.currentState!.validate()) return;
                    context.read<ChangePasswordCubit>().submit(
                      current: _current.text,
                      newPassword: _new.text,
                    );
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
