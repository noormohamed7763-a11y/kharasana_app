import '../../../../core/utils/api_enums.dart';

class LoginResponseDto {
  final int userId;
  final String fullName;
  final String? email;
  final UserRole role;
  final int? factoryId;
  final String token;
  final DateTime expiration;
  final String? refreshToken;
  final DateTime? refreshTokenExpiration;
  final String? notification;
  final bool? factoryIsActive;

  LoginResponseDto({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.role,
    required this.factoryId,
    required this.token,
    required this.expiration,
    this.refreshToken,
    this.refreshTokenExpiration,
    this.notification,
    this.factoryIsActive,
  });

  factory LoginResponseDto.fromJson(Map<String, dynamic> json) {
    return LoginResponseDto(
      userId: json['userId'] as int,
      fullName: json['fullName'] as String,
      email: json['email'] as String?,
      role: UserRole.fromApiString(json['role'] as String),
      factoryId: json['factoryId'] as int?,
      token: json['token'] as String,
      expiration: DateTime.parse(json['expiration'] as String),
      refreshToken: json['refreshToken'] as String?,
      refreshTokenExpiration: json['refreshTokenExpiration'] != null
          ? DateTime.tryParse(json['refreshTokenExpiration'] as String)
          : null,
      notification: json['notification'] as String?,
      factoryIsActive: json['factoryIsActive'] as bool?,
    );
  }
}
