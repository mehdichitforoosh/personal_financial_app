import '../utils/farsi_digits.dart';

class AppNotificationMessages {
  const AppNotificationMessages._();

  // Trial
  static const String trialReminderTitleFa = 'دوره آزمایش شما نزدیک به پایان است';
  static const String trialReminderBodyFa =
      '۲ روز دیگر دوره آزمایش شما به پایان می‌رسد. اشتراک را فعال کنید.';
  static const String trialReminderTitleEn = 'Your trial period is ending soon';
  static const String trialReminderBodyEn =
      'Your trial period ends in 2 days. Activate your subscription.';

  static const String trialReminderTitle = trialReminderTitleFa;
  static const String trialReminderBody = trialReminderBodyFa;

  // Plan
  static const String planReminderTitleFa = 'اشتراک شما نزدیک به پایان است';
  static const String planReminderBodyFa =
      'اشتراک شما ۲ روز دیگر منقضی می‌شود. برای ادامه استفاده، اشتراک را تمدید کنید.';
  static const String planReminderTitleEn = 'Your subscription is ending soon';
  static const String planReminderBodyEn =
      'Your subscription expires in 2 days. Renew to continue using the app.';

  static const String planReminderTitle = planReminderTitleFa;
  static const String planReminderBody = planReminderBodyFa;

  // Budget
  static String getBudgetWarningTitle(
    String category, {
    bool isPersian = true,
  }) => isPersian ? 'هشدار بودجه: $category' : 'Budget Warning: $category';

  static String getBudgetWarningBody(
    String category,
    double percentage, {
    bool isPersian = true,
  }) {
    final formattedPercentage = localizeNumber(
      percentage.toStringAsFixed(0),
      isPersian ? 'fa' : 'en',
    );
    return isPersian
        ? 'شما $formattedPercentage٪ از بودجه دسته "$category" را مصرف کرده‌اید.'
        : 'You have spent $formattedPercentage% of the budget for "$category".';
  }

  static String getBudgetExceededTitle(
    String category, {
    bool isPersian = true,
  }) => isPersian ? 'تخطی از بودجه: $category' : 'Budget Exceeded: $category';

  static String getBudgetExceededBody(
    String category, {
    bool isPersian = true,
  }) => isPersian
      ? 'بودجه در نظر گرفته شده برای دسته "$category" به اتمام رسیده است.'
      : 'The budget allocated for "$category" has been reached.';

  // Recurring
  static const String recurringReminderTitleFa = 'یادآوری تراکنش دوره‌ای';
  static const String recurringReminderTitleEn = 'Recurring Transaction Reminder';
  static const String recurringReminderTitle = recurringReminderTitleFa;

  static String getRecurringReminderBody(
    String title,
    String amount, {
    bool isPersian = true,
  }) => isPersian
      ? 'تراکنش دوره‌ای "$title" به مبلغ $amount سررسید شده است.'
      : 'Recurring transaction "$title" of amount $amount is due.';

  // Daily
  static const String dailyReminderTitleFa = 'ثبت تراکنش‌های روزانه';
  static const String dailyReminderTitleEn = 'Daily Transaction Log';
  static const String dailyReminderTitle = dailyReminderTitleFa;

  static const String dailyReminderBodyFa =
      'امروز هزینه‌ها و درآمدهای خود را ثبت نکرده‌اید. برای حفظ دقت حساب‌ها، تراکنش‌های امروز را اضافه کنید.';
  static const String dailyReminderBodyEn =
      'You haven’t recorded today’s expenses or income yet. Add today’s transactions to keep your accounts accurate.';
  static const String dailyReminderBody = dailyReminderBodyFa;

  // Resolvers
  static String resolveTrialTitle({required bool isPersian}) =>
      isPersian ? trialReminderTitleFa : trialReminderTitleEn;
  static String resolveTrialBody({required bool isPersian}) =>
      isPersian ? trialReminderBodyFa : trialReminderBodyEn;

  static String resolvePlanTitle({required bool isPersian}) =>
      isPersian ? planReminderTitleFa : planReminderTitleEn;
  static String resolvePlanBody({required bool isPersian}) =>
      isPersian ? planReminderBodyFa : planReminderBodyEn;

  static String resolveRecurringTitle({required bool isPersian}) =>
      isPersian ? recurringReminderTitleFa : recurringReminderTitleEn;

  static String resolveDailyTitle({required bool isPersian}) =>
      isPersian ? dailyReminderTitleFa : dailyReminderTitleEn;
  static String resolveDailyBody({required bool isPersian}) =>
      isPersian ? dailyReminderBodyFa : dailyReminderBodyEn;

  static const Map<String, String> all = {
    'trial_title': trialReminderTitleFa,
    'trial_body': trialReminderBodyFa,
    'trial_title_en': trialReminderTitleEn,
    'trial_body_en': trialReminderBodyEn,
    'plan_title': planReminderTitleFa,
    'plan_body': planReminderBodyFa,
    'plan_title_en': planReminderTitleEn,
    'plan_body_en': planReminderBodyEn,
    'recurring_title': recurringReminderTitleFa,
    'recurring_title_en': recurringReminderTitleEn,
    'daily_title': dailyReminderTitleFa,
    'daily_title_en': dailyReminderTitleEn,
  };
}
