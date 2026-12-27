import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:i_thera_dashboard/core/di/service_locator.dart';
import 'package:i_thera_dashboard/features/regions/data/repo/regions_repo.dart';
import 'package:i_thera_dashboard/features/regions/manager/regions_cubit.dart';
import 'package:i_thera_dashboard/features/regions/presentation/pages/regions_screen.dart';

import 'helpers/fake_api.dart';

void main() {
  late FakeApi api;
  late List<Map<String, Object>> prices;
  (int, Object?)? failure;

  (int, Object?) server(RequestOptions r) {
    if (r.path == '/BaseLookup/GetAllRegions') {
      return (
        200,
        [
          {'id': 10, 'nameAr': 'Alpha'},
          {'id': 20, 'nameAr': 'Beta'},
        ],
      );
    }
    if (r.path == '/api/Admin/GetRegionPrices') {
      return (
        200,
        {
          'result': {'success': true, 'data': prices},
        },
      );
    }
    if (failure != null) return failure!;
    if (r.method == 'DELETE') {
      prices.removeWhere((p) => p['id'] == r.queryParameters['id']);
    } else if (r.path == '/api/Admin/AddRegionPrices') {
      final added = (r.data as List).single as Map;
      prices.add({
        'id': 502,
        'regionId': added['regionId'],
        'regionName': 'Beta',
        'price': added['price'],
      });
    }
    return (
      200,
      {
        'result': {'success': true},
      },
    );
  }

  Future<void> open(WidgetTester tester) async {
    failure = null;
    prices = [
      {'id': 501, 'regionId': 10, 'regionName': 'Alpha', 'price': 100},
    ];
    api = await FakeApi.install(server);
    await sl.reset();
    sl.registerFactory(() => RegionsCubit(RegionsRepository()));
    await tester.pumpWidget(const MaterialApp(home: RegionsScreen()));
    await tester.pumpAndSettle();
  }

  final submit = find.byType(ElevatedButton);

  Future<void> pickBeta(WidgetTester tester) async {
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beta').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '70');
  }

  testWidgets('the add list hides priced regions, also after adding', (
    tester,
  ) async {
    await open(tester);
    List<int?> offered() => tester
        .widget<DropdownButton<int>>(find.byType(DropdownButton<int>))
        .items!
        .map((i) => i.value)
        .toList();
    expect(offered(), [20]);

    await pickBeta(tester);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(offered(), isEmpty);
    expect(find.text('70 جنيه'), findsOneWidget);
  });

  testWidgets('editing sends the price id', (tester) async {
    await open(tester);
    await tester.tap(find.text('تعديل'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '150');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    final update = api.requests.singleWhere(
      (r) => r.path == '/api/Admin/UpdateRegionPrices',
    );
    expect(update.data, {'id': 501, 'regionId': 10, 'price': 150});
  });

  testWidgets('deleting asks first, then sends the price id', (tester) async {
    await open(tester);
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(api.requests.where((r) => r.method == 'DELETE'), isEmpty);
    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();
    final delete = api.requests.singleWhere((r) => r.method == 'DELETE');
    expect(delete.path, '/api/Admin/DeleteRegionPrice');
    expect(delete.queryParameters, {'id': 501});
    expect(find.text('100 جنيه'), findsNothing);
  });

  for (final (name, response) in [
    ('HTTP 500', (500, {'message': 'Server says no'})),
    (
      'success: false in a 200',
      (
        200,
        {
          'result': {'success': false, 'message': 'Server says no'},
        },
      ),
    ),
  ]) {
    testWidgets('$name keeps the page and the input', (tester) async {
      await open(tester);
      failure = response;
      await pickBeta(tester);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Server says no'), findsOneWidget);
      expect(find.text('100 جنيه'), findsOneWidget);
      expect(find.text('70'), findsOneWidget);
    });
  }
}
