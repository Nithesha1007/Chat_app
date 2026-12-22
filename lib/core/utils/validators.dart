class Validators {
  Validators._();

  static final RegExp _email = RegExp(r'^[\w\.\-+]+@([\w\-]+\.)+[\w\-]{2,}$');

  static String? name(String? v) {
    if (v == null || v.trim().isEmpty) return 'Please enter your name';
    if (v.trim().length < 2) return 'Name is too short';
    return null;
  }

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'Please enter your email';
    if (!_email.hasMatch(v.trim())) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Please enter a password';
    if (v.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() original) {
    return (v) {
      if (v == null || v.isEmpty) return 'Please confirm your password';
      if (v != original()) return 'Passwords do not match';
      return null;
    };
  }

  /// Optional field: empty is fine, otherwise 10-13 digits (allows +91).
  static String? phoneOptional(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final digits = v.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 10 || digits.length > 13) return 'Enter a valid phone number';
    return null;
  }

  static final RegExp _username = RegExp(r'^[a-z0-9_.]{3,20}$');

  /// Optional field: empty is fine, otherwise 3-20 lowercase letters, digits, _ or .
  static String? username(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    if (!_username.hasMatch(v.trim())) {
      return 'Use 3–20 lowercase letters, digits, _ or .';
    }
    return null;
  }
}
