import '../../../core/localizations/app_strings.dart';

extension ActivityStrings on AppStrings {
  String get filterTransactions =>
      isPersian ? 'جست‌وجو و فیلتر' : 'Search and filter';
  String get searchHint =>
      isPersian ? 'فروشگاه، یادداشت یا دسته‌بندی' : 'Payee, note, or category';
  String get allTransactions => isPersian ? 'همه' : 'All';
  String get filterAccount => isPersian ? 'حساب' : 'Account';
  String get filterCategory => isPersian ? 'دسته‌بندی' : 'Category';
  String get filterCurrency => isPersian ? 'واحد پول' : 'Currency';
  String get filterFromDate => isPersian ? 'از تاریخ' : 'From date';
  String get filterToDate => isPersian ? 'تا تاریخ' : 'To date';
  String get filterMinimumAmount => isPersian ? 'حداقل مبلغ' : 'Minimum amount';
  String get filterMaximumAmount =>
      isPersian ? 'حداکثر مبلغ' : 'Maximum amount';
  String get filterAmountNeedsCurrency => isPersian
      ? 'برای فیلتر مبلغ، واحد پول را انتخاب کنید.'
      : 'Select a currency to filter by amount.';
  String get filterAmountInvalid =>
      isPersian ? 'محدوده مبلغ معتبر نیست.' : 'Enter a valid amount range.';
  String get applyFilters => isPersian ? 'اعمال فیلتر' : 'Apply filters';
  String get clearFilters => isPersian ? 'پاک‌کردن' : 'Clear';
  String get chooseDateRange =>
      isPersian ? 'انتخاب بازه تاریخ' : 'Choose date range';
  String get noMatchingTransactions => isPersian
      ? 'تراکنشی با این فیلترها پیدا نشد.'
      : 'No matching transactions.';
  String get loadMore => isPersian ? 'نمایش موارد بیشتر' : 'Load more';
  String get loadingMore => isPersian ? 'در حال بارگذاری…' : 'Loading…';
  String get allAccounts => isPersian ? 'همه حساب‌ها' : 'All accounts';
  String get allCategoriesFilter =>
      isPersian ? 'همه دسته‌بندی‌ها' : 'All categories';
}
