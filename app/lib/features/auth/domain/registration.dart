import 'phone_number.dart';

class CustomerRegistration {
  const CustomerRegistration({
    required this.fullName,
    required this.phone,
    required this.password,
  });

  final String fullName;
  final PhoneNumber phone;
  final String password;
}

/// The company part of a company admin's application.
class CompanyDetails {
  const CompanyDetails({required this.name, this.contactMobile, this.email});

  final String name;
  final PhoneNumber? contactMobile;
  final String? email;
}

class CompanyApplication {
  const CompanyApplication({
    required this.fullName,
    required this.phone,
    required this.password,
    required this.company,
  });

  final String fullName;
  final PhoneNumber phone;
  final String password;
  final CompanyDetails company;
}
