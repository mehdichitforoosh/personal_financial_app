import 'package:flutter/widgets.dart';

import '../../features/accounts/domain/account.dart';
import '../../features/portfolio/domain/portfolio_models.dart';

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
  String get accountDetails => isPersian ? 'جزئیات حساب' : 'Account details';
  String get accountHistory => isPersian ? 'تاریخچه حساب' : 'Account history';
  String get accountHistoryEmpty => isPersian
      ? 'برای این حساب رویدادی ثبت نشده است.'
      : 'No events for this account yet.';
  String get accountNotFound =>
      isPersian ? 'حساب پیدا نشد.' : 'Account not found.';
  String get editAccount => isPersian ? 'ویرایش حساب' : 'Edit account';
  String get accountMetadataEditPolicy => isPersian
      ? 'ویرایش فقط نام و نوع حساب را تغییر می‌دهد. واحد پول و موجودی اولیه و تاریخ آن برای حفظ معنای سوابق مالی ثابت می‌مانند.'
      : 'Editing changes only the account name and type. Currency, opening balance, and opening date stay unchanged to preserve financial history.';
  String get accountActions => isPersian ? 'اقدامات حساب' : 'Account actions';
  String get archiveAccount => isPersian ? 'بایگانی حساب' : 'Archive account';
  String archiveAccountConfirmation(String name) => isPersian
      ? 'حساب «$name» از فهرست فعال حذف می‌شود، اما تاریخچه مالی آن حفظ خواهد شد. ادامه می‌دهید؟'
      : '“$name” will leave active lists, but its financial history will be kept. Continue?';
  String get accountArchived => isPersian
      ? 'حساب بایگانی شد؛ تاریخچه آن حفظ شده است.'
      : 'Account archived; its history was retained.';
  String get accountUpdated =>
      isPersian ? 'اطلاعات حساب به‌روز شد.' : 'Account updated.';
  String get archivedAccount => isPersian ? 'بایگانی‌شده' : 'Archived';
  String get archivedAccountCannotEdit => isPersian
      ? 'حساب بایگانی‌شده قابل ویرایش نیست.'
      : 'Archived accounts cannot be edited.';
  String get openingBalanceLabel =>
      isPersian ? 'موجودی اولیه' : 'Opening balance';
  String get openingDate => isPersian ? 'تاریخ موجودی اولیه' : 'Opening date';
  String transferSent(String account) =>
      isPersian ? 'انتقال ارسال‌شده به $account' : 'Transfer sent to $account';
  String transferReceived(String account) => isPersian
      ? 'انتقال دریافت‌شده از $account'
      : 'Transfer received from $account';
  String get loadMore => isPersian ? 'بارگذاری بیشتر' : 'Load more';
  String get historyLoadError => isPersian
      ? 'بارگذاری بیشتر انجام نشد؛ دوباره تلاش کنید.'
      : 'Could not load more history. Retry.';
  String get addTransaction => isPersian ? 'ثبت تراکنش' : 'Add transaction';
  String get income => isPersian ? 'درآمد' : 'Income';
  String get expense => isPersian ? 'هزینه' : 'Expense';
  String get correctTransaction =>
      isPersian ? 'اصلاح تراکنش' : 'Correct transaction';
  String get transactionDate => isPersian ? 'تاریخ تراکنش' : 'Transaction date';
  String get transactionCorrected => isPersian
      ? 'تراکنش اصلاح شد؛ سابقه قبلی حفظ شده است.'
      : 'Transaction corrected; the original is retained in history.';
  String get transactionCannotBeCorrected => isPersian
      ? 'این تراکنش در دسترس نیست یا قابل اصلاح نیست.'
      : 'This transaction is unavailable or cannot be corrected.';
  String get correctionConfirmation => isPersian
      ? 'تراکنش قبلی حذف نمی‌شود؛ اثر آن معکوس و سابقه آن باطل می‌شود و نسخه اصلاح‌شده به‌عنوان رویداد جدید ثبت خواهد شد.'
      : 'The original will not be deleted. Its ledger effect will be reversed, it will be marked voided, and the correction will be posted as a new event.';
  String get transfer => isPersian ? 'انتقال وجه' : 'Transfer';
  String get transfers => isPersian ? 'انتقال‌ها' : 'Transfers';
  String get transferFrom => isPersian ? 'از حساب' : 'From account';
  String get transferTo => isPersian ? 'به حساب' : 'To account';
  String get transferDate => isPersian ? 'تاریخ انتقال' : 'Transfer date';
  String get transferSaved => isPersian ? 'انتقال ثبت شد.' : 'Transfer saved.';
  String get needTwoAccounts => isPersian
      ? 'برای انتقال، دست‌کم دو حساب فعال بسازید.'
      : 'Create at least two active accounts to make a transfer.';
  String get needMatchingAccount => isPersian
      ? 'حساب فعال دیگری برای انتقال موجود نیست.'
      : 'No other active account is available for this transfer.';
  String get sourceTransferAmount =>
      isPersian ? 'مبلغ کسرشده از مبدأ' : 'Amount sent';
  String get destinationTransferAmount =>
      isPersian ? 'مبلغ دریافت‌شده در مقصد' : 'Amount received';
  String get crossCurrencyTransferDisclosure => isPersian
      ? 'هر دو مبلغ را دقیق وارد کنید. نرخ فقط به‌صورت نسبت دقیق این دو مبلغ ذخیره می‌شود؛ تبدیل یا گردکردن خودکار انجام نمی‌شود.'
      : 'Enter both amounts exactly. The rate is stored as the exact ratio of these amounts; no automatic conversion or rounding is applied.';
  String get transferSourceUnavailable => isPersian
      ? 'حساب مبدأ وجود ندارد یا بایگانی شده است.'
      : 'The source account is missing or archived.';
  String get transferDestinationUnavailable => isPersian
      ? 'حساب مقصد وجود ندارد یا بایگانی شده است.'
      : 'The destination account is missing or archived.';
  String get transferCurrencyMismatch => isPersian
      ? 'واحد پول و مبلغ انتقال با حساب‌های انتخاب‌شده سازگار نیست.'
      : 'Transfer currencies and amounts do not match the selected accounts.';
  String get recentTransactions =>
      isPersian ? 'تراکنش‌های اخیر' : 'Recent transactions';
  String get viewAll => isPersian ? 'مشاهده همه' : 'View All';
  String get thisMonth => isPersian ? 'این ماه' : 'this month';
  String get notifications => isPersian ? 'اعلان‌ها' : 'Notifications';
  String get balance => isPersian ? 'موجودی کل' : 'Balance';
  String get monthlyCashFlow => isPersian
      ? 'درآمد و هزینه این ماه تا امروز'
      : 'Income and expenses month to date';
  String get monthToDate =>
      isPersian ? 'از ابتدای ماه تا امروز' : 'Month to date';
  String get noMonthlyTransactions => isPersian
      ? 'هنوز درآمد یا هزینه‌ای در این ماه ثبت نشده است.'
      : 'No posted income or expenses this month yet.';
  String get monthlyCurrencyDisclosure => isPersian
      ? 'مبالغ هر واحد پول جداگانه نمایش داده می‌شوند؛ هیچ تبدیل ارزی انجام نمی‌شود.'
      : 'Totals are shown separately for each currency; no currency conversion is performed.';
  String get monthlyBudgetProgress =>
      isPersian ? 'پیشرفت بودجه این ماه' : 'This month’s budget progress';
  String get noCurrentBudget => isPersian
      ? 'برای این ماه بودجه فعالی ندارید.'
      : 'No active budget is configured for this month.';
  String get manageBudgets => isPersian ? 'مدیریت بودجه‌ها' : 'Manage budgets';
  String get couldNotLoadMonthlySummary => isPersian
      ? 'بارگذاری خلاصه ماهانه انجام نشد.'
      : 'Could not load the monthly summary.';
  String get couldNotLoadBudgetProgress => isPersian
      ? 'بارگذاری پیشرفت بودجه انجام نشد.'
      : 'Could not load budget progress.';
  String monthlyBudgetCurrencyDisclosure(String currencyCode) => isPersian
      ? 'هزینه‌های این بودجه طبق خلاصه ماهانه بودجه و فقط با واحد پول $currencyCode محاسبه می‌شوند؛ ارزهای دیگر تبدیل نمی‌شوند.'
      : 'Budget figures use the budget repository summary in $currencyCode only; other currencies are not converted.';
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
  String get accountNumber =>
      isPersian ? 'شماره حساب / کارت' : 'Account / Card Number';
  String openingBalance(String currencyCode) => isPersian
      ? 'موجودی اولیه'
      : 'Opening balance';
  String get accountType => isPersian ? 'نوع حساب' : 'Account type';
  String get currency => isPersian ? 'واحد پول' : 'Currency';
  String get bank => isPersian ? 'بانک' : 'Bank';
  String get cash => isPersian ? 'نقدی' : 'Cash';
  String get savings => isPersian ? 'پس‌انداز' : 'Savings';
  String get wallet => isPersian ? 'کیف پول' : 'Wallet';
  String get other => isPersian ? 'سایر' : 'Other';
  String get cancel => isPersian ? 'انصراف' : 'Cancel';
  String get proceed => isPersian ? 'ثبت و ادامه' : 'Proceed';
  String get overdrawn => isPersian ? 'بدهکار' : 'Overdrawn';
  String get negativeBalanceWarningTitle =>
      isPersian ? 'هشدار موجودی منفی' : 'Negative Balance Warning';
  String negativeBalanceWarningContent(String accountName, String newBalance) =>
      isPersian
          ? 'ثبت این مورد، موجودی حساب «$accountName» را به $newBalance خواهد رساند. آیا مایل به ثبت هستید؟'
          : 'This entry will result in a negative balance of $newBalance for "$accountName". Do you want to proceed?';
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
  String get calendarSystem => isPersian ? 'تقویم' : 'Calendar';
  String get calendarSystemDescription => isPersian
      ? 'تقویم شمسی یا میلادی برای نمایش تاریخ‌ها'
      : 'Calendar used to display and select dates';
  String get shamsiCalendar => isPersian ? 'شمسی' : 'Shamsi';
  String get gregorianCalendar => isPersian ? 'میلادی' : 'Gregorian';
  String get baseCurrency => isPersian ? 'واحد پول پایه' : 'Base currency';
  String get baseCurrencyDescription => isPersian
      ? 'واحد پیش‌فرض برای گزارش‌ها و حساب‌های جدید'
      : 'Default for reports and new accounts';
  String get settingsLoadError =>
      isPersian ? 'بارگذاری تنظیمات انجام نشد.' : 'Could not load settings.';
  String get settingsSaveError =>
      isPersian ? 'ذخیره تنظیمات انجام نشد.' : 'Could not save setting.';
  String get currencyIrr => isPersian ? 'ریال ایران' : 'Iranian rial';
  String get currencyUsd => isPersian ? 'دلار آمریکا' : 'US dollar';
  String get currencyEur => isPersian ? 'یورو' : 'Euro';
  String currencyName(String code) {
    return switch (code) {
      'IRR' => currencyIrr,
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
  String get manageExpenses =>
      isPersian ? 'مدیریت هزینه‌ها' : 'Manage expenses';
  String get manageIncome =>
      isPersian ? 'مدیریت درآمدها' : 'Manage income';
  String get expensesDescription =>
      isPersian ? 'مشاهده و فیلتر هزینه‌ها' : 'View and filter expenses';
  String get incomeDescription =>
      isPersian ? 'مشاهده و فیلتر درآمدها' : 'View and filter income';
  String get addExpense => isPersian ? 'افزودن هزینه' : 'Add expense';
  String get addIncome => isPersian ? 'افزودن درآمد' : 'Add income';
  String get sortBy => isPersian ? 'مرتب‌سازی' : 'Sort by';
  String get sortNewest => isPersian ? 'جدیدترین' : 'Newest';
  String get sortOldest => isPersian ? 'قدیمی‌ترین' : 'Oldest';
  String get sortHighest => isPersian ? 'بیشترین مبلغ' : 'Highest amount';
  String get sortLowest => isPersian ? 'کمترین مبلغ' : 'Lowest amount';
  String get addCategory => isPersian ? 'افزودن دسته‌بندی' : 'Add category';
  String get editCategory => isPersian ? 'ویرایش دسته‌بندی' : 'Edit category';
  String get categoryName => isPersian ? 'نام دسته‌بندی' : 'Category name';
  String get categoryNameRequired => isPersian
      ? 'نام دسته‌بندی را وارد کنید.'
      : 'Enter the category name.';
  String get categoryType => isPersian ? 'نوع دسته‌بندی' : 'Category type';
  String get allCategories => isPersian ? 'همه' : 'All';
  String get systemCategory => isPersian ? 'پیش‌فرض' : 'Built-in';
  String get customCategory => isPersian ? 'شخصی' : 'Custom';
  String get archiveCategory =>
      isPersian ? 'بایگانی دسته‌بندی' : 'Archive category';
  String get categoryActions =>
      isPersian ? 'اقدامات دسته‌بندی' : 'Category actions';
  String archiveCategoryConfirmation(String name) => isPersian
      ? '«$name» بایگانی می‌شود. سوابق تراکنش‌ها حفظ خواهند شد. ادامه می‌دهید؟'
      : '“$name” will be archived. Transaction history will be retained. Continue?';
  String get categoryArchived => isPersian
      ? 'دسته‌بندی بایگانی شد؛ سوابق حفظ شده‌اند.'
      : 'Category archived; history was retained.';
  String get categoryCreated =>
      isPersian ? 'دسته‌بندی اضافه شد.' : 'Category added.';
  String get categoryUpdated =>
      isPersian ? 'دسته‌بندی به‌روز شد.' : 'Category updated.';
  String get duplicateCategoryName => isPersian
      ? 'این نام برای این نوع دسته‌بندی قبلاً استفاده شده است.'
      : 'A category with this name already exists for this type.';
  String get noCategoriesForType => isPersian
      ? 'دسته‌بندی‌ای برای این نوع وجود ندارد.'
      : 'No categories of this type.';
  String get archivedCategory => isPersian ? 'بایگانی‌شده' : 'Archived';
  String get categoryReadOnly => isPersian
      ? 'دسته‌بندی‌های پیش‌فرض قابل ویرایش یا بایگانی نیستند.'
      : 'Built-in categories cannot be edited or archived.';
  String get couldNotLoadCategory =>
      isPersian ? 'بارگذاری دسته‌بندی انجام نشد.' : 'Could not load category.';
  String get couldNotSaveCategory =>
      isPersian ? 'ذخیره دسته‌بندی انجام نشد.' : 'Could not save category.';
  String get budgets => isPersian ? 'بودجه‌ها' : 'Budgets';
  String get budgetsDescription =>
      isPersian ? 'برنامه‌ریزی هزینه‌های ماهانه' : 'Plan monthly spending';
  String get monthlyBudgets =>
      isPersian ? 'بودجه‌های ماهانه' : 'Monthly budgets';
  String get addBudget => isPersian ? 'افزودن بودجه' : 'Add budget';
  String get editBudget => isPersian ? 'ویرایش بودجه' : 'Edit budget';
  String get budgetMonth => isPersian ? 'ماه بودجه' : 'Budget month';
  String get totalLimit =>
      isPersian ? 'سقف کل' : 'Overall cap';
  String get budgetOverspent =>
      isPersian ? 'فراتر از بودجه' : 'Over budget';
  String get categoryLimits => isPersian ? 'سقف دسته‌بندی‌ها' : 'Category caps';
  String get addCategoryLimit =>
      isPersian ? 'افزودن سقف دسته‌بندی' : 'Add category cap';
  String get removeCategoryLimit =>
      isPersian ? 'حذف سقف دسته‌بندی' : 'Remove category cap';
  String get noBudgets => isPersian ? 'هنوز بودجه‌ای ندارید' : 'No budgets yet';
  String get createFirstBudget => isPersian
      ? 'برای پیگیری هزینه‌ها یک بودجه ماهانه بسازید.'
      : 'Create a monthly budget to track spending.';
  String get budgetCreated => isPersian ? 'بودجه ذخیره شد.' : 'Budget saved.';
  String get budgetUpdated =>
      isPersian ? 'بودجه به‌روز شد.' : 'Budget updated.';
  String get budgetArchived =>
      isPersian ? 'بودجه بایگانی شد.' : 'Budget archived.';
  String get archiveBudget => isPersian ? 'بایگانی بودجه' : 'Archive budget';
  String get archiveBudgetConfirmation => isPersian
      ? 'این بودجه از فهرست فعال خارج می‌شود؛ سوابق آن حفظ خواهد شد. ادامه می‌دهید؟'
      : 'This budget will leave active lists, but its history will be retained. Continue?';
  String get archivedBudget => isPersian ? 'بایگانی‌شده' : 'Archived';
  String get endedBudget => isPersian ? 'ماه گذشته' : 'Ended';
  String get spent => isPersian ? 'هزینه‌شده' : 'Spent';
  String get remaining => isPersian ? 'باقی‌مانده' : 'Remaining';
  String get uncapped => isPersian ? 'بدون سقف' : 'Uncapped';
  String get noBudgetLimit =>
      isPersian ? 'حداقل یک سقف تعیین کنید.' : 'Set at least one cap.';
  String get budgetCurrencyDisclosure => isPersian
      ? 'فقط هزینه‌های ثبت‌شده با همین واحد پول محاسبه می‌شوند؛ سایر ارزها تا پشتیبانی از نرخ تبدیل مستثنا هستند.'
      : 'Only posted expenses in this exact currency are counted. Other currencies are excluded until exchange rates are supported.';
  String get couldNotLoadBudgets =>
      isPersian ? 'بارگذاری بودجه‌ها انجام نشد.' : 'Could not load budgets.';
  String get couldNotLoadBudgetOptions => isPersian
      ? 'بارگذاری ارزها یا دسته‌بندی‌ها انجام نشد.'
      : 'Could not load currencies or categories.';
  String get couldNotSaveBudget =>
      isPersian ? 'ذخیره بودجه انجام نشد.' : 'Could not save budget.';
  String get budgetActions => isPersian ? 'اقدامات بودجه' : 'Budget actions';
  String get portfolio => isPersian ? 'دارایی‌ها و سرمایه‌گذاری' : 'Portfolio';
  String get portfolioDescription => isPersian
      ? 'پیگیری دارایی‌ها و سرمایه‌ها'
      : 'Track assets and investments';
  String get netWorth =>
      isPersian ? 'برآورد دارایی‌های پیگیری‌شده' : 'Tracked assets estimate';
  String get netWorthDescription => isPersian
      ? 'موجودی و ارزش دارایی‌های پیگیری‌شده؛ بدهی‌ها ثبت نمی‌شوند'
      : 'Tracked asset values and balances; liabilities are not tracked';
  String get addAsset => isPersian ? 'افزودن دارایی' : 'Add asset';
  String get assetDetails => isPersian ? 'جزئیات دارایی' : 'Asset details';
  String get editAsset => isPersian ? 'ویرایش مشخصات' : 'Edit details';
  String get assetName => isPersian ? 'نام دارایی' : 'Asset name';
  String get assetClass => isPersian ? 'دسته دارایی' : 'Asset class';
  String get quantityUnit => isPersian ? 'واحد مقدار' : 'Quantity unit';
  String get valuationCurrency =>
      isPersian ? 'ارز ارزش‌گذاری' : 'Valuation currency';
  String get createHolding =>
      isPersian ? 'افزودن دارایی نگهداری‌شده' : 'Add holding';
  String get editHolding => isPersian ? 'ویرایش مقدار' : 'Edit holding';
  String get quantity => isPersian ? 'مقدار' : 'Quantity';
  String get quantityScale =>
      isPersian ? 'دقت مقدار (۰ تا ۶)' : 'Quantity precision (0–6)';
  String get acquisitionCost =>
      isPersian ? 'بهای تمام‌شده (اختیاری)' : 'Acquisition cost (optional)';
  String get costCurrency => isPersian ? 'ارز بهای تمام‌شده' : 'Cost currency';
  String get acquisitionDate =>
      isPersian ? 'تاریخ خرید (اختیاری)' : 'Acquired date (optional)';
  String get addValuation => isPersian ? 'ثبت ارزش‌گذاری' : 'Add valuation';
  String get valuationHistory =>
      isPersian ? 'تاریخچه ارزش‌گذاری' : 'Valuation history';
  String get totalValue => isPersian ? 'ارزش کل' : 'Total value';
  String get valuationDate => isPersian ? 'تاریخ ارزش‌گذاری' : 'Valuation date';
  String get valuationSource =>
      isPersian ? 'منبع (اختیاری)' : 'Source (optional)';
  String get sourceNote => isPersian ? 'یادداشت (اختیاری)' : 'Note (optional)';
  String get save => isPersian ? 'ذخیره' : 'Save';
  String get validRequired =>
      isPersian ? 'این مقدار الزامی است.' : 'This field is required.';
  String get validQuantity => isPersian
      ? 'مقدار معتبر و مثبت وارد کنید.'
      : 'Enter a valid positive quantity.';
  String get validPositiveValue => isPersian
      ? 'مبلغ معتبر و مثبت وارد کنید.'
      : 'Enter a valid positive amount.';
  String get noAssets =>
      isPersian ? 'هنوز دارایی ثبت نشده است.' : 'No assets yet.';
  String get noHoldings => isPersian
      ? 'برای این دارایی مقداری ثبت نشده است.'
      : 'No holdings recorded for this asset.';
  String get noValuations =>
      isPersian ? 'هنوز ارزش‌گذاری ثبت نشده است.' : 'No valuations yet.';
  String get portfolioEmptyHint => isPersian
      ? 'دارایی دستی خود را برای شروع اضافه کنید.'
      : 'Add a manually tracked asset to get started.';
  String get archiveAsset => isPersian ? 'بایگانی دارایی' : 'Archive asset';
  String archiveAssetConfirmation(String name) => isPersian
      ? '«$name» از فهرست فعال خارج می‌شود؛ مقدارها و تاریخچه حفظ می‌شوند. ادامه می‌دهید؟'
      : '“$name” will leave active lists; holdings and history will be retained. Continue?';
  String get assetArchived => isPersian
      ? 'دارایی بایگانی شد؛ سوابق حفظ شدند.'
      : 'Asset archived; records were retained.';
  String get assetSaved => isPersian ? 'دارایی ذخیره شد.' : 'Asset saved.';
  String get holdingSaved => isPersian ? 'مقدار ذخیره شد.' : 'Holding saved.';
  String get valuationSaved =>
      isPersian ? 'ارزش‌گذاری ثبت شد.' : 'Valuation saved.';
  String get couldNotLoadPortfolio =>
      isPersian ? 'بارگذاری دارایی‌ها انجام نشد.' : 'Could not load portfolio.';
  String get couldNotLoadAsset => isPersian
      ? 'بارگذاری جزئیات دارایی انجام نشد.'
      : 'Could not load asset details.';
  String get couldNotSavePortfolio =>
      isPersian ? 'ذخیره اطلاعات انجام نشد.' : 'Could not save portfolio data.';
  String get trackedAssets =>
      isPersian ? 'دارایی‌های پیگیری‌شده' : 'Tracked assets';
  String get cashAccounts =>
      isPersian ? 'موجودی حساب‌های فعال' : 'Active cash account balances';
  String get liabilitiesNotTracked => isPersian
      ? 'بدهی‌ها در این نسخه پیگیری نمی‌شوند؛ این صفحه ارزش خالص کامل را نشان نمی‌دهد.'
      : 'Liabilities are not tracked yet; this is not a complete net-worth figure.';
  String get noTrackedAssets => isPersian
      ? 'دارایی یا موجودی فعالی برای نمایش نیست.'
      : 'No active assets or account balances to show.';
  String get currencyTotalsDisclosure => isPersian
      ? 'مبالغ به تفکیک ارز نمایش داده می‌شوند و با یکدیگر جمع یا تبدیل نمی‌شوند.'
      : 'Amounts are grouped by currency and are neither added together nor converted.';
  String get noProfitLossDisclosure => isPersian
      ? 'سود و زیان محاسبه نمی‌شود؛ دفتر کامل خریدوفروش در دسترس نیست.'
      : 'Profit and loss are not calculated because a complete trade ledger is not available.';
  String assetClassName(AssetClass value) => switch (value) {
    AssetClass.gold => isPersian ? 'طلا' : 'Gold',
    AssetClass.shares => isPersian ? 'سهام' : 'Shares',
    AssetClass.funds => isPersian ? 'صندوق' : 'Funds',
    AssetClass.crypto => isPersian ? 'رمزارز' : 'Crypto',
    AssetClass.fx => isPersian ? 'ارز خارجی' : 'FX',
    AssetClass.property => isPersian ? 'ملک' : 'Property',
    AssetClass.vehicle => isPersian ? 'خودرو' : 'Vehicle',
    AssetClass.other => isPersian ? 'سایر' : 'Other',
  };
  String get appSection => isPersian ? 'برنامه' : 'App';
  String get backup => isPersian ? 'پشتیبان‌گیری' : 'Backup';
  String get backupDescription => isPersian
      ? 'خروجی و بازیابی داده‌های محلی'
      : 'Export and restore local data';
  String get backupEncryptionNotice => isPersian
      ? 'فایل پشتیبان با رمز عبور شما رمزگذاری می‌شود.'
      : 'The backup file is encrypted with your passphrase.';
  String get backupPassphraseWarning => isPersian
      ? 'اگر این عبارت را فراموش کنید، بازیابی پشتیبان ممکن نیست. آن را در جای امنی نگه دارید.'
      : 'If you forget this passphrase, the backup cannot be recovered. Keep it somewhere safe.';
  String get backupAttachmentsNotice => isPersian
      ? 'تصاویر و پیوست‌ها در این نسخه از پشتیبان‌گیری نمی‌شوند.'
      : 'Receipt images and other attachments are not included in this backup.';
  String get createBackup => isPersian ? 'ایجاد پشتیبان' : 'Create backup';
  String get restoreBackup => isPersian ? 'بازیابی پشتیبان' : 'Restore backup';
  String get backupPassphrase => isPersian ? 'عبارت عبور' : 'Passphrase';
  String get confirmBackupPassphrase =>
      isPersian ? 'تکرار عبارت عبور' : 'Confirm passphrase';
  String get backupPassphraseTooShort => isPersian
      ? 'عبارت عبور باید حداقل ۸ نویسه باشد.'
      : 'The passphrase must be at least 8 characters.';
  String get backupPassphraseMismatch =>
      isPersian ? 'عبارت‌های عبور یکسان نیستند.' : 'Passphrases do not match.';
  String get restoreConfirmation => isPersian
      ? 'با بازیابی، تمام داده‌های فعلی با اطلاعات داخل پشتیبان جایگزین می‌شوند. این کار قابل بازگشت نیست.'
      : 'Restoring replaces all current data with the contents of this backup. This cannot be undone.';
  String get backupCreated =>
      isPersian ? 'فایل پشتیبان ذخیره شد.' : 'Backup file saved.';
  String get backupRestored => isPersian
      ? 'پشتیبان با موفقیت بازیابی شد.'
      : 'Backup restored successfully.';
  String get backupFailed => isPersian
      ? 'عملیات پشتیبان‌گیری ناموفق بود:'
      : 'Backup operation failed:';
  String get continueLabel => isPersian ? 'ادامه' : 'Continue';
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
