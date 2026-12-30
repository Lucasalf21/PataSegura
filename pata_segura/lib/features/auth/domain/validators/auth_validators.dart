/// Validators for email and password security
class AuthValidators {
  // Common weak passwords to check against
  static const List<String> _commonPasswords = [
    'password',
    '12345678',
    'qwerty',
    'abc123456',
    'password123',
    'admin',
    '123456789',
    'letmein',
    'welcome',
    '111111',
  ];

  /// Validates email format
  static String? validateEmail(String? email) {
    if (email == null || email.isEmpty) {
      return 'Email is required';
    }

    final trimmed = email.trim();

    // Basic RFC 5322 regex pattern - requires at least one dot for TLD
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9.!#$%&*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)+$',
    );

    if (!emailRegex.hasMatch(trimmed)) {
      return 'Please enter a valid email address';
    }

    // Verify TLD has at least 2 characters
    final parts = trimmed.split('@');
    if (parts.length != 2) {
      return 'Please enter a valid email address';
    }

    final domainParts = parts[1].split('.');
    if (domainParts.isEmpty || domainParts.last.length < 2) {
      return 'Please enter a valid email address';
    }

    // Check for common typos (optional)
    final commonDomains = {
      'gmial.com': 'gmail.com',
      'gmai.com': 'gmail.com',
      'yahooo.com': 'yahoo.com',
      'outloo.com': 'outlook.com',
    };

    final domain = trimmed.split('@').last.toLowerCase();
    if (commonDomains.containsKey(domain)) {
      return 'Did you mean ${commonDomains[domain]}?';
    }

    return null;
  }

  /// Validates password strength
  static String? validatePassword(String? password) {
    if (password == null || password.isEmpty) {
      return 'Password is required';
    }

    if (password.length < 8) {
      return 'Password must be at least 8 characters long';
    }

    if (!password.contains(RegExp(r'[A-Z]'))) {
      return 'Password must contain at least one uppercase letter';
    }

    if (!password.contains(RegExp(r'[a-z]'))) {
      return 'Password must contain at least one lowercase letter';
    }

    if (!password.contains(RegExp(r'[0-9]'))) {
      return 'Password must contain at least one number';
    }

    if (!_hasSpecialCharacter(password)) {
      return 'Password must contain at least one special character (!@#\$%^&*)';
    }

    // Check for common weak passwords
    if (_commonPasswords.contains(password.toLowerCase())) {
      return 'This password is too common. Please choose a stronger password';
    }

    return null;
  }

  /// Check if text has special characters
  static bool _hasSpecialCharacter(String text) {
    return RegExp(r'[!@#$%^&*()_+\-=\[\]{}:;<>?,./\\|`~"]').hasMatch(text);
  }

  /// Validates name (basic check)
  static String? validateName(String? name) {
    if (name == null || name.isEmpty) {
      return 'Name is required';
    }

    if (name.trim().length < 2) {
      return 'Name must be at least 2 characters long';
    }

    if (name.trim().length > 50) {
      return 'Name must not exceed 50 characters';
    }

    return null;
  }
}
