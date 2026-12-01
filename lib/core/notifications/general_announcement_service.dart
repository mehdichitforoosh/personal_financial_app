import 'notification_service.dart';

class GeneralAnnouncementService {
  const GeneralAnnouncementService({required this._notifications});

  final AppNotificationService _notifications;

  Future<void> notifyAnnouncement({
    required String title,
    required String body,
    String? payload,
    int? id,
  }) async {
    await _notifications.show(
      title: title,
      body: body,
      payload: payload,
      id: id,
    );
  }

  Future<void> showAnnouncement({
    required String title,
    required String body,
    String? payload,
    int? id,
  }) => notifyAnnouncement(title: title, body: body, payload: payload, id: id);

  Future<void> sendAnnouncement({
    required String title,
    required String body,
    String? payload,
    int? id,
  }) => notifyAnnouncement(title: title, body: body, payload: payload, id: id);

  Future<void> scheduleAnnouncement({
    required int id,
    required DateTime scheduledAt,
    required String title,
    required String body,
    String? payload,
  }) async {
    await _notifications.schedule(
      id: id,
      scheduledAt: scheduledAt,
      title: title,
      body: body,
      payload: payload,
    );
  }

  Future<void> schedule({
    required int id,
    required DateTime scheduledAt,
    required String title,
    required String body,
    String? payload,
  }) => scheduleAnnouncement(
    id: id,
    scheduledAt: scheduledAt,
    title: title,
    body: body,
    payload: payload,
  );

  Future<void> cancelAnnouncement(int id) => _notifications.cancel(id);

  Future<void> cancel(int id) => _notifications.cancel(id);

  Future<void> cancelAll() => _notifications.cancelAll();
}
