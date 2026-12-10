import 'package:dio/dio.dart';
import 'package:mobile/core/error/app_failure.dart';
import 'package:mobile/core/error/failure_mapper.dart';
import 'package:mobile/services/api/api_client.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'api_service.g.dart';

/// Turns a decoded JSON body into a model. Throwing from here is expected when
/// the body has the wrong shape; [ApiService] reports it as [ParseFailure].
typedef Decoder<T> = T Function(Object? json);

/// The typed HTTP layer every remote data source goes through.
///
/// It sits on top of the app's single [Dio] (see `api_client.dart`), so the
/// cookie jar, base URL and Origin header stay exactly as configured there.
/// What it adds is the guarantee that a caller gets either a decoded model or
/// an [AppFailure], never a `DioException` or a cast error.
class ApiService {
  const ApiService(this._dio);

  final Dio _dio;

  Future<T> get<T>(
    String path, {
    required Decoder<T> decode,
    Map<String, dynamic>? query,
  }) => _send(() => _dio.get<Object?>(path, queryParameters: query), decode);

  Future<T> post<T>(String path, {Object? body, required Decoder<T> decode}) =>
      _send(() => _dio.post<Object?>(path, data: body), decode);

  Future<T> put<T>(String path, {Object? body, required Decoder<T> decode}) =>
      _send(() => _dio.put<Object?>(path, data: body), decode);

  Future<T> patch<T>(String path, {Object? body, required Decoder<T> decode}) =>
      _send(() => _dio.patch<Object?>(path, data: body), decode);

  /// Sends a DELETE and ignores the body.
  Future<void> delete(String path) =>
      _send(() => _dio.delete<Object?>(path), (_) {});

  Future<T> _send<T>(
    Future<Response<Object?>> Function() request,
    Decoder<T> decode,
  ) async {
    final Response<Object?> response;
    try {
      response = await request();
    } on DioException catch (e) {
      throw mapDioException(e);
    }

    try {
      return decode(response.data);
    } on AppFailure {
      rethrow;
    } catch (e) {
      // A cast or FormatException from the decoder: the body did not match
      // the model. Only the cause is kept, never the body, which may carry
      // tokens or personal data.
      throw ParseFailure(e);
    }
  }
}

/// JSON helpers for decoders, so each data source does not repeat the casts.
abstract final class Json {
  /// The body as an object, or a [FormatException].
  static Map<String, dynamic> object(Object? json) {
    if (json is Map<String, dynamic>) return json;
    throw FormatException('Expected a JSON object, got ${json.runtimeType}');
  }

  /// The body as a list of objects mapped through [fromJson].
  static List<T> list<T>(
    Object? json,
    T Function(Map<String, dynamic> json) fromJson,
  ) {
    if (json is! List) {
      throw FormatException('Expected a JSON array, got ${json.runtimeType}');
    }
    return [for (final item in json) fromJson(object(item))];
  }
}

@Riverpod(keepAlive: true)
ApiService apiService(Ref ref) => ApiService(ref.watch(dioProvider));
