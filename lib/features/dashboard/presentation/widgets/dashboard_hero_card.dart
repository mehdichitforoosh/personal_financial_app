import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localizations/app_strings.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../accounts/domain/account.dart';
import '../../../transactions/domain/transaction_report.dart';
import '../../providers/dashboard_providers.dart';

class DashboardHeroCard extends ConsumerWidget {
  const DashboardHeroCard({required this.accounts, super.key});

  final List<Account> accounts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final reportAsync = ref.watch(dashboardReportProvider);

    // Calculate total net balance across accounts
    final activeAccounts = accounts.where((a) => !a.isArchived).toList();
    final primaryCurrency = activeAccounts.isNotEmpty
        ? activeAccounts.first.currencyCode
        : 'USD';
    final totalBalanceMinor = activeAccounts
        .where((a) => a.currencyCode == primaryCurrency)
        .fold<int>(0, (sum, a) => sum + a.currentBalanceMinor);

    final formattedTotal = MoneyFormatter.format(
      amountMinor: totalBalanceMinor,
      currencyCode: primaryCurrency,
      languageCode: language,
    );

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF0A192F),
            Color(0xFF0F2B48),
            Color(0xFF163A63),
          ],
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A192F).withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Stack(
          children: [
            // Decorative background light blobs
            Positioned(
              top: -40,
              right: -40,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.04),
                ),
              ),
            ),
            Positioned(
              bottom: 80,
              left: -30,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF2563EB).withValues(alpha: 0.08),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Header Row: Avatar & Notifications
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Profile Avatar
                      InkWell(
                        onTap: () => context.push('/more'),
                        borderRadius: BorderRadius.circular(24),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                              width: 1.5,
                            ),
                          ),
                          child: const CircleAvatar(
                            radius: 20,
                            backgroundColor: Color(0xFF2563EB),
                            child: Icon(
                              EneftyIcons.user_outline,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                      // Notification Bell
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                        child: IconButton(
                          icon: const Badge(
                            smallSize: 8,
                            backgroundColor: Color(0xFF10B981),
                            child: Icon(
                              EneftyIcons.notification_outline,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(strings.notifications),
                                duration: const Duration(seconds: 1),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Balance Label
                  Text(
                    strings.balance,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Large Balance Display
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      formattedTotal,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Trend / Cash Flow Badge
                  reportAsync.maybeWhen(
                    data: (report) => _buildTrendBadge(context, report, primaryCurrency),
                    orElse: () => const SizedBox.shrink(),
                  ),

                  const SizedBox(height: 24),

                  // Stacked / Horizontal Account Cards
                  if (activeAccounts.isNotEmpty)
                    _AccountCardsStack(accounts: activeAccounts)
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        strings.createFirstAccount,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: 13,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendBadge(
    BuildContext context,
    TransactionReport report,
    String currency,
  ) {
    final totals = report.totalsFor(currency);
    if (totals == null) return const SizedBox.shrink();

    final netChange = totals.incomeMinor - totals.expenseMinor;
    final isPositive = netChange >= 0;
    final prefix = isPositive ? '↗' : '↘';
    final rawSign = isPositive ? '+' : '−';
    final language = Localizations.localeOf(context).languageCode;
    final sign = language == 'fa' ? '\u200E$rawSign' : rawSign;
    final formattedNet = MoneyFormatter.format(
      amountMinor: netChange.abs(),
      currencyCode: currency,
      languageCode: language,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: (isPositive ? const Color(0xFF10B981) : const Color(0xFFEF4444))
            .withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (isPositive ? const Color(0xFF10B981) : const Color(0xFFEF4444))
              .withValues(alpha: 0.3),
        ),
      ),
      child: Text(
        '$prefix $sign$formattedNet ${AppStrings.of(context).thisMonth}',
        style: TextStyle(
          color: isPositive ? const Color(0xFF34D399) : const Color(0xFFA855F7),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _AccountCardsStack extends StatelessWidget {
  const _AccountCardsStack({required this.accounts});

  final List<Account> accounts;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 100,
      child: PageView.builder(
        itemCount: accounts.length,
        controller: PageController(viewportFraction: 0.9),
        itemBuilder: (context, index) {
          final account = accounts[index];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: _MiniAccountCard(account: account),
          );
        },
      ),
    );
  }
}

class _MiniAccountCard extends StatelessWidget {
  const _MiniAccountCard({required this.account});

  final Account account;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final formattedBalance = MoneyFormatter.format(
      amountMinor: account.currentBalanceMinor,
      currencyCode: account.currencyCode,
      languageCode: language,
    );

    final lastDigits = account.id.length >= 4
        ? account.id.substring(account.id.length - 4)
        : account.id.padLeft(4, '0');

    return InkWell(
      onTap: () => context.push('/accounts/${account.id}'),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.18),
              Colors.white.withValues(alpha: 0.06),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      _getAccountIcon(account.type),
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      account.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                Text(
                  '•••• $lastDigits',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 12,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  formattedBalance,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Icon(
                  EneftyIcons.card_outline,
                  color: Colors.white70,
                  size: 20,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _getAccountIcon(AccountType type) {
    switch (type) {
      case AccountType.bank:
        return EneftyIcons.bank_outline;
      case AccountType.cash:
        return EneftyIcons.money_outline;
      case AccountType.savings:
        return EneftyIcons.chart_outline;
      case AccountType.wallet:
        return EneftyIcons.wallet_outline;
      case AccountType.other:
        return EneftyIcons.card_outline;
    }
  }
}
