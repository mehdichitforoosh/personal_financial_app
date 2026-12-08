import 'app_notification_messages.dart';
import 'notification_service.dart';

class DailyReminderService {
  const DailyReminderService(this._notifications);

  final AppNotificationService _notifications;

  Future<void> notifyDailyExpensePrompt({
    int id = 3001,
    bool isPersian = true,
  }) async {
    await _notifications.show(
      id: id,
      title: AppNotificationMessages.resolveDailyTitle(isPersian: isPersian),
      body: AppNotificationMessages.resolveDailyBody(isPersian: isPersian),
      payload: 'daily_reminder',
    );
  }

  Future<void> scheduleDailyReminder({
    required int id,
    required DateTime scheduledAt,
    bool isPersian = true,
  }) async {
    await _notifications.schedule(
      id: id,
      scheduledAt: scheduledAt,
      title: AppNotificationMessages.resolveDailyTitle(isPersian: isPersian),
      body: AppNotificationMessages.resolveDailyBody(isPersian: isPersian),
      payload: 'daily_reminder',
    );
  }

  Future<void> cancel(int id) => _notifications.cancel(id);

  Future<void> cancelAll() => _notifications.cancelAll();
}
