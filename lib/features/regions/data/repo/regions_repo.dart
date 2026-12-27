import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:i_thera_dashboard/core/errors/failures.dart';
import 'package:i_thera_dashboard/core/network/api_endpoints.dart';
import 'package:i_thera_dashboard/core/network/dio_helper.dart';
import 'package:i_thera_dashboard/features/regions/data/models/region_model.dart';
import 'package:i_thera_dashboard/features/regions/data/models/region_price_model.dart';

/// Every method throws a [ServerFailure] with a displayable message on error.
class RegionsRepository {
  static const _connectionError = 'تعذر الاتصال بالخادم، حاول مرة أخرى';
  static const _unexpectedError = 'حدث خطأ غير متوقع';

  Future<List<RegionModel>> getAllRegions() => _guard(() async {
    final response = await DioHelper.getData(url: ApiEndpoints.getAllRegions);
    return _readList(response.data).map((e) => RegionModel.fromJson(e)).toList();
  });

  Future<List<RegionPriceModel>> getRegionPrices() => _guard(() async {
    final response = await DioHelper.getData(url: ApiEndpoints.getRegionPrices);
    return _readList(
      response.data,
    ).map((e) => RegionPriceModel.fromJson(e)).toList();
  });

  Future<void> updateRegionPrice({
    required int id,
    required int regionId,
    required num price,
  }) => _guard(() async {
    final response = await DioHelper.postData(
      url: ApiEndpoints.updateRegionPrices,
      data: {'id': id, 'regionId': regionId, 'price': price},
    );
    _unwrap(response.data);
  });

  Future<void> addRegionPrices(List<Map<String, dynamic>> prices) =>
      _guard(() async {
        // The endpoint takes a JSON array, which DioHelper.postData can't send.
        final response = await DioHelper.dio.post(
          ApiEndpoints.addRegionPrices,
          data: prices,
        );
        _unwrap(response.data);
      });

  Future<void> deleteRegionPrice(int id) => _guard(() async {
    final response = await DioHelper.deleteData(
      url: ApiEndpoints.deleteRegionPrice,
      query: {'id': id},
    );
    _unwrap(response.data);
  });

  /// Strips the optional `result` envelope and throws if the API reported a
  /// failure inside a 200 response.
  dynamic _unwrap(dynamic body) {
    if (body is Map && body['result'] is Map) body = body['result'];
    if (body is Map && (body['success'] == false || body['isSuccess'] == false)) {
      throw ServerFailure(_messageFrom(body) ?? _unexpectedError);
    }
    return body;
  }

  List<Map<String, dynamic>> _readList(dynamic body) {
    dynamic data = _unwrap(body);
    if (data is Map) data = data['responseData'] ?? data['data'];
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on ServerFailure {
      rethrow;
    } on DioException catch (e) {
      final response = e.response;
      if (response == null) throw const ServerFailure(_connectionError);
      throw ServerFailure(
        _messageFrom(response.data) ??
            '$_unexpectedError (${response.statusCode})',
      );
    } catch (e) {
      debugPrint('Unexpected regions response: $e');
      throw const ServerFailure(_unexpectedError);
    }
  }

  String? _messageFrom(dynamic body) {
    if (body is! Map) return null;
    if (body['result'] is Map) body = body['result'];
    for (final key in ['message', 'title']) {
      final value = body[key];
      if (value is String && value.trim().isNotEmpty) return value;
    }
    return null;
  }
}
