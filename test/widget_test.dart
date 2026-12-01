import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:personal_financial_app/finance_app.dart';
import 'package:personal_financial_app/core/localizations/persian_localizations.dart';
import 'package:personal_financial_app/features/accounts/providers/account_providers.dart';
import 'package:personal_financial_app/features/activity/providers/activity_providers.dart';
import 'package:personal_financial_app/features/dashboard/providers/dashboard_providers.dart';
import 'package:personal_financial_app/features/accounts/domain/account.dart';
import 'package:personal_financial_app/features/settings/domain/app_preferences.dart';
import 'package:personal_financial_app/features/settings/domain/settings_repository.dart';
import 'package:personal_financial_app/features/settings/providers/settings_providers.dart';
import 'package:personal_financial_app/features/transactions/domain/financial_transaction.dart';
import 'package:personal_financial_app/features/transactions/domain/transaction_category.dart';
import 'package:personal_financial_app/features/transactions/domain/transaction_kind.dart';
import 'package:personal_financial_app/features/transactions/domain/transaction_repository.dart';
import 'package:personal_financial_app/features/transactions/presentation/transaction_form_screen.dart';
import 'package:personal_financial_app/features/transactions/providers/transaction_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  testWidgets('dashboard shows the empty account state', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountsProvider.overrideWith((ref) async => <Account>[]),
          recentTransactionsProvider.overrideWith(
            (ref) async => <RecentTransaction>[],
          ),
          settingsRepositoryProvider.overrideWithValue(
            _FakeSettingsRepository(),
          ),
        ],
        child: const FinanceApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('هنوز حسابی ندارید'), findsOneWidget);
    expect(find.text('ثبت تراکنش'), findsOneWidget);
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
          settingsRepositoryProvider.overrideWithValue(
            _FakeSettingsRepository(),
          ),
        ],
        child: const FinanceApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('ثبت تراکنش'));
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
      3,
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
          transactionHistoryProvider.overrideWith(
            (ref) async => <RecentTransaction>[],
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
  Future<List<RecentTransaction>> getRecent({int limit = 5}) async => [];
}
