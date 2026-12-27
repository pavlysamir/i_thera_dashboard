import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:i_thera_dashboard/core/cashe/cache_helper.dart';
import 'package:i_thera_dashboard/core/cashe/cashe_constance.dart';
import 'package:i_thera_dashboard/core/network/api_endpoints.dart';

class ApiInterceptor extends Interceptor {
  /// Called after the session was cleared because the API answered 401.
  final VoidCallback? onUnauthorized;

  ApiInterceptor({this.onUnauthorized});

  bool _isLoggingOut = false;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token =
        await CacheHelper.getSecureData(key: CacheConstants.token) ?? '';
    if (token != '') {
      options.headers['Authorization'] = 'Bearer $token';
    }

    options.headers['Content-Type'] = 'application/json';
    super.onRequest(options, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    // A 401 from the login endpoint means wrong credentials, not a dead session.
    if (err.response?.statusCode == 401 &&
        err.requestOptions.path != ApiEndpoints.login) {
      await _logout(err.requestOptions.headers['Authorization']);
    }
    super.onError(err, handler);
  }

  Future<void> _logout(Object? rejectedAuthorization) async {
    // Several requests can fail together; only the first one logs out.
    if (_isLoggingOut) return;
    _isLoggingOut = true;
    try {
      final token = await CacheHelper.getSecureData(key: CacheConstants.token);
      final current = token == null ? null : 'Bearer $token';
      // A late 401 for an older token must not end a newer session.
      if (rejectedAuthorization != current) return;

      await CacheHelper.deleteSecureData(key: CacheConstants.token);
      await CacheHelper.delete(key: CacheConstants.userId);
      await CacheHelper.delete(key: CacheConstants.userImage);
      onUnauthorized?.call();
    } catch (e) {
      debugPrint('Logout after 401 failed: $e');
    } finally {
      _isLoggingOut = false;
    }
  }
}
