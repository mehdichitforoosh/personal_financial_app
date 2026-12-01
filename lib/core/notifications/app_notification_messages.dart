class AppNotificationMessages {
  const AppNotificationMessages._();

  static const String trialReminderTitle = 'دوره آزمایش شما نزدیک به پایان است';
  static const String trialReminderBody =
      '۲ روز دیگر دوره آزمایش شما به پایان می‌رسد. اشتراک را فعال کنید.';
  static const String planReminderTitle = 'اشتراک شما نزدیک به پایان است';
  static const String planReminderBody =
      'اشتراک شما ۲ روز دیگر منقضی می‌شود. برای ادامه استفاده، اشتراک را تمدید کنید.';

  static const Map<String, String> all = {
    'trial_title': trialReminderTitle,
    'trial_body': trialReminderBody,
    'plan_title': planReminderTitle,
    'plan_body': planReminderBody,
  };
}
