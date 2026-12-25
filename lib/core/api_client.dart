import 'package:dio/dio.dart';
import 'constants.dart';

class ApiClient {
  final Dio dio;

  ApiClient({Dio? dioClient, String? baseUrl, String? adminKey})
      : dio = dioClient ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl ?? AppConstants.defaultApiBaseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 15),
              ),
            ) {
    if (adminKey != null && adminKey.isNotEmpty) {
      dio.options.headers['X-Admin-Key'] = adminKey;
    }

    dio.interceptors.add(InterceptorsWrapper(
      onError: (DioException e, ErrorInterceptorHandler handler) {
        if (e.response != null && e.response?.data is Map) {
          final data = e.response?.data as Map;
          if (data.containsKey('detail')) {
            final detailMsg = data['detail'].toString();
            return handler.reject(
              DioException(
                requestOptions: e.requestOptions,
                response: e.response,
                type: e.type,
                error: detailMsg,
                message: detailMsg,
              ),
            );
          }
        }
        return handler.next(e);
      },
    ));
  }

  void setAdminKey(String? key) {
    if (key != null && key.isNotEmpty) {
      dio.options.headers['X-Admin-Key'] = key;
    } else {
      dio.options.headers.remove('X-Admin-Key');
    }
  }
}
