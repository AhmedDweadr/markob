import 'package:flutter_test/flutter_test.dart';
import 'package:markob/features/auth/domain/password_policy.dart';
import 'package:markob/features/auth/domain/phone_number.dart';

void main() {
  group('PhoneNumber', () {
    test('accepts every common way of writing a number', () {
      for (final input in [
        '01012345678',
        '010 1234 5678',
        '010-1234-5678',
        '+201012345678',
        '201012345678',
        '00201012345678',
        '٠١٠١٢٣٤٥٦٧٨',
      ]) {
        expect(
          PhoneNumber.tryParse(input)?.value,
          '+201012345678',
          reason: input,
        );
      }
    });

    test('accepts the four mobile prefixes', () {
      for (final prefix in ['010', '011', '012', '015']) {
        expect(PhoneNumber.tryParse('${prefix}12345678'), isNotNull);
      }
    });

    test('rejects what is not an Egyptian mobile number', () {
      for (final input in [
        '',
        '0101234567',
        '010123456789',
        '01312345678',
        '0221234567',
        '+441012345678',
        'abc',
      ]) {
        expect(PhoneNumber.tryParse(input), isNull, reason: input);
      }
    });
  });

  group('isStrongPassword', () {
    test('needs 8 characters, a letter and a digit', () {
      expect(isStrongPassword('Markob26'), isTrue);
      expect(isStrongPassword('مركوب٢٠٢٦'), isTrue);
      expect(isStrongPassword('Mark26'), isFalse);
      expect(isStrongPassword('onlyletters'), isFalse);
      expect(isStrongPassword('12345678'), isFalse);
    });

    test('Arabic digits do not count as letters', () {
      expect(isStrongPassword('١٢٣٤٥٦٧٨'), isFalse);
    });
  });
}
