import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../domain/auth_user.dart';
import '../auth_messages.dart';
import '../cubits/auth_cubit.dart';
import 'change_password_screen.dart';
import 'delete_account_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key, required this.user});

  final AuthUser user;

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(l.myAccount)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            title: Text(
              user.fullName,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            subtitle: Text(
              '${user.phone.value}  ·  ${roleText(l, user.role)}',
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.start,
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: Text(l.changePassword),
            onTap: () => _open(context, const ChangePasswordScreen()),
          ),
          const _SignOutTile(),
          ListTile(
            leading: Icon(Icons.delete_outline, color: colors.error),
            title: Text(l.deleteAccount, style: TextStyle(color: colors.error)),
            onTap: () => _open(context, const DeleteAccountScreen()),
          ),
        ],
      ),
    );
  }
}

/// Shows progress, since signing out waits for the server when online.
class _SignOutTile extends StatefulWidget {
  const _SignOutTile();

  @override
  State<_SignOutTile> createState() => _SignOutTileState();
}

class _SignOutTileState extends State<_SignOutTile> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.logout),
    title: Text(AppLocalizations.of(context).signOut),
    trailing: _busy
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : null,
    onTap: _busy
        ? null
        : () {
            setState(() => _busy = true);
            context.read<AuthCubit>().logout();
          },
  );
}
