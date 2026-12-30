import 'package:pata_segura/features/auth/domain/entities/app_user.dart';
import 'package:pata_segura/features/auth/domain/repositories/auth_repository.dart';

class LoginUseCase {
  final AuthRepository _repository;

  LoginUseCase(this._repository);

  Future<AppUser> execute(String email, String password) async {
    return await _repository.login(email, password);
  }
}