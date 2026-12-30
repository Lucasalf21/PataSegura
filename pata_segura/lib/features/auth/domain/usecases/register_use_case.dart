import 'package:pata_segura/features/auth/domain/entities/app_user.dart';
import 'package:pata_segura/features/auth/domain/repositories/auth_repository.dart';
import 'package:pata_segura/features/auth/domain/validators/auth_validators.dart';

class RegisterUseCase {
  final AuthRepository _repository;

  RegisterUseCase(this._repository);

  Future<AppUser> execute(String email, String password, String name) async {
    // Validate inputs (backend validation is critical for security)
    final emailError = AuthValidators.validateEmail(email);
    if (emailError != null) {
      throw Exception(emailError);
    }

    final passwordError = AuthValidators.validatePassword(password);
    if (passwordError != null) {
      throw Exception(passwordError);
    }

    final nameError = AuthValidators.validateName(name);
    if (nameError != null) {
      throw Exception(nameError);
    }

    return await _repository.register(email, password, name);
  }
}
