import 'package:equatable/equatable.dart';

import 'phone_number.dart';

enum UserRole { customer, companyAdmin, platformAdmin }

class AuthUser extends Equatable {
  const AuthUser({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.role,
    this.companyId,
  });

  final int id;
  final String fullName;
  final PhoneNumber phone;
  final UserRole role;

  /// Set only for company admins.
  final int? companyId;

  @override
  List<Object?> get props => [id, fullName, phone, role, companyId];
}
