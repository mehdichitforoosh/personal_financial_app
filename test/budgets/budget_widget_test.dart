import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:personal_financial_app/core/localizations/persian_localizations.dart';
import 'package:personal_financial_app/features/budgets/domain/budget_repository.dart';
import 'package:personal_financial_app/features/budgets/domain/monthly_budget.dart';
import 'package:personal_financial_app/features/budgets/presentation/budget_form_screen.dart';
import 'package:personal_financial_app/features/budgets/presentation/budgets_screen.dart';
import 'package:personal_financial_app/features/budgets/providers/budget_providers.dart';

void main() {
  testWidgets('creates and edits an English monthly overall budget', (
    tester,
  ) async {
    final repository = _FakeBudgetRepository();
    await _pumpBudgetApp(tester, repository, const Locale('en'));

    expect(find.text('No budgets yet'), findsOneWidget);
    await tester.tap(find.text('Add budget'));
    await tester.pumpAndSettle();
    expect(find.text('Gregorian month'), findsOneWidget);
    expect(find.text('Overall cap (optional)'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, '1000');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repository.budgets.single.totalLimitMinor, 1000);
    await tester.tap(find.byType(ExpansionTile).first);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Only posted expenses in this exact currency are counted. Other currencies are excluded until exchange rates are supported.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Edit budget'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '2500');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(repository.budgets.single.totalLimitMinor, 2500);
  });

  testWidgets(
    'creates a Persian category-only budget and shows uncapped total',
    (tester) async {
      final repository = _FakeBudgetRepository();
      await _pumpBudgetApp(tester, repository, const Locale('fa', 'IR'));

      expect(find.text('هنوز بودجه‌ای ندارید'), findsOneWidget);
      await tester.tap(find.text('افزودن بودجه'));
      await tester.pumpAndSettle();
      expect(find.text('ماه میلادی'), findsOneWidget);
      await tester.tap(find.text('افزودن سقف دسته‌بندی'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(1), '۱۲۳۴');
      await tester.ensureVisible(find.text('ذخیره'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ذخیره'));
      await tester.pumpAndSettle();

      final budget = repository.budgets.single;
      expect(budget.totalLimitMinor, isNull);
      expect(budget.categoryActuals.single.limitMinor, 1234);
      await tester.tap(find.byType(ExpansionTile).first);
      await tester.pumpAndSettle();
      expect(find.textContaining('بدون سقف'), findsWidgets);
      expect(
        find.textContaining('سایر ارزها تا پشتیبانی از نرخ تبدیل مستثنا هستند'),
        findsOneWidget,
      );
    },
  );

  testWidgets('renders localized budget loading and error states', (
    tester,
  ) async {
    final repository = _FailingBudgetRepository();
    final router = GoRouter(
      initialLocation: '/budgets',
      routes: [
        GoRoute(
          path: '/budgets',
          builder: (context, state) => const BudgetsScreen(),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [budgetRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp.router(
          locale: const Locale('en'),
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
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Could not load budgets.'), findsOneWidget);
  });
}

Future<void> _pumpBudgetApp(
  WidgetTester tester,
  BudgetRepository repository,
  Locale locale,
) async {
  final router = GoRouter(
    initialLocation: '/budgets',
    routes: [
      GoRoute(
        path: '/budgets',
        builder: (context, state) => const BudgetsScreen(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (context, state) => const BudgetFormScreen(),
          ),
          GoRoute(
            path: ':budgetId/edit',
            builder: (context, state) =>
                BudgetFormScreen(budgetId: state.pathParameters['budgetId']!),
          ),
        ],
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [budgetRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp.router(
        locale: locale,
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
}

class _FakeBudgetRepository implements BudgetRepository {
  final List<MonthlyBudget> budgets = [];
  int _nextId = 0;

  @override
  Future<String> createBudget(MonthlyBudgetDraft draft) async {
    final id = 'budget-${_nextId++}';
    budgets.add(_fromDraft(id, draft));
    return id;
  }

  @override
  Future<void> updateBudget(String id, MonthlyBudgetDraft draft) async {
    final index = budgets.indexWhere((budget) => budget.id == id);
    budgets[index] = _fromDraft(id, draft);
  }

  @override
  Future<void> archiveBudget(String id) async {
    final index = budgets.indexWhere((budget) => budget.id == id);
    final budget = budgets[index];
    budgets[index] = MonthlyBudget(
      id: budget.id,
      month: budget.month,
      currencyCode: budget.currencyCode,
      totalLimitMinor: budget.totalLimitMinor,
      isArchived: true,
      totalActualMinor: budget.totalActualMinor,
      categoryActuals: budget.categoryActuals,
    );
  }

  @override
  Future<List<MonthlyBudget>> getBudgets() async => List.of(budgets);

  @override
  Future<List<MonthlyBudget>> getCurrentBudgets({
    required DateTime now,
  }) async => budgets
      .where(
        (budget) =>
            !budget.isArchived &&
            budget.month.year == now.year &&
            budget.month.month == now.month,
      )
      .toList();

  @override
  Future<MonthlyBudget?> getBudget(String id) async {
    for (final budget in budgets) {
      if (budget.id == id) return budget;
    }
    return null;
  }

  @override
  Future<List<String>> getActiveCurrencies() async => ['IRR', 'USD'];

  @override
  Future<List<BudgetCategoryChoice>> getActiveExpenseCategories() async => [
    const BudgetCategoryChoice(
      id: 'expense_food',
      nameFa: 'خوراک',
      nameEn: 'Food',
    ),
    const BudgetCategoryChoice(
      id: 'expense_transport',
      nameFa: 'حمل‌ونقل',
      nameEn: 'Transport',
    ),
  ];

  MonthlyBudget _fromDraft(String id, MonthlyBudgetDraft draft) {
    final names = {
      for (final category in _categoryNames) category.id: category,
    };
    return MonthlyBudget(
      id: id,
      month: draft.normalizedMonth,
      currencyCode: draft.currencyCode,
      totalLimitMinor: draft.totalLimitMinor,
      isArchived: false,
      totalActualMinor: 0,
      categoryActuals: draft.categoryLimits
          .map(
            (limit) => BudgetCategoryActual(
              categoryId: limit.categoryId,
              nameFa: names[limit.categoryId]!.nameFa,
              nameEn: names[limit.categoryId]!.nameEn,
              actualMinor: 0,
              limitMinor: limit.limitMinor,
            ),
          )
          .toList(),
    );
  }

  static const _categoryNames = [
    BudgetCategoryChoice(id: 'expense_food', nameFa: 'خوراک', nameEn: 'Food'),
    BudgetCategoryChoice(
      id: 'expense_transport',
      nameFa: 'حمل‌ونقل',
      nameEn: 'Transport',
    ),
  ];
}

class _FailingBudgetRepository extends _FakeBudgetRepository {
  @override
  Future<List<MonthlyBudget>> getBudgets() async =>
      throw StateError('test error');
}
