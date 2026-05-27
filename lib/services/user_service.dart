import 'package:dio/dio.dart';

import 'api_client.dart';
import 'auth_service.dart';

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

class PassDetails {
  final String passId;
  final String passType;
  final String? fromLocation;
  final String? toLocation;
  final String createdAt;
  final String expiry;

  PassDetails({
    required this.passId,
    required this.passType,
    this.fromLocation,
    this.toLocation,
    required this.createdAt,
    required this.expiry,
  });

  factory PassDetails.fromJson(Map<String, dynamic> json) {
    return PassDetails(
      passId: json['passId']?.toString() ?? '',
      passType: json['passType']?.toString() ?? '',
      fromLocation: json['fromLocation']?.toString(),
      toLocation: json['toLocation']?.toString(),
      createdAt: json['createdAt']?.toString() ?? '',
      expiry: json['expiry']?.toString() ?? '',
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
    final response = await _busClient.client.get('/connectivity/bus-numbers');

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

  Future<void> createConductor(String busNumber) async {
    final response = await _adminClient.client.post(
      '/users/conductors',
      data: {'busNumber': busNumber},
      options: Options(extra: {'skipAuthRefresh': false}),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to create conductor: ${response.statusCode}');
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

  Future<List<PassDetails>> getPassesForUser(String userId) async {
    final response = await _busClient.client.get(
      '/passes/$userId',
      options: Options(
        headers: {
          if (AuthService.instance.accessToken != null)
            'Authorization': 'Bearer ${AuthService.instance.accessToken}',
        },
        extra: {'skipAuthRefresh': false},
      ),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch passes: ${response.statusCode}');
    }

    final data = response.data;
    if (data is Map<String, dynamic> && data['passes'] is List) {
      return (data['passes'] as List)
          .whereType<Map<String, dynamic>>()
          .map(PassDetails.fromJson)
          .toList();
    }

    throw Exception('Unexpected response format for user passes.');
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

  Future<void> renewPass(String passId) async {
    final response = await _adminClient.client.post(
      '/passes/$passId/renew',
      options: Options(extra: {'skipAuthRefresh': false}),
    );

    if (response.statusCode != 200 && response.statusCode != 201 && response.statusCode != 204) {
      throw Exception('Failed to renew pass: ${response.statusCode}');
    }
  }
}
