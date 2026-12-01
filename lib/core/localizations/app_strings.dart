import 'package:flutter/widgets.dart';

import '../../features/accounts/domain/account.dart';

class AppStrings {
  const AppStrings._(this.isPersian);

  final bool isPersian;

  static AppStrings of(BuildContext context) {
    return AppStrings._(Localizations.localeOf(context).languageCode == 'fa');
  }

  String get appTitle => isPersian ? 'دارایی من' : 'My Finance';
  String get dashboard => isPersian ? 'خانه' : 'Home';
  String get activity => isPersian ? 'فعالیت' : 'Activity';
  String get more => isPersian ? 'بیشتر' : 'More';
  String get comingSoon => isPersian ? 'به‌زودی' : 'Soon';
  String get settings => isPersian ? 'تنظیمات' : 'Settings';
  String get accounts => isPersian ? 'حساب‌ها' : 'Accounts';
  String get addAccount => isPersian ? 'افزودن حساب' : 'Add account';
  String get addTransaction => isPersian ? 'ثبت تراکنش' : 'Add transaction';
  String get income => isPersian ? 'درآمد' : 'Income';
  String get expense => isPersian ? 'هزینه' : 'Expense';
  String get transfer => isPersian ? 'انتقال وجه' : 'Transfer';
  String get transferFrom => isPersian ? 'از حساب' : 'From account';
  String get transferTo => isPersian ? 'به حساب' : 'To account';
  String get transferDate => isPersian ? 'تاریخ انتقال' : 'Transfer date';
  String get transferSaved => isPersian ? 'انتقال ثبت شد.' : 'Transfer saved.';
  String get needTwoAccounts => isPersian
      ? 'برای انتقال، دست‌کم دو حساب فعال بسازید.'
      : 'Create at least two active accounts to make a transfer.';
  String get needMatchingAccount => isPersian
      ? 'حساب فعال دیگری با همین واحد پول موجود نیست.'
      : 'No other active account with the same currency is available.';
  String get transferSourceUnavailable => isPersian
      ? 'حساب مبدأ وجود ندارد یا بایگانی شده است.'
      : 'The source account is missing or archived.';
  String get transferDestinationUnavailable => isPersian
      ? 'حساب مقصد وجود ندارد یا بایگانی شده است.'
      : 'The destination account is missing or archived.';
  String get transferCurrencyMismatch => isPersian
      ? 'واحد پول حساب مبدأ و مقصد باید یکسان باشد.'
      : 'Source and destination accounts must use the same currency.';
  String get recentTransactions =>
      isPersian ? 'تراکنش‌های اخیر' : 'Recent transactions';
  String get noTransactions =>
      isPersian ? 'هنوز تراکنشی ثبت نشده است' : 'No transactions yet';
  String get addFirstTransaction => isPersian
      ? 'برای شروع، یک هزینه یا درآمد ثبت کنید.'
      : 'Record your first income or expense.';
  String get selectAccount => isPersian ? 'انتخاب حساب' : 'Select account';
  String get selectCategory =>
      isPersian ? 'انتخاب دسته‌بندی' : 'Select category';
  String get splitExpense => isPersian ? 'هزینه تفکیک‌شده' : 'Split expense';
  String get splitExpenseDescription => isPersian
      ? 'هزینه را بین چند دسته‌بندی تقسیم کنید'
      : 'Allocate this expense across categories';
  String get addSplit => isPersian ? 'افزودن بخش' : 'Add split';
  String get removeSplit => isPersian ? 'حذف بخش' : 'Remove split';
  String get splitAmount => isPersian ? 'مبلغ این بخش' : 'Split amount';
  String get splitTotalMismatch => isPersian
      ? 'مجموع بخش‌ها باید دقیقاً برابر مبلغ هزینه باشد.'
      : 'Split amounts must equal the expense total exactly.';
  String get splitNeedsTwo => isPersian
      ? 'برای تفکیک، دست‌کم دو دسته‌بندی لازم است.'
      : 'A split requires at least two categories.';
  String get amount => isPersian ? 'مبلغ' : 'Amount';
  String get payee =>
      isPersian ? 'فروشگاه یا شخص (اختیاری)' : 'Payee (optional)';
  String get note => isPersian ? 'یادداشت (اختیاری)' : 'Note (optional)';
  String get chooseAccount => isPersian
      ? 'ابتدا یک حساب بسازید تا بتوانید تراکنش ثبت کنید.'
      : 'Create an account first to record a transaction.';
  String get couldNotSaveTransaction =>
      isPersian ? 'ثبت تراکنش انجام نشد.' : 'Could not save the transaction.';
  String get transactionSaved =>
      isPersian ? 'تراکنش ثبت شد.' : 'Transaction saved.';
  String get accountName => isPersian ? 'نام حساب' : 'Account name';
  String openingBalance(String currencyCode) => isPersian
      ? 'موجودی اولیه ($currencyCode)'
      : 'Opening balance ($currencyCode)';
  String get accountType => isPersian ? 'نوع حساب' : 'Account type';
  String get currency => isPersian ? 'واحد پول' : 'Currency';
  String get bank => isPersian ? 'بانکی' : 'Bank';
  String get cash => isPersian ? 'نقدی' : 'Cash';
  String get savings => isPersian ? 'پس‌انداز' : 'Savings';
  String get wallet => isPersian ? 'کیف پول' : 'Wallet';
  String get other => isPersian ? 'سایر' : 'Other';
  String get save => isPersian ? 'ذخیره' : 'Save';
  String get cancel => isPersian ? 'انصراف' : 'Cancel';
  String get noAccounts => isPersian ? 'هنوز حسابی ندارید' : 'No accounts yet';
  String get createFirstAccount => isPersian
      ? 'برای شروع، اولین حساب خود را اضافه کنید.'
      : 'Add your first account to get started.';
  String get accountCreated =>
      isPersian ? 'حساب با موفقیت اضافه شد.' : 'Account added successfully.';
  String get nameRequired =>
      isPersian ? 'نام حساب را وارد کنید.' : 'Enter an account name.';
  String get validAmount =>
      isPersian ? 'مبلغ را با دقت معتبر وارد کنید.' : 'Enter a valid amount.';
  String get currentBalance => isPersian ? 'موجودی' : 'Balance';
  String get couldNotSave =>
      isPersian ? 'ذخیره حساب انجام نشد.' : 'Could not save the account.';
  String get couldNotLoadAccounts =>
      isPersian ? 'بارگذاری حساب‌ها انجام نشد.' : 'Could not load accounts.';
  String get couldNotLoadTransactions => isPersian
      ? 'بارگذاری تراکنش‌ها انجام نشد.'
      : 'Could not load transactions.';
  String get couldNotLoadCategories => isPersian
      ? 'بارگذاری دسته‌بندی‌ها انجام نشد.'
      : 'Could not load categories.';
  String get noCategories =>
      isPersian ? 'دسته‌بندی در دسترس نیست.' : 'No categories available.';
  String get retry => isPersian ? 'تلاش دوباره' : 'Retry';
  String get appearance => isPersian ? 'ظاهر برنامه' : 'Appearance';
  String get language => isPersian ? 'زبان' : 'Language';
  String get theme => isPersian ? 'پوسته' : 'Theme';
  String get systemTheme => isPersian ? 'سیستم' : 'System';
  String get lightTheme => isPersian ? 'روشن' : 'Light';
  String get darkTheme => isPersian ? 'تیره' : 'Dark';
  String get persian => isPersian ? 'فارسی' : 'Persian';
  String get english => isPersian ? 'انگلیسی' : 'English';
  String get financialPreferences =>
      isPersian ? 'ترجیحات مالی' : 'Financial preferences';
  String get baseCurrency => isPersian ? 'واحد پول پایه' : 'Base currency';
  String get baseCurrencyDescription => isPersian
      ? 'واحد پیش‌فرض برای گزارش‌ها و حساب‌های جدید'
      : 'Default for reports and new accounts';
  String get settingsLoadError =>
      isPersian ? 'بارگذاری تنظیمات انجام نشد.' : 'Could not load settings.';
  String get settingsSaveError =>
      isPersian ? 'ذخیره تنظیمات انجام نشد.' : 'Could not save setting.';
  String get currencyIrr => isPersian ? 'ریال ایران' : 'Iranian rial';
  String get currencyToman => isPersian ? 'تومان' : 'Toman';
  String get currencyUsd => isPersian ? 'دلار آمریکا' : 'US dollar';
  String get currencyEur => isPersian ? 'یورو' : 'Euro';
  String currencyName(String code) {
    return switch (code) {
      'IRR' => currencyIrr,
      'TOMAN' => currencyToman,
      'USD' => currencyUsd,
      'EUR' => currencyEur,
      _ => code,
    };
  }

  String get preferenceSaved =>
      isPersian ? 'تنظیمات ذخیره شد.' : 'Setting saved.';

  String get savingPreference => isPersian ? 'در حال ذخیره…' : 'Saving…';
  String get management => isPersian ? 'مدیریت' : 'Manage';
  String get planningAndWealth =>
      isPersian ? 'برنامه‌ریزی و دارایی' : 'Planning and wealth';
  String get categories => isPersian ? 'دسته‌بندی‌ها' : 'Categories';
  String get categoriesDescription => isPersian
      ? 'مدیریت دسته‌های درآمد و هزینه'
      : 'Organize income and expense';
  String get budgets => isPersian ? 'بودجه‌ها' : 'Budgets';
  String get budgetsDescription =>
      isPersian ? 'برنامه‌ریزی هزینه‌های ماهانه' : 'Plan monthly spending';
  String get portfolio => isPersian ? 'دارایی‌ها و سرمایه‌گذاری' : 'Portfolio';
  String get portfolioDescription => isPersian
      ? 'پیگیری دارایی‌ها و سرمایه‌ها'
      : 'Track assets and investments';
  String get netWorth => isPersian ? 'ارزش خالص دارایی' : 'Net worth';
  String get netWorthDescription => isPersian
      ? 'نمای کلی دارایی‌ها و بدهی‌ها'
      : 'Assets and liabilities overview';
  String get appSection => isPersian ? 'برنامه' : 'App';
  String get backup => isPersian ? 'پشتیبان‌گیری' : 'Backup';
  String get backupDescription => isPersian
      ? 'خروجی و بازیابی داده‌های محلی'
      : 'Export and restore local data';
  String get settingsDescription => isPersian
      ? 'زبان، پوسته و واحد پول پایه'
      : 'Language, theme, base currency';
  String get manageAccounts => isPersian
      ? 'حساب‌ها و موجودی‌ها را مدیریت کنید'
      : 'Manage accounts and balances';
  String accountTypeName(AccountType type) {
    return switch (type) {
      AccountType.bank => bank,
      AccountType.cash => cash,
      AccountType.savings => savings,
      AccountType.wallet => wallet,
      AccountType.other => other,
    };
  }
}
