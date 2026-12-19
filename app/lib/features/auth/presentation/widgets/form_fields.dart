import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../domain/password_policy.dart';
import '../../domain/phone_number.dart';
import '../../domain/registration.dart';

class PhoneField extends StatelessWidget {
  const PhoneField({
    super.key,
    required this.controller,
    required this.label,
    this.optional = false,
  });

  final TextEditingController controller;
  final String label;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      keyboardType: TextInputType.phone,
      textDirection: TextDirection.ltr,
      autofillHints: const [AutofillHints.telephoneNumber],
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return optional ? null : l.required;
        }
        return PhoneNumber.tryParse(value) == null ? l.invalidPhone : null;
      },
    );
  }
}

class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.checkStrength = false,
  });

  final TextEditingController controller;
  final String label;

  /// For new passwords only; existing ones may predate the rule.
  final bool checkStrength;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TextFormField(
      controller: widget.controller,
      obscureText: _hidden,
      decoration: InputDecoration(
        labelText: widget.label,
        suffixIcon: IconButton(
          tooltip: widget.label,
          icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off),
          onPressed: () => setState(() => _hidden = !_hidden),
        ),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return l.required;
        if (widget.checkStrength && !isStrongPassword(value)) {
          return l.weakPassword;
        }
        return null;
      },
    );
  }
}

class RequiredField extends StatelessWidget {
  const RequiredField({
    super.key,
    required this.controller,
    required this.label,
  });

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    decoration: InputDecoration(labelText: label),
    validator: (value) => value == null || value.trim().length < 2
        ? AppLocalizations.of(context).required
        : null,
  );
}

/// Company name, contact number and email, used in register and resubmit.
class CompanyFields extends StatelessWidget {
  const CompanyFields({super.key, required this.controllers});

  final CompanyControllers controllers;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      spacing: 14,
      children: [
        RequiredField(controller: controllers.name, label: l.companyName),
        PhoneField(
          controller: controllers.mobile,
          label: l.companyMobile,
          optional: true,
        ),
        TextFormField(
          controller: controllers.email,
          decoration: InputDecoration(labelText: l.companyEmail),
          keyboardType: TextInputType.emailAddress,
          textDirection: TextDirection.ltr,
          validator: (value) {
            final email = value?.trim() ?? '';
            if (email.isEmpty) return null;
            return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
                ? null
                : l.invalidEmail;
          },
        ),
      ],
    );
  }
}

class CompanyControllers {
  final name = TextEditingController();
  final mobile = TextEditingController();
  final email = TextEditingController();

  CompanyDetails toDetails() {
    final emailText = email.text.trim();
    return CompanyDetails(
      name: name.text.trim(),
      contactMobile: PhoneNumber.tryParse(mobile.text),
      email: emailText.isEmpty ? null : emailText,
    );
  }

  void dispose() {
    name.dispose();
    mobile.dispose();
    email.dispose();
  }
}

/// A full-width button that shows progress while [busy].
class SubmitButton extends StatelessWidget {
  const SubmitButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
    this.danger = false,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return FilledButton(
      style: danger
          ? FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            )
          : null,
      onPressed: busy ? null : onPressed,
      child: busy
          ? const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : Text(label),
    );
  }
}

class ErrorText extends StatelessWidget {
  const ErrorText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(color: Theme.of(context).colorScheme.error),
    textAlign: TextAlign.center,
  );
}
