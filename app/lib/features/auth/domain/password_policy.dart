/// At least 8 characters with a letter and a digit (R15).
/// Arabic letters and digits count.
bool isStrongPassword(String password) =>
    password.length >= 8 &&
    RegExp(r'[A-Za-zء-ي]').hasMatch(password) &&
    RegExp(r'[0-9٠-٩]').hasMatch(password);
