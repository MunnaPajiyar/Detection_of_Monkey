import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../models/api_response.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../services/preferences_service.dart';

enum AuthStatus { unknown, authenticating, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final AuthRepository _repo = AuthRepository();

  AuthStatus status = AuthStatus.unknown;
  UserModel? currentUser;
  String? errorMessage;

  bool get isAdmin => currentUser?.role == UserRole.admin || currentUser?.role == UserRole.superAdmin;
  bool get isSuperAdmin => currentUser?.role == UserRole.superAdmin;
  bool get isFarmer => currentUser?.role == UserRole.farmer;

  /// Restores a previous session (stored JWT) on app start, so the user
  /// isn't forced to log in again every time the app is opened.
  Future<void> tryAutoLogin() async {
    final hasSession = await _repo.hasStoredSession();
    if (!hasSession) {
      status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }
    try {
      currentUser = await _repo.fetchCurrentUser();
      status = AuthStatus.authenticated;
    } catch (_) {
      currentUser = await PreferencesService.instance.loadCurrentUser();
      status = currentUser != null ? AuthStatus.authenticated : AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<bool> login(String username, String password) async {
    status = AuthStatus.authenticating;
    errorMessage = null;
    notifyListeners();
    try {
      currentUser = await _repo.login(username, password);
      status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      errorMessage = e.message;
      status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String phoneNumber,
    required String username,
    required String password,
    required String confirmPassword,
    required String farmName,
    String? email,
    String? address,
    String? province,
    String? district,
    String? municipality,
    String? ward,
  }) async {
    errorMessage = null;
    try {
      await _repo.register(
        fullName: fullName,
        phoneNumber: phoneNumber,
        username: username,
        password: password,
        confirmPassword: confirmPassword,
        farmName: farmName,
        email: email,
        address: address,
        province: province,
        district: district,
        municipality: municipality,
        ward: ward,
      );
      return true;
    } on ApiException catch (e) {
      errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<void> forgotPassword(String usernameOrPhone) async {
    try {
      await _repo.forgotPassword(usernameOrPhone);
    } on ApiException {
      // Deliberately silent: the backend always responds generically here
      // to avoid leaking which accounts exist.
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    currentUser = null;
    status = AuthStatus.unauthenticated;
    notifyListeners();
  }
}
