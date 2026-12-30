import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pata_segura/core/router/routes.dart';
import 'package:pata_segura/features/auth/presentation/controller/auth_notifier.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String _getCleanErrorMessage(Object? error) {
    if (error == null) return '';
    final errorString = error.toString();
    
    if (errorString.contains('google-signin-client_id') || 
        errorString.contains('appClientId != null') || 
        errorString.contains('ClientID not set')) {
      return 'Google Sign-In is not configured correctly on this platform.';
    }
    
    if (errorString.contains('SocketException') || 
        errorString.contains('network') ||
        errorString.contains('Failed host lookup')) {
      return 'Network error. Please check your internet connection.';
    }
    
    if (errorString.contains('Invalid login credentials') || 
        errorString.contains('invalid-credential') || 
        errorString.contains('wrong-password') || 
        errorString.contains('user-not-found')) {
      return 'Invalid email or password.';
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
    // Listen to the auth state (Loading, Error, Data)
    final authState = ref.watch(authProvider);    // Access auth functions (login, loginWithGoogle)
    final authNotifier = ref.read(authProvider.notifier);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
              const Icon(Icons.pets, size: 72, color: Color(0xFF2E7D32)),
              const SizedBox(height: 8),
              const Text('PataSegura',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 40),

              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock_outline),
                ),
              ),
              const SizedBox(height: 8),

              // Improved Error Feedback
              if (authState.hasError)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _getCleanErrorMessage(authState.error),
                          style: const TextStyle(color: Colors.red, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: authState.isLoading
                      ? null
                      : () => authNotifier.login(
                            _emailController.text.trim(),
                            _passwordController.text.trim(),
                          ),
                  child: authState.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Login'),
                ),
              ),
              const SizedBox(height: 20),

              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text('OR', style: Theme.of(context).textTheme.bodySmall),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: authState.isLoading ? null : () => authNotifier.loginWithGoogle(),
                  icon: const Icon(Icons.g_translate),
                  label: const Text('Sign in with Google'),
                ),
              ),
              const SizedBox(height: 12),

              RichText(
                text: TextSpan(
                  style: Theme.of(context).textTheme.bodyMedium,
                  children: [
                    const TextSpan(text: "Don't have an account? "),
                    TextSpan(
                      text: 'Register here',
                      recognizer: TapGestureRecognizer()
                        ..onTap = () => context.push(AppRoutes.register),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                        decorationColor: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}