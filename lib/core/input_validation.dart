class InputValidation {
  const InputValidation._();

  static String normalizeText(String value) => value.trim();

  static bool isNonEmpty(String value) => value.trim().isNotEmpty;

  static bool isValidHttpUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null || uri.host.isEmpty || uri.host.contains(' ')) {
      return false;
    }
    if (uri.userInfo.isNotEmpty) return false;
    if (uri.scheme == 'https') return true;
    final host = uri.host.toLowerCase();
    final isLoopback = host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '::1';
    return uri.scheme == 'http' && isLoopback;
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
