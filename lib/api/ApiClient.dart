// 서버 통신용 Dio 클라이언트
import 'package:dio/dio.dart';

class ApiClient {
  final Dio dio;

  ApiClient._internal(this.dio);

  factory ApiClient({
    required String baseUrl,    // 예: https://api.your-server.com
    String? authToken,          // 예: Bearer 토큰 (없으면 null)
    Duration timeout = const Duration(seconds: 10),
  }) {
    final options = BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: timeout,
      receiveTimeout: timeout,
      sendTimeout: timeout,
      headers: {
        'Content-Type': 'application/json',
        if (authToken != null) 'Authorization': 'Bearer $authToken',
      },
    );
    final dio = Dio(options);

    // (선택) 간단 로깅 (Dio 5: compact 파라미터 없음)
    dio.interceptors.add(LogInterceptor(
      requestBody: true,
      responseBody: false,
      requestHeader: false,
      responseHeader: false,
      error: true,
    ));

    return ApiClient._internal(dio);
  }
}