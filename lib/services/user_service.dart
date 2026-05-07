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

class PassOption {
  final String id;
  final String passType;

  PassOption({required this.id, required this.passType});

  factory PassOption.fromJson(Map<String, dynamic> json) {
    return PassOption(
      id: json['id']?.toString() ?? '',
      passType: json['passType']?.toString() ?? '',
    );
  }
}

class UserService {
  UserService._internal();
  static final UserService instance = UserService._internal();

  final ApiClient _adminClient = ApiClient.admin;
  final ApiClient _busClient = ApiClient.bus;

  Future<List<PassOption>> getPassOptions() async {
    final response = await _adminClient.client.get(
      '/passtype',
      options: Options(extra: {'skipAuthRefresh': false}),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch passes: ${response.statusCode}');
    }
    final data = response.data;
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(PassOption.fromJson)
          .toList();
    }

    throw Exception('Unexpected response format for pass list.');
  }

  Future<List<String>> getBusNumbers() async {
    final response = await _busClient.client.get(
      '/connectivity/bus-numbers',
      options: Options(extra: {'skipAuthRefresh': true}),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch bus numbers: ${response.statusCode}');
    }

    final data = response.data;
    if (data is List) {
      return data
          .map((item) => item?.toString() ?? '')
          .where((item) => item.isNotEmpty)
          .toList();
    }

    if (data is Map<String, dynamic> && data['ids'] is List) {
      return (data['ids'] as List)
          .map((item) => item?.toString() ?? '')
          .where((item) => item.isNotEmpty)
          .toList();
    }

    throw Exception('Unexpected response format for bus numbers.');
  }

  Future<List<String>> getStopsForBus(String busNumber) async {
    final response = await _busClient.client.get(
      '/connectivity/bus-numbers/$busNumber/stops',
      options: Options(extra: {'skipAuthRefresh': true}),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Failed to fetch stops for bus $busNumber: ${response.statusCode}',
      );
    }

    final data = response.data;
    if (data is List) {
      return data
          .map((item) => item?.toString() ?? '')
          .where((item) => item.isNotEmpty)
          .toList();
    }

    if (data is Map<String, dynamic> && data['stops'] is List) {
      return (data['stops'] as List)
          .map((item) => item?.toString() ?? '')
          .where((item) => item.isNotEmpty)
          .toList();
    }

    throw Exception('Unexpected response format for bus stops.');
  }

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
      '/users/userid/$userId',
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

  Future<void> createPass(Map<String, dynamic> passData) async {
    final response = await _adminClient.client.post(
      '/passes',
      data: passData,
      options: Options(extra: {'skipAuthRefresh': false}),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to create pass: ${response.statusCode}');
    }
  }
}
