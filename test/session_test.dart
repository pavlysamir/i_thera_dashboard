import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:i_thera_dashboard/core/cashe/cache_helper.dart';
import 'package:i_thera_dashboard/core/network/api_endpoints.dart';
import 'package:i_thera_dashboard/core/network/dio_helper.dart';

import 'helpers/fake_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<String?> token() => CacheHelper.getSecureData(key: 'token');

  test('parallel 401s clear the token and log out once', () async {
    var logouts = 0;
    await FakeApi.install(
      (_) => (401, null),
      token: 'abc',
      onUnauthorized: () => logouts++,
    );
    await Future.wait([
      for (var i = 0; i < 3; i++)
        expectLater(DioHelper.getData(url: '/x'), throwsA(isA<DioException>())),
    ]);
    expect(await token(), isNull);
    expect(logouts, 1);
  });

  test('other errors keep the session', () async {
    var logouts = 0;
    final api = await FakeApi.install(
      (_) => (500, null),
      token: 'abc',
      onUnauthorized: () => logouts++,
    );
    for (final status in [400, 403, 404, 500]) {
      api.handler = (_) => (status, null);
      await expectLater(
        DioHelper.getData(url: '/x'),
        throwsA(isA<DioException>()),
      );
    }
    expect(await token(), 'abc');
    expect(logouts, 0);
  });

  test('a 401 from login is not a logout', () async {
    var logouts = 0;
    await FakeApi.install((_) => (401, null), onUnauthorized: () => logouts++);
    await expectLater(
      DioHelper.postData(url: ApiEndpoints.login, data: {}),
      throwsA(isA<DioException>()),
    );
    expect(logouts, 0);
  });

  test('a late 401 for an old token keeps the new session', () async {
    var logouts = 0;
    final api = await FakeApi.install(
      (_) => (401, null),
      token: 'old',
      onUnauthorized: () => logouts++,
    );
    api.handler = (_) {
      CacheHelper.setSecureData(key: 'token', value: 'new');
      return (401, null);
    };
    await expectLater(
      DioHelper.getData(url: '/x'),
      throwsA(isA<DioException>()),
    );
    expect(await token(), 'new');
    expect(logouts, 0);
  });
}
