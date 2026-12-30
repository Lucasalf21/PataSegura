import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pata_segura/features/auth/presentation/controller/auth_notifier.dart';
import 'package:pata_segura/features/auth/domain/validators/auth_validators.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String _passwordStrength = '';
  bool _showPasswordRequirements = false;

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_updatePasswordStrength);
  }

  void _updatePasswordStrength() {
    setState(() {
      _passwordStrength = _calculatePasswordStrength(_passwordController.text);
    });
  }

  @override
  void dispose() {
    _passwordController.removeListener(_updatePasswordStrength);
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String _calculatePasswordStrength(String password) {
    if (password.isEmpty) return '';

    int strength = 0;
    if (password.length >= 8) strength++;
    if (password.contains(RegExp(r'[A-Z]'))) strength++;
    if (password.contains(RegExp(r'[a-z]'))) strength++;
    if (password.contains(RegExp(r'[0-9]'))) strength++;
    if (_hasSpecialCharacter(password)) strength++;

    return strength.toString();
  }

  bool _hasSpecialCharacter(String text) {
    return RegExp(r'[!@#$%^&*()_+\-=\[\]{}:;<>?,./\\|`~"]').hasMatch(text);
  }

  String _getCleanErrorMessage(Object? error) {
    if (error == null) return '';
    final errorString = error.toString();
    
    if (errorString.contains('SocketException') || 
        errorString.contains('network') ||
        errorString.contains('Failed host lookup')) {
      return 'Network error. Please check your internet connection.';
    }
    
    if (errorString.contains('Email already in use') || 
        errorString.contains('user_already_exists')) {
      return 'This email is already registered.';
    }

    if (errorString.contains('Assertion failed:') || 
        errorString.contains('ArgumentError') || 
        errorString.contains('file:///')) {
      return 'Something went wrong. Please try again.';
    }

    return errorString
        .replaceAll('Exception: ', '')
        .replaceAll('AuthException: ', '')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final authNotifier = ref.read(authProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Create Account')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  const Icon(Icons.pets, size: 56, color: Color(0xFF2E7D32)),
                  const SizedBox(height: 32),

                  TextFormField(
                    controller: _nameController,
                    validator: (value) => AuthValidators.validateName(value),
                    decoration: const InputDecoration(
                      labelText: 'Name',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) => AuthValidators.validateEmail(value),
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _passwordController,
                    obscureText: true,
                    validator: (value) =>
                        AuthValidators.validatePassword(value),
                    onTap: () {
                      setState(() => _showPasswordRequirements = true);
                    },
                    onChanged: (_) {
                      setState(() {});
                    },
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.lock_outline),
                      hintText: 'At least 8 characters',
                    ),
                  ),

                  // Password strength indicator
                  if (_passwordStrength.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: _buildPasswordStrengthIndicator(),
                    ),

                  // Password requirements helper - show when field is selected
                  if (_showPasswordRequirements)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: _buildPasswordRequirementsList(),
                    ),

                  if (authState.hasError)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(top: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.red,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _getCleanErrorMessage(authState.error),
                              style: const TextStyle(
                                color: Colors.red,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 32),

                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: authState.isLoading
                          ? null
                          : () {
                              if (_formKey.currentState!.validate()) {
                                authNotifier.register(
                                  _emailController.text.trim(),
                                  _passwordController.text.trim(),
                                  _nameController.text.trim(),
                                );
                              }
                            },
                      child: authState.isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Create Account'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordStrengthIndicator() {
    final strengthInt = int.parse(_passwordStrength);
    final strengthPercent = strengthInt / 5;

    Color strengthColor;
    String strengthText;

    if (strengthInt <= 1) {
      strengthColor = Colors.red;
      strengthText = 'Weak';
    } else if (strengthInt <= 2) {
      strengthColor = Colors.orange;
      strengthText = 'Fair';
    } else if (strengthInt <= 3) {
      strengthColor = Colors.amber;
      strengthText = 'Good';
    } else if (strengthInt == 4) {
      strengthColor = Colors.lightGreen;
      strengthText = 'Strong';
    } else {
      strengthColor = Colors.green;
      strengthText = 'Very Strong';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Password Strength',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
            Text(
              strengthText,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: strengthColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: strengthPercent,
            minHeight: 6,
            backgroundColor: Colors.grey.shade300,
            valueColor: AlwaysStoppedAnimation<Color>(strengthColor),
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordRequirementsList() {
    final password = _passwordController.text;

    final requirements = {
      'At least 8 characters': password.length >= 8,
      'One uppercase letter (A-Z)': password.contains(RegExp(r'[A-Z]')),
      'One lowercase letter (a-z)': password.contains(RegExp(r'[a-z]')),
      'One number (0-9)': password.contains(RegExp(r'[0-9]')),
      'One special character (!@#\$%^&*)': _hasSpecialCharacter(password),
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Password Requirements:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.blue,
            ),
          ),
          const SizedBox(height: 8),
          ...requirements.entries.map((entry) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(
                    entry.value
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    size: 16,
                    color: entry.value ? Colors.green : Colors.grey.shade400,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    entry.key,
                    style: TextStyle(
                      fontSize: 12,
                      color: entry.value ? Colors.green : Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}
