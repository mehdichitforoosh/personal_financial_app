import 'app_notification_messages.dart';
import 'notification_service.dart';

class BudgetAlertNotificationService {
  const BudgetAlertNotificationService(this._notifications);

  final AppNotificationService _notifications;

  Future<void> notifyBudgetWarning({
    required String categoryName,
    required double percentage,
    int? id,
    bool isPersian = true,
  }) async {
    final title = AppNotificationMessages.getBudgetWarningTitle(
      categoryName,
      isPersian: isPersian,
    );
    final body = AppNotificationMessages.getBudgetWarningBody(
      categoryName,
      percentage,
      isPersian: isPersian,
    );
    await _notifications.show(
      id: id,
      title: title,
      body: body,
      payload: 'budget_alert_warning',
    );
  }

  Future<void> notifyBudgetExceeded({
    required String categoryName,
    int? id,
    bool isPersian = true,
  }) async {
    final title = AppNotificationMessages.getBudgetExceededTitle(
      categoryName,
      isPersian: isPersian,
    );
    final body = AppNotificationMessages.getBudgetExceededBody(
      categoryName,
      isPersian: isPersian,
    );
    await _notifications.show(
      id: id,
      title: title,
      body: body,
      payload: 'budget_alert_exceeded',
    );
  }

  Future<void> scheduleBudgetAlert({
    required int id,
    required DateTime scheduledAt,
    required String categoryName,
    required String title,
    required String body,
    String payload = 'budget_alert',
  }) async {
    await _notifications.schedule(
      id: id,
      scheduledAt: scheduledAt,
      title: title,
      body: body,
      payload: payload,
    );
  }

  Future<void> cancel(int id) => _notifications.cancel(id);

  Future<void> cancelAll() => _notifications.cancelAll();
}
