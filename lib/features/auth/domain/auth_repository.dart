import '../../suppliers/domain/supplier.dart';
import 'app_user.dart';

class SignUpData {
  final String fullName;
  final String email;
  final String password;
  final String phone;
  final String workshopName;
  final String workshopLocation;

  const SignUpData({
    required this.fullName,
    required this.email,
    required this.password,
    required this.phone,
    required this.workshopName,
    required this.workshopLocation,
  });
}

class SupplierSignUpData {
  final String companyName;
  final String email;
  final String password;
  final List<String> whatsappPhones;
  final SupplierType supplierType;
  final String region;
  final double? latitude;
  final double? longitude;

  const SupplierSignUpData({
    required this.companyName,
    required this.email,
    required this.password,
    required this.whatsappPhones,
    required this.supplierType,
    required this.region,
    this.latitude,
    this.longitude,
  });
}

class SignInData {
  final String email;
  final String password;

  const SignInData({
    required this.email,
    required this.password,
  });
}

abstract class AuthRepository {
  Stream<AppUser?> authState();
  AppUser? get currentUser;
  Future<void> signUp(SignUpData data);
  Future<void> signUpSupplier(SupplierSignUpData data);
  Future<void> signIn(SignInData data);
  Future<void> sendPasswordReset(String email);
  Future<void> sendEmailVerification();
  Future<void> reloadUser();
  Future<void> verifyPhone(String code);
  Future<void> signOut();
}
