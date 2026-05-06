import 'package:dio/dio.dart';

import 'api_client.dart';

class UserRequestDto {
  final String userId;
  final String name;
  final String mobile;
  final String dob;
  final String? email;
  final String? password;

  UserRequestDto({
    required this.userId,
    required this.name,
    required this.mobile,
    required this.dob,
    this.email,
    this.password,
  });

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'name': name,
      'mobile': mobile,
      'dob': dob,
      if (email != null && email!.isNotEmpty) 'email': email,
      if (password != null && password!.isNotEmpty) 'password': password,
    };
  }
}

class UserService {
  UserService._internal();
  static final UserService instance = UserService._internal();

  final ApiClient _adminClient = ApiClient.admin;

  Future<void> createUser(UserRequestDto user) async {
    final response = await _adminClient.client.post(
      '/users',
      data: user.toJson(),
      options: Options(extra: {'skipAuthRefresh': false}),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to create user: ${response.statusCode}');
    }
  }

  Future<Map<String, dynamic>> getUserById(String userId) async {
    final response = await _adminClient.client.get(
      '/userid/$userId',
      options: Options(extra: {'skipAuthRefresh': false}),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch user details: ${response.statusCode}');
    }

    final data = response.data;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);

    throw Exception('Unexpected response format for user details.');
  }
}
