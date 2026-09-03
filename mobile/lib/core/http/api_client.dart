import 'package:dio/dio.dart';
import '../config/env.dart';
import '../storage/secure_store.dart';

class ApiClient {
  ApiClient._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.requestTimeout,
        receiveTimeout: AppConfig.requestTimeout,
        sendTimeout: AppConfig.requestTimeout,
        headers: {'Accept': 'application/json'},
        // Validate status secara eksplisit di interceptor agar error terstruktur.
        validateStatus: (status) => status != null && status < 500,
      ),
    );
    _dio.interceptors.add(_AuthInterceptor());
  }

  static final ApiClient instance = ApiClient._internal();
  late final Dio _dio;
  Dio get dio => _dio;
}

class _AuthInterceptor extends Interceptor {
  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await SecureStore.instance.readToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }
}

/// Helper untuk melempar Exception dari response non-2xx.
class ApiException implements Exception {
  ApiException(this.message, {this.status, this.code});
  final String message;
  final int? status;
  final String? code;

  @override
  String toString() => 'ApiException($status): $message';
}

/// Bungkus pemanggilan API dan lempar [ApiException] bila server mengembalikan
/// `success: false` atau status >= 400.
Future<T> callApi<T>(Future<Response<dynamic>> Function() request,
    T Function(dynamic data) parse) async {
  try {
    final res = await request();
    final body = res.data;
    if (body is Map && body['success'] == false) {
      throw ApiException(
        (body['message'] ?? 'Request failed').toString(),
        status: res.statusCode,
        code: body['code']?.toString(),
      );
    }
    if (res.statusCode != null && res.statusCode! >= 400) {
      throw ApiException(
        (body is Map ? (body['message'] ?? 'Error') : 'Error').toString(),
        status: res.statusCode,
      );
    }
    return parse(body is Map ? body['data'] : body);
  } on DioException catch (e) {
    throw ApiException(
      e.response?.data is Map
          ? (e.response!.data['message'] ?? e.message ?? 'Network error')
          : (e.message ?? 'Network error'),
      status: e.response?.statusCode,
    );
  }
}
