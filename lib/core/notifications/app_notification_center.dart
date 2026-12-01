import 'notification_service.dart';

class AppNotificationCenter {
  const AppNotificationCenter(this.notifications);

  final AppNotificationService notifications;

  Future<void> notifyUser({
    required String title,
    required String body,
    String? payload,
    int? id,
  }) async {
    await notifications.show(
      title: title,
      body: body,
      payload: payload,
      id: id,
    );
  }

  Future<void> sendAnnouncement({
    required String title,
    required String body,
    String? payload,
    int? id,
  }) async {
    await notifications.show(
      title: title,
      body: body,
      payload: payload,
      id: id,
    );
  }

  Future<void> scheduleReminder({
    required int id,
    required DateTime scheduledAt,
    required String title,
    required String body,
    String? payload,
  }) async {
    await notifications.schedule(
      id: id,
      scheduledAt: scheduledAt,
      title: title,
      body: body,
      payload: payload,
    );
  }

  Future<void> cancelReminder(int id) => notifications.cancel(id);

  Future<void> cancelAll() => notifications.cancelAll();
}
