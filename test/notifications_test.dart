import 'package:flutter_test/flutter_test.dart';
import 'package:i_thera_dashboard/features/doctor_details/data/data_sources/doctor_details_remote_data_source.dart';
import 'package:i_thera_dashboard/features/notification/data/data_sources/notification_remote_data_source.dart';
import 'package:i_thera_dashboard/features/notification/data/data_sources/push_notification_service.dart';
import 'package:i_thera_dashboard/features/notification/data/repositery/notification_impl_repo.dart';
import 'package:i_thera_dashboard/features/notification/managers/cubit/notification_cubit.dart';
import 'package:i_thera_dashboard/features/notification/managers/cubit/notification_state.dart';

import 'helpers/fake_api.dart';

class _NoPush extends Fake implements PushNotificationService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('counts isWatched == false from GetAdminNotification', () async {
    final api = await FakeApi.install(
      (r) => (
        200,
        {
          'isSuccess': true,
          'responseData': [
            {'id': 1, 'isWatched': false},
            {'id': 2, 'isWatched': true},
            {'id': 3, 'isWatched': false},
            {'id': 4},
          ],
        },
      ),
    );
    final cubit = NotificationsCubit(
      notificationsRepository: NotificationsRepositoryImpl(
        remoteDataSource: NotificationsRemoteDataSourceImpl(),
      ),
      pushNotificationService: _NoPush(),
    );
    await cubit.refreshNotifications();
    expect(api.requests.single.path, '/api/Admin/GetAdminNotification');
    expect(cubit.unseenCount, 2);

    await cubit.markNotificationAsWatched(2); // already watched
    expect(cubit.unseenCount, 2);
    await cubit.markNotificationAsWatched(1);
    expect(cubit.unseenCount, 1);
    expect(cubit.state, isA<NotificationsLoaded>());
  });

  test('doctor transactions use the current path', () async {
    final api = await FakeApi.install(
      (_) => (
        200,
        {
          'isSuccess': true,
          'responseData': {'items': []},
        },
      ),
    );
    await DoctorDetailsRemoteDataSourceImpl().getDoctorTransactions(
      doctorId: 7,
      pageNumber: 1,
      pageSize: 10,
    );
    expect(api.requests.single.path, '/api/Admin/7/transactions');
  });
}
