// lib/features/notifications/cubit/notifications_cubit.dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:i_thera_dashboard/features/notification/data/models/notification_model.dart';
import 'package:i_thera_dashboard/features/notification/data/repositery/notification_repo.dart';
import 'package:i_thera_dashboard/features/notification/data/data_sources/push_notification_service.dart';
import 'package:i_thera_dashboard/features/notification/managers/cubit/notification_state.dart';

class NotificationsCubit extends Cubit<NotificationsState> {
  final NotificationsRepository notificationsRepository;
  final PushNotificationService pushNotificationService;

  List<NotificationModel> _notifications = [];

  int get unseenCount =>
      _notifications.where((n) => n.isWatched == false).length;

  NotificationsCubit({
    required this.notificationsRepository,
    required this.pushNotificationService,
  }) : super(NotificationsInitial());

  Future<void> loadNotifications() async {
    emit(NotificationsLoading());

    final result = await notificationsRepository.getNotifications();

    result.fold(
      (failure) {
        if (!isClosed) emit(NotificationsError(failure.message));
      },
      (notifications) {
        _setNotifications(notifications);
      },
    );
  }

  /// Reloads the notifications without showing a loader, to update the badge.
  Future<void> refreshNotifications() async {
    final result = await notificationsRepository.getNotifications();
    result.fold((failure) {}, _setNotifications);
  }

  Future<void> markNotificationAsWatched(int notificationId) async {
    final result = await notificationsRepository.markAsWatched(
      notificationId: notificationId,
    );

    result.fold(
      (failure) {},
      (_) => _setNotifications([
        for (final n in _notifications)
          n.id == notificationId ? n.copyWith(isWatched: true) : n,
      ]),
    );
  }

  void _setNotifications(List<NotificationModel> notifications) {
    _notifications = notifications;
    if (!isClosed) emit(NotificationsLoaded(notifications: notifications));
  }

  Future<void> sendValidationNotification(
    int? notificationType,
    int? doctorId,
    int? notificationId,
  ) async {
    // We don't necessarily need to emit state changes here unless we want to show loading/success for the push
    // For now, we just fire and forget, or log.
    await pushNotificationService.sendNotificationToDoctor(
      notificationType,
      doctorId,
      notificationId,
    );
  }
}
