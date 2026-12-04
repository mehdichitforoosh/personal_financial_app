import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/accounts/presentation/accounts_screen.dart';
import '../../features/accounts/presentation/account_form_screen.dart';
import '../../features/accounts/presentation/account_detail_screen.dart';
import '../../features/activity/presentation/activity_screen.dart';
import '../../features/categories/presentation/category_form_screen.dart';
import '../../features/categories/presentation/categories_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/budgets/presentation/budget_form_screen.dart';
import '../../features/budgets/presentation/budgets_screen.dart';
import '../../features/more/presentation/more_screen.dart';
import '../../features/more/presentation/backup_screen.dart';
import '../../features/portfolio/presentation/asset_detail_screen.dart';
import '../../features/portfolio/presentation/asset_form_screen.dart';
import '../../features/portfolio/presentation/holding_form_screen.dart';
import '../../features/portfolio/presentation/net_worth_screen.dart';
import '../../features/portfolio/presentation/portfolio_screen.dart';
import '../../features/portfolio/presentation/valuation_form_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/transactions/domain/transaction_kind.dart';
import '../../features/transactions/presentation/transaction_form_screen.dart';
import '../../features/transactions/presentation/transaction_correction_screen.dart';
import '../../features/transactions/presentation/transaction_list_screen.dart';
import '../../features/transfers/presentation/transfer_form_screen.dart';
import '../navigation/main_navigation_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = createAppRouter();
  ref.onDispose(router.dispose);
  return router;
});

GoRouter createAppRouter() => GoRouter(
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          MainNavigationShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => const DashboardScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/activity',
              builder: (context, state) => const ActivityScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/accounts',
              builder: (context, state) => const AccountsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/more',
              builder: (context, state) => const MoreScreen(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/accounts/new',
      builder: (context, state) => const AccountFormScreen(),
    ),
    GoRoute(
      path: '/accounts/:accountId',
      builder: (context, state) =>
          AccountDetailScreen(accountId: state.pathParameters['accountId']!),
      routes: [
        GoRoute(
          path: 'edit',
          builder: (context, state) =>
              AccountFormScreen(accountId: state.pathParameters['accountId']!),
        ),
      ],
    ),
    GoRoute(
      path: '/reports',
      builder: (context, state) => const ReportsScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(path: '/backup', builder: (context, state) => const BackupScreen()),
    GoRoute(
      path: '/portfolio',
      builder: (context, state) => const PortfolioScreen(),
    ),
    GoRoute(
      path: '/portfolio/new',
      builder: (context, state) => const AssetFormScreen(),
    ),
    GoRoute(
      path: '/portfolio/:assetId',
      builder: (context, state) =>
          AssetDetailScreen(assetId: state.pathParameters['assetId']!),
    ),
    GoRoute(
      path: '/portfolio/:assetId/edit',
      builder: (context, state) =>
          AssetFormScreen(assetId: state.pathParameters['assetId']!),
    ),
    GoRoute(
      path: '/portfolio/:assetId/holdings/new',
      builder: (context, state) =>
          HoldingFormScreen(assetId: state.pathParameters['assetId']!),
    ),
    GoRoute(
      path: '/portfolio/:assetId/holdings/:holdingId/edit',
      builder: (context, state) => HoldingFormScreen(
        assetId: state.pathParameters['assetId']!,
        holdingId: state.pathParameters['holdingId']!,
      ),
    ),
    GoRoute(
      path: '/portfolio/:assetId/valuations/new',
      builder: (context, state) =>
          ValuationFormScreen(assetId: state.pathParameters['assetId']!),
    ),
    GoRoute(
      path: '/net-worth',
      builder: (context, state) => const NetWorthScreen(),
    ),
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
    GoRoute(
      path: '/categories',
      builder: (context, state) => const CategoriesScreen(),
    ),
    GoRoute(
      path: '/categories/new',
      builder: (context, state) => const CategoryFormScreen(),
    ),
    GoRoute(
      path: '/categories/:categoryId/edit',
      builder: (context, state) =>
          CategoryFormScreen(categoryId: state.pathParameters['categoryId']!),
    ),
    GoRoute(
      path: '/transactions/:transactionId/correct',
      builder: (context, state) => TransactionCorrectionScreen(
        transactionId: state.pathParameters['transactionId']!,
      ),
    ),
    GoRoute(
      path: '/transactions/new',
      builder: (context, state) {
        final kind = state.uri.queryParameters['type'] == 'income'
            ? TransactionKind.income
            : TransactionKind.expense;
        return TransactionFormScreen(kind: kind);
      },
    ),
    GoRoute(
      path: '/expenses',
      builder: (context, state) =>
          const TransactionListScreen(kind: TransactionKind.expense),
    ),
    GoRoute(
      path: '/income',
      builder: (context, state) =>
          const TransactionListScreen(kind: TransactionKind.income),
    ),
    GoRoute(
      path: '/transfers/new',
      builder: (context, state) => const TransferFormScreen(),
    ),
  ],
);
