import '../constants/api_constants.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/secure_storage_service.dart';
import '../services/preferences_service.dart';

class AuthRepository {
  final ApiService _api = ApiService.instance;

  Future<UserModel> login(String username, String password) async {
    final data = await _api.post<Map<String, dynamic>>(
      ApiConstants.login,
      (d) => d as Map<String, dynamic>,
      body: {'username': username, 'password': password},
      withAuth: false,
    );
    await SecureStorageService.instance.saveTokens(
      accessToken: data['access_token'] as String,
      refreshToken: data['refresh_token'] as String,
    );
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    await PreferencesService.instance.saveCurrentUser(user);
    return user;
  }

  Future<UserModel> register({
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
    final data = await _api.post<Map<String, dynamic>>(
      ApiConstants.register,
      (d) => d as Map<String, dynamic>,
      body: {
        'full_name': fullName,
        'phone_number': phoneNumber,
        'username': username,
        'password': password,
        'confirm_password': confirmPassword,
        'farm_name': farmName,
        if (email != null && email.isNotEmpty) 'email': email,
        if (address != null) 'address': address,
        if (province != null) 'province': province,
        if (district != null) 'district': district,
        if (municipality != null) 'municipality': municipality,
        if (ward != null) 'ward': ward,
      },
      withAuth: false,
    );
    return UserModel.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<UserModel> fetchCurrentUser() async {
    final data = await _api.get<Map<String, dynamic>>(ApiConstants.me, (d) => d as Map<String, dynamic>);
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    await PreferencesService.instance.saveCurrentUser(user);
    return user;
  }

  Future<void> changePassword(String currentPassword, String newPassword) async {
    await _api.post<void>(
      ApiConstants.changePassword,
      (_) {},
      body: {'current_password': currentPassword, 'new_password': newPassword},
    );
  }

  Future<void> forgotPassword(String usernameOrPhone) async {
    await _api.post<void>(
      ApiConstants.forgotPassword,
      (_) {},
      body: {'username_or_phone': usernameOrPhone},
      withAuth: false,
    );
  }

  Future<void> logout() async {
    await SecureStorageService.instance.clear();
    await PreferencesService.instance.clearCurrentUser();
  }

  Future<bool> hasStoredSession() async {
    final token = await SecureStorageService.instance.getAccessToken();
    return token != null;
  }
}
