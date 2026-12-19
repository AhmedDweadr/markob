/// An Egyptian mobile number in E.164 form, such as +201012345678.
extension type const PhoneNumber._(String value) {
  /// Accepts 010..., 2010..., +2010..., 002010..., spaces, dashes and
  /// Arabic digits. Returns null when it is not an Egyptian mobile number.
  static PhoneNumber? tryParse(String input) {
    var digits = _toAsciiDigits(input).replaceAll(RegExp(r'[\s\-+]'), '');
    if (digits.startsWith('00')) digits = digits.substring(2);
    if (digits.startsWith('20')) digits = '0${digits.substring(2)}';
    if (!RegExp(r'^01[0125]\d{8}$').hasMatch(digits)) return null;
    return PhoneNumber._('+2$digits');
  }

  static String _toAsciiDigits(String input) => String.fromCharCodes(
    input.runes.map((r) {
      if (r >= 0x0660 && r <= 0x0669) return r - 0x0660 + 0x30;
      if (r >= 0x06F0 && r <= 0x06F9) return r - 0x06F0 + 0x30;
      return r;
    }),
  );
}
