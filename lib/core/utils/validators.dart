/// Form validators shared by auth/profile screens. Each returns an error
/// string for `TextFormField.validator`, or `null` when the value is valid.
abstract final class Validators {
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email is required';
    if (!_emailPattern.hasMatch(value.trim())) return 'Enter a valid email';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 8) return 'Password must be at least 8 characters';
    return null;
  }

  static String? otp(String? value) {
    if (value == null || value.trim().isEmpty) return 'Enter the code from your email';
    if (!RegExp(r'^\d{6}$').hasMatch(value.trim())) return 'The code is 6 digits';
    return null;
  }

  static String? username(String? value) {
    if (value == null || value.trim().isEmpty) return 'Username is required';
    if (value.trim().length < 3) return 'Username must be at least 3 characters';
    return null;
  }

  static String? required(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) return '$fieldName is required';
    return null;
  }

  static String? playlistUrl(String? value) {
    if (value == null || value.trim().isEmpty) return 'Paste a playlist link';
    final uri = Uri.tryParse(value.trim());
    if (uri == null || !uri.isAbsolute) return 'Enter a valid URL';
    return null;
  }
}
