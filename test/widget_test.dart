import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:enefty_icons/enefty_icons.dart';
import 'package:personal_financial_app/finance_app.dart';
import 'package:personal_financial_app/core/localizations/persian_localizations.dart';
import 'package:personal_financial_app/features/accounts/providers/account_providers.dart';
import 'package:personal_financial_app/features/categories/providers/category_providers.dart';
import 'package:personal_financial_app/features/accounts/presentation/accounts_screen.dart';
import 'package:personal_financial_app/features/accounts/presentation/account_detail_screen.dart';
import 'package:personal_financial_app/features/activity/providers/activity_providers.dart';
import 'package:personal_financial_app/features/activity/presentation/activity_screen.dart';
import 'package:personal_financial_app/features/budgets/providers/budget_providers.dart';
import 'package:personal_financial_app/features/dashboard/providers/dashboard_providers.dart';
import 'package:personal_financial_app/features/accounts/domain/account.dart';
import 'package:personal_financial_app/features/accounts/domain/account_history_entry.dart';
import 'package:personal_financial_app/features/accounts/domain/account_repository.dart';
import 'package:personal_financial_app/features/settings/domain/app_preferences.dart';
import 'package:personal_financial_app/features/settings/domain/settings_repository.dart';
import 'package:personal_financial_app/features/settings/providers/settings_providers.dart';
import 'package:personal_financial_app/features/transactions/domain/financial_transaction.dart';
import 'package:personal_financial_app/features/transactions/domain/transaction_category.dart';
import 'package:personal_financial_app/features/transactions/domain/transaction_kind.dart';
import 'package:personal_financial_app/features/transactions/domain/transaction_repository.dart';
import 'package:personal_financial_app/features/transactions/domain/transaction_report.dart';
import 'package:personal_financial_app/features/transactions/presentation/transaction_form_screen.dart';
import 'package:personal_financial_app/features/transactions/providers/transaction_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  testWidgets('activity search applies text filter and renders matches', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _TransactionCategoriesRepository();
    final router = GoRouter(
      initialLocation: '/activity',
      routes: [
        GoRoute(
          path: '/activity',
          builder: (context, state) => const ActivityScreen(),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          transactionRepositoryProvider.overrideWithValue(repository),
          accountsProvider.overrideWith((ref) async => <Account>[]),
        ],
        child: MaterialApp.router(
          locale: const Locale('fa', 'IR'),
          supportedLocales: const [Locale('en'), Locale('fa', 'IR')],
          localizationsDelegates: const [
            CustomPersianMaterialLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('جست‌وجو و فیلتر'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Taxi');
    await tester.ensureVisible(find.text('اعمال فیلتر'));
    await tester.tap(find.text('اعمال فیلتر'));
    await tester.pumpAndSettle();

    expect(repository.lastQuery, 'Taxi');
    expect(find.text('حمل‌ونقل'), findsOneWidget);
  });

  testWidgets('dashboard shows the empty account state', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountsProvider.overrideWith((ref) async => <Account>[]),
          recentTransactionsProvider.overrideWith(
            (ref) async => <RecentTransaction>[],
          ),
          monthlyCashFlowProvider.overrideWith((ref) async => []),
          dashboardReportProvider.overrideWith(
            (ref) async => const TransactionReport(
              totals: [],
              periods: [],
              expensesByCategory: [],
            ),
          ),
          currentMonthBudgetsProvider.overrideWith((ref) async => []),
          settingsRepositoryProvider.overrideWithValue(
            _FakeSettingsRepository(),
          ),
        ],
        child: const FinanceApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('هنوز حسابی ندارید'), findsOneWidget);
    expect(find.byIcon(EneftyIcons.add_outline), findsWidgets);
  });

  testWidgets('quick add opens the localized transfer form', (tester) async {
    final accounts = [
      Account(
        id: 'checking',
        name: 'Checking',
        type: AccountType.bank,
        currencyCode: 'IRR',
        openingBalanceMinor: 0,
        currentBalanceMinor: 0,
        openingBalanceDate: DateTime(2026, 12, 1),
      ),
      Account(
        id: 'savings',
        name: 'Savings',
        type: AccountType.savings,
        currencyCode: 'IRR',
        openingBalanceMinor: 0,
        currentBalanceMinor: 0,
        openingBalanceDate: DateTime(2026, 12, 1),
      ),
      Account(
        id: 'usd',
        name: 'Dollar account',
        type: AccountType.bank,
        currencyCode: 'USD',
        openingBalanceMinor: 0,
        currentBalanceMinor: 0,
        openingBalanceDate: DateTime(2026, 12, 1),
      ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountsProvider.overrideWith((ref) async => accounts),
          recentTransactionsProvider.overrideWith(
            (ref) async => <RecentTransaction>[],
          ),
          monthlyCashFlowProvider.overrideWith((ref) async => []),
          dashboardReportProvider.overrideWith(
            (ref) async => const TransactionReport(
              totals: [],
              periods: [],
              expensesByCategory: [],
            ),
          ),
          currentMonthBudgetsProvider.overrideWith((ref) async => []),
          settingsRepositoryProvider.overrideWithValue(
            _FakeSettingsRepository(),
          ),
        ],
        child: const FinanceApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(EneftyIcons.add_outline).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('انتقال وجه'));
    await tester.pumpAndSettle();

    expect(find.text('از حساب'), findsOneWidget);
    expect(find.text('به حساب'), findsOneWidget);
    expect(find.text('تاریخ انتقال'), findsOneWidget);
    expect(find.text('انتقال وجه'), findsWidgets);
  });

  testWidgets('settings page changes app language', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountsProvider.overrideWith((ref) async => <Account>[]),
          recentTransactionsProvider.overrideWith(
            (ref) async => <RecentTransaction>[],
          ),
          monthlyCashFlowProvider.overrideWith((ref) async => []),
          dashboardReportProvider.overrideWith(
            (ref) async => const TransactionReport(
              totals: [],
              periods: [],
              expensesByCategory: [],
            ),
          ),
          currentMonthBudgetsProvider.overrideWith((ref) async => []),
          settingsRepositoryProvider.overrideWithValue(
            _FakeSettingsRepository(),
          ),
        ],
        child: const FinanceApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('بیشتر'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      4,
    );
    await tester.scrollUntilVisible(
      find.text('تنظیمات'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('تنظیمات'));
    await tester.pumpAndSettle();

    expect(find.text('تنظیمات'), findsOneWidget);
    await tester.tap(find.text('انگلیسی'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Settings'), findsOneWidget);
    await tester.ensureVisible(find.text('Gregorian'));
    await tester.tap(find.text('Gregorian'));
    await tester.pumpAndSettle();
    final gregorianChoice = tester.widget<ChoiceChip>(
      find.ancestor(
        of: find.text('Gregorian'),
        matching: find.byType(ChoiceChip),
      ),
    );
    expect(gregorianChoice.selected, isTrue);
    await tester.tap(find.text('Dark'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
  });

  testWidgets('bottom navigation opens activity, accounts, and more', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountsProvider.overrideWith((ref) async => <Account>[]),
          recentTransactionsProvider.overrideWith(
            (ref) async => <RecentTransaction>[],
          ),
          monthlyCashFlowProvider.overrideWith((ref) async => []),
          dashboardReportProvider.overrideWith(
            (ref) async => const TransactionReport(
              totals: [],
              periods: [],
              expensesByCategory: [],
            ),
          ),
          currentMonthBudgetsProvider.overrideWith((ref) async => []),
          transactionHistoryProvider.overrideWith(
            (ref) async => <RecentTransaction>[],
          ),
          categoriesProvider.overrideWith((ref) async => []),
          transactionRepositoryProvider.overrideWithValue(
            _TransactionCategoriesRepository(),
          ),
          settingsRepositoryProvider.overrideWithValue(
            _FakeSettingsRepository(),
          ),
        ],
        child: const FinanceApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('فعالیت'));
    await tester.pumpAndSettle();
    expect(find.text('فعالیت'), findsWidgets);

    await tester.tap(find.text('حساب‌ها'));
    await tester.pumpAndSettle();
    expect(find.text('افزودن حساب'), findsOneWidget);

    await tester.tap(find.text('بیشتر'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('دسته‌بندی‌ها'));
    await tester.pumpAndSettle();
    expect(find.text('افزودن دسته‌بندی'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('بودجه‌ها'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('بودجه‌ها'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('پشتیبان‌گیری'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('پشتیبان‌گیری'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('گزارش‌ها'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('گزارش‌ها'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('گزارش‌ها'));
    await tester.pumpAndSettle();
    expect(find.text('گزارش‌ها'), findsOneWidget);
    expect(find.text('روزانه'), findsOneWidget);
    expect(find.text('دلخواه'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('روند جریان نقدی'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('نرخ پس‌انداز'), findsWidgets);
    expect(find.text('ترکیب هزینه‌ها'), findsOneWidget);
  });

  testWidgets('central Quick Add button opens bottom sheet with options', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountsProvider.overrideWith((ref) async => <Account>[]),
          recentTransactionsProvider.overrideWith(
            (ref) async => <RecentTransaction>[],
          ),
          monthlyCashFlowProvider.overrideWith((ref) async => []),
          dashboardReportProvider.overrideWith(
            (ref) async => const TransactionReport(
              totals: [],
              periods: [],
              expensesByCategory: [],
            ),
          ),
          currentMonthBudgetsProvider.overrideWith((ref) async => []),
          settingsRepositoryProvider.overrideWithValue(
            _FakeSettingsRepository(),
          ),
        ],
        child: const FinanceApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(EneftyIcons.add_outline).first);
    await tester.pumpAndSettle();

    expect(find.text('هزینه'), findsWidgets);
    expect(find.text('درآمد'), findsWidgets);
    expect(find.text('انتقال وجه'), findsOneWidget);
    expect(find.text('افزودن حساب'), findsWidgets);
  });

  testWidgets('split expense form collects allocations and validates total', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/expense',
      routes: [
        GoRoute(
          path: '/expense',
          builder: (context, state) =>
              const TransactionFormScreen(kind: TransactionKind.expense),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountsProvider.overrideWith(
            (ref) async => [
              Account(
                id: 'cash',
                name: 'Cash',
                type: AccountType.cash,
                currencyCode: 'IRR',
                openingBalanceMinor: 0,
                currentBalanceMinor: 0,
                openingBalanceDate: DateTime(2026, 12, 1),
              ),
            ],
          ),
          transactionRepositoryProvider.overrideWithValue(
            _TransactionCategoriesRepository(),
          ),
        ],
        child: MaterialApp.router(
          locale: const Locale('en'),
          supportedLocales: const [Locale('en'), Locale('fa')],
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Split expense'));
    await tester.pumpAndSettle();

    final amountFields = find.byType(TextFormField);
    await tester.enterText(amountFields.at(0), '400');
    await tester.enterText(amountFields.at(1), '400');
    await tester.enterText(amountFields.at(2), '1000');
    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(
      find.text('Split amounts must equal the expense total exactly.'),
      findsOneWidget,
    );
  });

  testWidgets('split expense form labels render in Persian', (tester) async {
    final router = GoRouter(
      initialLocation: '/expense',
      routes: [
        GoRoute(
          path: '/expense',
          builder: (context, state) =>
              const TransactionFormScreen(kind: TransactionKind.expense),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountsProvider.overrideWith(
            (ref) async => [
              Account(
                id: 'cash',
                name: 'Cash',
                type: AccountType.cash,
                currencyCode: 'IRR',
                openingBalanceMinor: 0,
                currentBalanceMinor: 0,
                openingBalanceDate: DateTime(2026, 12, 1),
              ),
            ],
          ),
          transactionRepositoryProvider.overrideWithValue(
            _TransactionCategoriesRepository(),
          ),
        ],
        child: MaterialApp.router(
          locale: const Locale('fa', 'IR'),
          supportedLocales: const [Locale('en'), Locale('fa', 'IR')],
          localizationsDelegates: const [
            CustomPersianMaterialLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('هزینه تفکیک‌شده'), findsOneWidget);
    await tester.tap(find.text('هزینه تفکیک‌شده'));
    await tester.pumpAndSettle();
    expect(find.text('مبلغ این بخش 1'), findsOneWidget);
  });

  testWidgets('account list opens the account detail screen', (tester) async {
    final repository = _FakeAccountRepository();
    repository.history = [
      AccountHistoryEntry(
        id: 'sent-transfer',
        kind: AccountHistoryKind.transferSent,
        amountMinor: 700,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 1),
        otherAccountName: 'Savings',
      ),
    ];
    final router = _accountsRouter();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountRepositoryProvider.overrideWithValue(repository),
          accountsProvider.overrideWith(
            (ref) => ref.watch(accountRepositoryProvider).getAccounts(),
          ),
          accountProvider.overrideWith(
            (ref, id) =>
                ref.watch(accountRepositoryProvider).getAccountById(id),
          ),
          accountHistoryProvider.overrideWith(
            (ref, id) =>
                ref.watch(accountRepositoryProvider).getAccountHistory(id),
          ),
        ],
        child: MaterialApp.router(
          locale: const Locale('en'),
          supportedLocales: const [Locale('en'), Locale('fa')],
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Checking'));
    await tester.pumpAndSettle();

    expect(find.text('Account details'), findsOneWidget);
    expect(find.text('Balance'), findsOneWidget);
    expect(find.text('Account history'), findsOneWidget);
    expect(find.text('Transfer sent to Savings'), findsOneWidget);
    expect(find.text('−700 IRR'), findsOneWidget);
  });

  testWidgets(
    'archive requires confirmation and removes account from active list',
    (tester) async {
      final repository = _FakeAccountRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            accountRepositoryProvider.overrideWithValue(repository),
            accountsProvider.overrideWith(
              (ref) => ref.watch(accountRepositoryProvider).getAccounts(),
            ),
            accountProvider.overrideWith(
              (ref, id) =>
                  ref.watch(accountRepositoryProvider).getAccountById(id),
            ),
            accountHistoryProvider.overrideWith(
              (ref, id) =>
                  ref.watch(accountRepositoryProvider).getAccountHistory(id),
            ),
          ],
          child: MaterialApp.router(
            locale: const Locale('en'),
            supportedLocales: const [Locale('en'), Locale('fa')],
            routerConfig: _accountsRouter(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Account actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Archive account').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('will leave active lists'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repository.archived, isFalse);
      expect(find.text('Checking'), findsOneWidget);

      await tester.tap(find.byTooltip('Account actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Archive account').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Archive account').last);
      await tester.pumpAndSettle();

      expect(repository.archived, isTrue);
      expect(find.text('Checking'), findsNothing);
      expect(find.text('No accounts yet'), findsOneWidget);
    },
  );
}

GoRouter _accountsRouter() => GoRouter(
  initialLocation: '/accounts',
  routes: [
    GoRoute(
      path: '/accounts',
      builder: (context, state) => const AccountsScreen(),
    ),
    GoRoute(
      path: '/accounts/:accountId',
      builder: (context, state) =>
          AccountDetailScreen(accountId: state.pathParameters['accountId']!),
    ),
  ],
);

class _FakeAccountRepository implements AccountRepository {
  bool archived = false;
  List<AccountHistoryEntry> history = [];
  Account account = Account(
    id: 'checking',
    name: 'Checking',
    type: AccountType.bank,
    currencyCode: 'IRR',
    openingBalanceMinor: 1200,
    currentBalanceMinor: 1200,
    openingBalanceDate: DateTime(2026, 12, 1),
  );

  @override
  Future<void> createAccount(Account account) async {}

  @override
  Future<List<Account>> getAccounts() async => archived ? [] : [account];

  @override
  Future<Account?> getAccountById(String id) async =>
      id == account.id ? account.copyWithArchived(archived) : null;

  @override
  Future<void> updateAccount({
    required String id,
    required String name,
    required AccountType type,
  }) async {}

  @override
  Future<void> archiveAccount(String id) async {
    archived = true;
  }

  @override
  Future<List<AccountHistoryEntry>> getAccountHistory(
    String accountId, {
    int limit = 100,
    int offset = 0,
  }) async => history;
}

extension on Account {
  Account copyWithArchived(bool archived) => Account(
    id: id,
    name: name,
    type: type,
    currencyCode: currencyCode,
    openingBalanceMinor: openingBalanceMinor,
    currentBalanceMinor: currentBalanceMinor,
    openingBalanceDate: openingBalanceDate,
    isArchived: archived,
  );
}

class _FakeSettingsRepository implements SettingsRepository {
  AppPreferences _preferences = const AppPreferences();

  @override
  Future<AppPreferences> getPreferences() async => _preferences;

  @override
  Future<void> savePreferences(AppPreferences preferences) async {
    _preferences = preferences;
  }
}

class _TransactionCategoriesRepository implements TransactionRepository {
  String? lastQuery;

  @override
  Future<FinancialTransaction?> getTransaction(String id) async => null;

  @override
  Future<void> correct(
    String originalTransactionId,
    FinancialTransaction correction,
  ) async {
    throw StateError('The test repository does not support corrections.');
  }

  @override
  Future<void> create(FinancialTransaction transaction) async {
    throw StateError('The invalid form must not submit.');
  }

  @override
  Future<List<TransactionCategory>> getCategories(TransactionKind kind) async {
    return const [
      TransactionCategory(
        id: 'food',
        nameFa: 'خوراک',
        nameEn: 'Food',
        kind: 'expense',
      ),
      TransactionCategory(
        id: 'transport',
        nameFa: 'حمل‌ونقل',
        nameEn: 'Transport',
        kind: 'expense',
      ),
    ];
  }

  @override
  Future<List<RecentTransaction>> getHistory({int limit = 100}) async => [];

  @override
  Future<List<RecentTransaction>> searchTransactions(
    TransactionHistoryFilter filter,
  ) async {
    lastQuery = filter.query?.trim();
    return lastQuery == 'Taxi'
        ? [
            RecentTransaction(
              id: 'taxi-result',
              kind: TransactionKind.expense,
              amountMinor: 120,
              currencyCode: 'IRR',
              accountName: 'Cash',
              categoryNameFa: 'حمل‌ونقل',
              categoryNameEn: 'Taxi result',
              occurredAt: DateTime(2026, 12, 1),
            ),
          ]
        : [];
  }

  @override
  Future<List<MonthlyTransactionTotals>> getMonthlyCashFlow({
    required DateTime now,
  }) async => [];

  @override
  Future<TransactionReport> getReport(TransactionReportQuery query) async =>
      TransactionReport(
        totals: const [
          ReportCurrencyTotals(
            currencyCode: 'IRR',
            incomeMinor: 1200,
            expenseMinor: 300,
            transactionCount: 2,
          ),
        ],
        periods: [
          ReportPeriodTotals(
            periodStart: query.startDate,
            currencyCode: 'IRR',
            incomeMinor: 1200,
            expenseMinor: 300,
          ),
        ],
        expensesByCategory: const [
          ReportCategoryExpense(
            categoryId: 'expense_food',
            categoryNameFa: 'خوراک',
            categoryNameEn: 'Food',
            currencyCode: 'IRR',
            amountMinor: 300,
          ),
        ],
      );

  @override
  Future<List<RecentTransaction>> getRecent({int limit = 5}) async => [];
}
