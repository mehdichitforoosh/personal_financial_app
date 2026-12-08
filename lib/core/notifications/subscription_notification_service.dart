import 'app_notification_messages.dart';
import 'notification_service.dart';

class SubscriptionNotificationService {
  const SubscriptionNotificationService(this._notifications);

  final AppNotificationService _notifications;

  Future<void> notifyTrialExpiring({
    int id = 1001,
    bool isPersian = true,
  }) async {
    await _notifications.show(
      id: id,
      title: AppNotificationMessages.resolveTrialTitle(isPersian: isPersian),
      body: AppNotificationMessages.resolveTrialBody(isPersian: isPersian),
      payload: 'subscription_trial',
    );
  }

  Future<void> scheduleTrialReminder({
    required int id,
    required DateTime scheduledAt,
    bool isPersian = true,
  }) async {
    await _notifications.schedule(
      id: id,
      scheduledAt: scheduledAt,
      title: AppNotificationMessages.resolveTrialTitle(isPersian: isPersian),
      body: AppNotificationMessages.resolveTrialBody(isPersian: isPersian),
      payload: 'subscription_trial',
    );
  }

  Future<void> notifyPlanExpiring({
    int id = 1002,
    bool isPersian = true,
  }) async {
    await _notifications.show(
      id: id,
      title: AppNotificationMessages.resolvePlanTitle(isPersian: isPersian),
      body: AppNotificationMessages.resolvePlanBody(isPersian: isPersian),
      payload: 'subscription_plan',
    );
  }

  Future<void> schedulePlanReminder({
    required int id,
    required DateTime scheduledAt,
    bool isPersian = true,
  }) async {
    await _notifications.schedule(
      id: id,
      scheduledAt: scheduledAt,
      title: AppNotificationMessages.resolvePlanTitle(isPersian: isPersian),
      body: AppNotificationMessages.resolvePlanBody(isPersian: isPersian),
      payload: 'subscription_plan',
    );
  }

  Future<void> cancel(int id) => _notifications.cancel(id);

  Future<void> cancelAll() => _notifications.cancelAll();
}
