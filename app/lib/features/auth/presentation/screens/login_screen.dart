import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../domain/auth_failure.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_use_cases.dart';
import '../../domain/auth_user.dart';
import '../../domain/phone_number.dart';
import '../auth_messages.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/form_cubits.dart';
import '../widgets/auth_layout.dart';
import '../widgets/form_fields.dart';
import 'forgot_password_screen.dart';
import 'pending_screen.dart';
import 'register_screen.dart';
import 'rejected_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.notice});

  /// Why the last session ended, shown above the form.
  final AuthFailure? notice;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _password = TextEditingController();

  /// What was sent, since the fields may change while waiting.
  PhoneNumber? _sentPhone;
  String _sentPassword = '';

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit(LoginCubit cubit) {
    if (!_form.currentState!.validate()) return;
    _sentPhone = PhoneNumber.tryParse(_phone.text);
    _sentPassword = _password.text;
    cubit.submit(_sentPhone!, _sentPassword);
  }

  void _onState(BuildContext context, SubmitState<AuthUser> state) {
    switch (state) {
      case SubmitDone(:final value):
        context.read<AuthCubit>().signedIn(value);
      case SubmitFailed(failure: PendingApproval()):
        _open(context, const PendingScreen());
      case SubmitFailed(failure: ApplicationRejected(:final reason)):
        _open(
          context,
          RejectedScreen(
            reason: reason,
            phone: _sentPhone!,
            password: _sentPassword,
          ),
        );
      default:
    }
  }

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) => LoginCubit(Login(context.read<AuthRepository>())),
      child: BlocConsumer<LoginCubit, SubmitState<AuthUser>>(
        listener: _onState,
        builder: (context, state) => Form(
          key: _form,
          child: AuthLayout(
            title: l.signIn,
            children: [
              if (widget.notice case final notice?)
                ErrorText(failureText(l, notice)),
              PhoneField(controller: _phone, label: l.mobile),
              PasswordField(controller: _password, label: l.password),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => _open(context, const ForgotPasswordScreen()),
                  child: Text(l.forgotPassword),
                ),
              ),
              if (state case SubmitFailed(:final failure)
                  when failure is! PendingApproval &&
                      failure is! ApplicationRejected)
                ErrorText(failureText(l, failure)),
              SubmitButton(
                label: l.signIn,
                busy: state is Submitting,
                onPressed: () => _submit(context.read<LoginCubit>()),
              ),
              OutlinedButton(
                onPressed: () => _open(context, const RegisterScreen()),
                child: Text(l.createAccount),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
