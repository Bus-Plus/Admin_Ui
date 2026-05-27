import 'package:dio/dio.dart';

import 'api_client.dart';

class RenewRequestSummary {
  final String id;
  final String passId;
  final String passTypeName;
  final String status;

  RenewRequestSummary({
    required this.id,
    required this.passId,
    required this.passTypeName,
    required this.status,
  });

  factory RenewRequestSummary.fromJson(Map<String, dynamic> json) {
    return RenewRequestSummary(
      id: json['id']?.toString() ?? '',
      passId: json['passId']?.toString() ?? '',
      passTypeName: json['passTypeName']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
    );
  }
}

class RenewRequestPage {
  final List<RenewRequestSummary> renewRequests;
  final int currentPage;
  final int numberOfPages;
  final int totalItems;
  final int pageSize;

  RenewRequestPage({
    required this.renewRequests,
    required this.currentPage,
    required this.numberOfPages,
    required this.totalItems,
    required this.pageSize,
  });

  factory RenewRequestPage.fromJson(Map<String, dynamic> json) {
    final items = json['renewRequests'];
    if (items is! List) {
      throw FormatException('Invalid renewRequests payload');
    }

    return RenewRequestPage(
      renewRequests: items
          .whereType<Map<String, dynamic>>()
          .map(RenewRequestSummary.fromJson)
          .toList(),
      currentPage: json['currentPage'] is int
          ? json['currentPage'] as int
          : int.tryParse(json['currentPage']?.toString() ?? '') ?? 1,
      numberOfPages: json['numberOfPages'] is int
          ? json['numberOfPages'] as int
          : int.tryParse(json['numberOfPages']?.toString() ?? '') ?? 1,
      totalItems: json['totalItems'] is int
          ? json['totalItems'] as int
          : int.tryParse(json['totalItems']?.toString() ?? '') ?? 0,
      pageSize: json['pageSize'] is int
          ? json['pageSize'] as int
          : int.tryParse(json['pageSize']?.toString() ?? '') ?? 10,
    );
  }
}

class RenewRequestPassDetails {
  final String id;
  final String passId;
  final int userId;
  final String fromLocation;
  final String toLocation;
  final String createdAt;
  final String expiry;

  RenewRequestPassDetails({
    required this.id,
    required this.passId,
    required this.userId,
    required this.fromLocation,
    required this.toLocation,
    required this.createdAt,
    required this.expiry,
  });

  factory RenewRequestPassDetails.fromJson(Map<String, dynamic> json) {
    return RenewRequestPassDetails(
      id: json['id']?.toString() ?? '',
      passId: json['passId']?.toString() ?? '',
      userId: json['userId'] is int
          ? json['userId'] as int
          : int.tryParse(json['userId']?.toString() ?? '') ?? 0,
      fromLocation: json['fromLocation']?.toString() ?? '',
      toLocation: json['toLocation']?.toString() ?? '',
      createdAt: json['createdAt']?.toString() ?? '',
      expiry: json['expiry']?.toString() ?? '',
    );
  }
}

class RenewRequestUserDetails {
  final int id;
  final String userId;
  final String name;
  final String? email;
  final String mobile;
  final String dob;
  final String createdAt;

  RenewRequestUserDetails({
    required this.id,
    required this.userId,
    required this.name,
    required this.email,
    required this.mobile,
    required this.dob,
    required this.createdAt,
  });

  factory RenewRequestUserDetails.fromJson(Map<String, dynamic> json) {
    return RenewRequestUserDetails(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      userId: json['userId']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString(),
      mobile: json['mobile']?.toString() ?? '',
      dob: json['dob']?.toString() ?? '',
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}

class RenewRequestDetail {
  final String id;
  final String passTypeName;
  final String status;
  final RenewRequestPassDetails pass;
  final RenewRequestUserDetails user;

  RenewRequestDetail({
    required this.id,
    required this.passTypeName,
    required this.status,
    required this.pass,
    required this.user,
  });

  factory RenewRequestDetail.fromJson(Map<String, dynamic> json) {
    final passJson = json['pass'];
    final userJson = json['user'];

    if (passJson is! Map<String, dynamic> ||
        userJson is! Map<String, dynamic>) {
      throw FormatException('Invalid request detail payload');
    }

    return RenewRequestDetail(
      id: json['id']?.toString() ?? '',
      passTypeName: json['passTypeName']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      pass: RenewRequestPassDetails.fromJson(
        Map<String, dynamic>.from(passJson),
      ),
      user: RenewRequestUserDetails.fromJson(
        Map<String, dynamic>.from(userJson),
      ),
    );
  }
}

class RenewRequestService {
  RenewRequestService._internal();
  static final RenewRequestService instance = RenewRequestService._internal();

  final ApiClient _adminClient = ApiClient.admin;

  Future<RenewRequestPage> getRenewRequests({
    String? status,
    int page = 1,
    int limit = 10,
  }) async {
    final queryParameters = <String, dynamic>{'page': page, 'limit': limit};
    if (status != null && status.isNotEmpty) {
      queryParameters['status'] = status;
    }

    final response = await _adminClient.client.get(
      '/renew-requests',
      queryParameters: queryParameters,
      options: Options(extra: {'skipAuthRefresh': false}),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch renew requests: ${response.statusCode}');
    }

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return RenewRequestPage.fromJson(data);
    }
    if (data is Map) {
      return RenewRequestPage.fromJson(Map<String, dynamic>.from(data));
    }

    throw Exception('Unexpected response format for renew requests.');
  }

  Future<RenewRequestDetail> getRenewRequestDetail(String requestId) async {
    final response = await _adminClient.client.get(
      '/renew-requests/$requestId',
      options: Options(extra: {'skipAuthRefresh': false}),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Failed to fetch renew request details: ${response.statusCode}',
      );
    }

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return RenewRequestDetail.fromJson(data);
    }
    if (data is Map) {
      return RenewRequestDetail.fromJson(Map<String, dynamic>.from(data));
    }

    throw Exception('Unexpected response format for renew request details.');
  }

  Future<void> approveRenewRequest(String requestId) async {
    final response = await _adminClient.client.post(
      '/renew-requests/$requestId/approve',
      options: Options(extra: {'skipAuthRefresh': false}),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception(
        'Failed to approve renew request: ${response.statusCode}',
      );
    }
  }

  Future<void> rejectRenewRequest(String requestId) async {
    final response = await _adminClient.client.post(
      '/renew-requests/$requestId/reject',
      options: Options(extra: {'skipAuthRefresh': false}),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to reject renew request: ${response.statusCode}');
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
