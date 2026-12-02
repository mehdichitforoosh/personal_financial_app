import '../../../core/localizations/app_strings.dart';

extension ReportStrings on AppStrings {
  String get reports => isPersian ? 'گزارش‌ها' : 'Reports';
  String get reportsDescription => isPersian
      ? 'روند درآمد، هزینه و ترکیب مخارج را بررسی کنید.'
      : 'Explore income, expenses, and spending breakdowns.';
  String get reportDaily => isPersian ? 'روزانه' : 'Daily';
  String get reportWeekly => isPersian ? 'هفتگی' : 'Weekly';
  String get reportMonthly => isPersian ? 'ماهانه' : 'Monthly';
  String get reportYearly => isPersian ? 'سالانه' : 'Yearly';
  String get reportCustom => isPersian ? 'دلخواه' : 'Custom';
  String get reportRange => isPersian ? 'بازه گزارش' : 'Report range';
  String get reportStartDate => isPersian ? 'از تاریخ' : 'Start date';
  String get reportEndDate => isPersian ? 'تا تاریخ' : 'End date';
  String get reportCashFlow => isPersian ? 'روند جریان نقدی' : 'Cash flow';
  String get reportExpenseBreakdown =>
      isPersian ? 'ترکیب هزینه‌ها' : 'Expense breakdown';
  String get reportNetCashFlow =>
      isPersian ? 'خالص جریان نقدی' : 'Net cash flow';
  String get reportSavingsRate => isPersian ? 'نرخ پس‌انداز' : 'Savings rate';
  String get reportNoIncomeForSavingsRate => isPersian
      ? 'برای محاسبه نرخ پس‌انداز، درآمدی در این بازه ثبت نشده است.'
      : 'Savings rate is unavailable because there is no income in this period.';
  String get reportSavingsRateDeficit => isPersian
      ? 'هزینه‌ها از درآمد این بازه بیشتر بوده‌اند.'
      : 'Expenses exceeded income during this period.';
  String get reportTransactionCount =>
      isPersian ? 'تعداد تراکنش‌ها' : 'Transactions';
  String get reportNoData => isPersian
      ? 'در این بازه داده‌ای برای گزارش وجود ندارد.'
      : 'No report data for this period.';
  String get reportNoExpenses => isPersian
      ? 'در این بازه هزینه‌ای ثبت نشده است.'
      : 'No expenses in this period.';
  String get reportNoCurrency => isPersian
      ? 'واحد پولی برای نمایش وجود ندارد.'
      : 'No currency data to display.';
  String get reportCurrencyDisclosure => isPersian
      ? 'هر واحد پول جداگانه گزارش می‌شود؛ تبدیل ارز انجام نمی‌شود.'
      : 'Currencies are reported separately; no currency conversion is applied.';
  String get reportIncomeLegend => isPersian ? 'درآمد' : 'Income';
  String get reportExpenseLegend => isPersian ? 'هزینه' : 'Expense';
  String get reportCustomRangeHint => isPersian
      ? 'برای بازه دلخواه، تاریخ شروع و پایان را انتخاب کنید.'
      : 'Choose start and end dates for a custom report.';
  String get reportInvalidRange => isPersian
      ? 'تاریخ پایان نباید پیش از تاریخ شروع باشد.'
      : 'End date must not be before start date.';
  String get couldNotLoadReport =>
      isPersian ? 'بارگذاری گزارش انجام نشد.' : 'Could not load the report.';
}
