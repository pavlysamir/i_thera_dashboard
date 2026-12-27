import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:i_thera_dashboard/core/di/service_locator.dart' as di;
import 'package:i_thera_dashboard/features/auth/presentation/pages/login_page.dart';
import 'package:i_thera_dashboard/features/home/presentation/pages/home_screen.dart';
import 'package:i_thera_dashboard/features/notification/data/data_sources/push_notification_service.dart';
import 'package:i_thera_dashboard/main.dart';

import 'helpers/fake_api.dart';

// The real service needs an initialized Firebase app.
class _NoPush extends Fake implements PushNotificationService {}

void main() {
  Future<void> start(
    WidgetTester tester, {
    required int status,
    required bool isLoggedIn,
  }) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await FakeApi.install(
      (_) => (status, {'message': 'error'}),
      token: isLoggedIn ? 'abc' : null,
      onUnauthorized: goToLogin,
    );
    await di.sl.reset();
    await di.init();
    di.sl.unregister<PushNotificationService>();
    di.sl.registerLazySingleton<PushNotificationService>(_NoPush.new);
    await tester.pumpWidget(MyApp(isLoggedIn: isLoggedIn));
    await tester.pumpAndSettle();
  }

  testWidgets('starts on login without a token', (tester) async {
    await start(tester, status: 200, isLoggedIn: false);
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('a saved token opens the dashboard, even if the API fails', (
    tester,
  ) async {
    await start(tester, status: 500, isLoggedIn: true);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('a 401 goes back to login', (tester) async {
    await start(tester, status: 401, isLoggedIn: true);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
  });
}
