import 'package:pata_segura/features/auth/domain/entities/app_user.dart';
import 'package:pata_segura/features/auth/domain/repositories/auth_repository.dart';

class LoginWithGoogleUseCase {
  final AuthRepository _repository;

  LoginWithGoogleUseCase(this._repository);

  Future<AppUser> execute() async {
    return await _repository.loginWithGoogle();
  }
}