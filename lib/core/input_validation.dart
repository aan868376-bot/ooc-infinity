class InputValidation {
  const InputValidation._();

  static String normalizeText(String value) => value.trim();

  static bool isNonEmpty(String value) => value.trim().isNotEmpty;

  static bool isValidHttpUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty &&
        !uri.host.contains(' ');
  }

  static bool isSafeFileName(String value) {
    final name = value.trim();
    if (name.isEmpty || name == '.' || name == '..') return false;
    return !name.contains('/') &&
        !name.contains(String.fromCharCode(92)) &&
        !name.contains('..') &&
        !name.contains('\u0000');
  }

  static bool isValidTemperature(double value) =>
      value.isFinite && value >= 0 && value <= 2;

  static bool isValidTokenLimit(int value) => value >= 1 && value <= 200000;

  static bool isValidApiKey(String value) {
    final key = value.trim();
    return key.length >= 8 && !key.contains('\n') && !key.contains('\r');
  }
}
