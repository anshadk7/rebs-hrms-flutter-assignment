import 'package:dio/dio.dart';

import '../core/exceptions/api_exceptions.dart';
import '../core/utils/constants/app_constants.dart';

class DioBaseService {
  DioBaseService({Dio? dio, String? baseUrl})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl ?? AppConstants.apiBaseUrl,
                connectTimeout: AppConstants.requestTimeout,
                receiveTimeout: AppConstants.requestTimeout,
                sendTimeout: AppConstants.requestTimeout,
                headers: {'content-type': 'application/json'},
              ),
            );

  final Dio _dio;

  String get baseUrl => _dio.options.baseUrl;

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    try {
      final response = await _dio.get<dynamic>(path, queryParameters: query);
      return _asMap(response.data);
    } on DioException catch (error) {
      throw _map(error);
    }
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    try {
      final response = await _dio.post<dynamic>(path, data: body);
      return _asMap(response.data);
    } on DioException catch (error) {
      throw _map(error);
    }
  }

  Map<String, dynamic> _asMap(dynamic data) {
    final normalized = _normalize(data);
    if (normalized is Map<String, dynamic>) return normalized;
    throw const ApiException('Unexpected response from the server');
  }

  dynamic _normalize(dynamic value) {
    if (value is Map) {
      return value.map(
        (key, item) => MapEntry(key.toString(), _normalize(item)),
      );
    }
    if (value is List) {
      return value.map(_normalize).toList();
    }
    return value;
  }

  ApiException _map(DioException error) {
    final timeout = error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout;
    if (error.type == DioExceptionType.connectionTimeout) {
      return ApiException(
        'Could not connect to the mock API at ${_dio.options.baseUrl}.',
      );
    }
    if (timeout) {
      return const ApiException(
        'The request timed out. The server may have saved the change.',
        isTimeout: true,
      );
    }
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.unknown) {
      return ApiException(
        'Unable to reach the mock API at ${_dio.options.baseUrl}. Start the server and use an address this device can reach.',
      );
    }
    final data = error.response?.data;
    final message = data is Map && data['message'] is String
        ? data['message'] as String
        : 'Request failed';
    return ApiException(message, statusCode: error.response?.statusCode);
  }
}
