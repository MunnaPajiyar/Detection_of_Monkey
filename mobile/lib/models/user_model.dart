import '../constants/app_constants.dart';
import 'farmer_model.dart';

class UserModel {
  final int id;
  final String publicId;
  final String fullName;
  final String username;
  final String? email;
  final String? phoneNumber;
  final UserRole role;
  final String status;
  final String preferredLanguage;
  final FarmerModel? farmer;

  UserModel({
    required this.id,
    required this.publicId,
    required this.fullName,
    required this.username,
    this.email,
    this.phoneNumber,
    required this.role,
    required this.status,
    required this.preferredLanguage,
    this.farmer,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as int,
      publicId: json['public_id'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      username: json['username'] as String? ?? '',
      email: json['email'] as String?,
      phoneNumber: json['phone_number'] as String?,
      role: UserRoleX.fromString(json['role'] as String?),
      status: json['status'] as String? ?? 'active',
      preferredLanguage: json['preferred_language'] as String? ?? 'en',
      farmer: json['farmer'] != null ? FarmerModel.fromJson(json['farmer'] as Map<String, dynamic>) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'public_id': publicId,
        'full_name': fullName,
        'username': username,
        'email': email,
        'phone_number': phoneNumber,
        'role': role.apiValue,
        'status': status,
        'preferred_language': preferredLanguage,
        'farmer': farmer?.toJson(),
      };
}
