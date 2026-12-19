import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_use_cases.dart';
import '../../domain/auth_user.dart';
import '../../domain/phone_number.dart';
import '../../domain/registration.dart';
import '../auth_messages.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/form_cubits.dart';
import '../widgets/auth_layout.dart';
import '../widgets/form_fields.dart';
import 'pending_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _company = CompanyControllers();
  var _role = UserRole.customer;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    _company.dispose();
    super.dispose();
  }

  void _submit(RegisterCubit cubit) {
    if (!_form.currentState!.validate()) return;
    final phone = PhoneNumber.tryParse(_phone.text)!;
    if (_role == UserRole.customer) {
      cubit.registerCustomer(
        CustomerRegistration(
          fullName: _name.text.trim(),
          phone: phone,
          password: _password.text,
        ),
      );
    } else {
      cubit.apply(
        CompanyApplication(
          fullName: _name.text.trim(),
          phone: phone,
          password: _password.text,
          company: _company.toDetails(),
        ),
      );
    }
  }

  void _onState(BuildContext context, SubmitState<AuthUser?> state) {
    if (state is! SubmitDone<AuthUser?>) return;
    if (state.value case final user?) {
      context.read<AuthCubit>().signedIn(user);
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const PendingScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) {
        final repository = context.read<AuthRepository>();
        return RegisterCubit(
          RegisterCustomer(repository),
          ApplyAsCompanyAdmin(repository),
        );
      },
      child: BlocConsumer<RegisterCubit, SubmitState<AuthUser?>>(
        listener: _onState,
        builder: (context, state) => Form(
          key: _form,
          child: AuthLayout(
            title: l.createAccount,
            children: [
              SegmentedButton<UserRole>(
                segments: [
                  ButtonSegment(
                    value: UserRole.customer,
                    label: Text(l.customer),
                  ),
                  ButtonSegment(
                    value: UserRole.companyAdmin,
                    label: Text(l.companyAdmin),
                  ),
                ],
                selected: {_role},
                onSelectionChanged: (roles) =>
                    setState(() => _role = roles.single),
              ),
              RequiredField(controller: _name, label: l.fullName),
              PhoneField(controller: _phone, label: l.mobile),
              PasswordField(
                controller: _password,
                label: l.password,
                checkStrength: true,
              ),
              if (_role == UserRole.companyAdmin)
                CompanyFields(controllers: _company),
              FormField<bool>(
                initialValue: false,
                validator: (accepted) =>
                    accepted == true ? null : l.termsRequired,
                builder: (field) => CheckboxListTile(
                  value: field.value,
                  onChanged: field.didChange,
                  title: Text(l.acceptTerms),
                  subtitle: field.hasError ? ErrorText(field.errorText!) : null,
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              if (state case SubmitFailed(:final failure))
                ErrorText(failureText(l, failure)),
              SubmitButton(
                label: _role == UserRole.customer
                    ? l.createAccount
                    : l.sendApplication,
                busy: state is Submitting,
                onPressed: () => _submit(context.read<RegisterCubit>()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
