import 'app_notification_messages.dart';
import 'notification_service.dart';

class RecurringTransactionNotificationService {
  const RecurringTransactionNotificationService(this._notifications);

  final AppNotificationService _notifications;

  Future<void> notifyRecurringDue({
    required String transactionTitle,
    required String amountFormatted,
    int? id,
  }) async {
    final title = AppNotificationMessages.recurringReminderTitle;
    final body = AppNotificationMessages.getRecurringReminderBody(
      transactionTitle,
      amountFormatted,
    );
    await _notifications.show(
      id: id,
      title: title,
      body: body,
      payload: 'recurring_transaction',
    );
  }

  Future<void> scheduleRecurringReminder({
    required int id,
    required DateTime scheduledAt,
    required String transactionTitle,
    required String amountFormatted,
  }) async {
    final title = AppNotificationMessages.recurringReminderTitle;
    final body = AppNotificationMessages.getRecurringReminderBody(
      transactionTitle,
      amountFormatted,
    );
    await _notifications.schedule(
      id: id,
      scheduledAt: scheduledAt,
      title: title,
      body: body,
      payload: 'recurring_transaction',
    );
  }

  Future<void> cancel(int id) => _notifications.cancel(id);

  Future<void> cancelAll() => _notifications.cancelAll();
}
