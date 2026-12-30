import 'package:dio/dio.dart';
import 'api_client.dart';
import 'api_exception.dart';

abstract class BaseApiService {
  final ApiClient _apiClient = ApiClient();

  ApiClient get apiClient => _apiClient;

  String get baseEndpoint;

  Future<void> initialize() async {
    await _apiClient.initialize();
  }

  // Helper methods for common operations
  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? query}) async {
    try {
      final response = await _apiClient.get('$baseEndpoint$path', queryParameters: query);
      return response.data;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Map<String, dynamic>> post(String path, {dynamic data}) async {
    try {
      final response = await _apiClient.post('$baseEndpoint$path', data: data);
      return response.data;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Map<String, dynamic>> patch(String path, {dynamic data}) async {
    try {
      final response = await _apiClient.patch('$baseEndpoint$path', data: data);
      return response.data;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Map<String, dynamic>> put(String path, {dynamic data}) async {
    try {
      final response = await _apiClient.put('$baseEndpoint$path', data: data);
      return response.data;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Map<String, dynamic>> delete(String path) async {
    try {
      final response = await _apiClient.delete('$baseEndpoint$path');
      return response.data;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}