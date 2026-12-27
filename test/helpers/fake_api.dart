import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:i_thera_dashboard/core/cashe/cache_helper.dart';
import 'package:i_thera_dashboard/core/network/dio_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Answers DioHelper's requests from [handler] and records them.
class FakeApi implements HttpClientAdapter {
  FakeApi(this.handler);

  (int, Object?) Function(RequestOptions request) handler;
  final List<RequestOptions> requests = [];

  static Future<FakeApi> install(
    (int, Object?) Function(RequestOptions request) handler, {
    String? token,
    void Function()? onUnauthorized,
  }) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({'token': ?token});
    await CacheHelper.init();
    DioHelper.init(onUnauthorized: onUnauthorized);
    DioHelper.dio.interceptors.removeWhere((i) => i is LogInterceptor);
    final api = FakeApi(handler);
    DioHelper.dio.httpClientAdapter = api;
    return api;
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final (status, body) = handler(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
