import 'dart:math';
import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';

import '../../../../core/localizations/app_strings.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../../core/utils/farsi_digits.dart';
import '../../../transactions/domain/transaction_report.dart';
import '../report_strings.dart';

class ReportCategoryBubbles extends StatelessWidget {
  const ReportCategoryBubbles({
    required this.expenses,
    required this.currencyCode,
    required this.languageCode,
    super.key,
  });

  final List<ReportCategoryExpense> expenses;
  final String currencyCode;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    if (expenses.isEmpty) return const SizedBox.shrink();

    final totalMinor = expenses.fold<int>(0, (sum, e) => sum + e.amountMinor);
    if (totalMinor <= 0) return const SizedBox.shrink();

    // Take top categories up to 6
    final sortedExpenses = List<ReportCategoryExpense>.from(expenses)
      ..sort((a, b) => b.amountMinor.compareTo(a.amountMinor));
    final displayExpenses = sortedExpenses.take(6).toList();

    return Column(
      children: [
        // Category Bubbles Visual Display
        Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF0A192F),
                Color(0xFF102A45),
                Color(0xFF1E3E62),
              ],
            ),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 16,
            children: [
              for (final item in displayExpenses)
                _CategoryBubbleItem(
                  expense: item,
                  totalMinor: totalMinor,
                  languageCode: languageCode,
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Bottom White/Dark Detail Container with Top Categories
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Theme.of(context).dividerColor.withValues(alpha: 0.08),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.of(context).reportExpenseBreakdown,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Text(
                    MoneyFormatter.format(
                      amountMinor: totalMinor,
                      currencyCode: currencyCode,
                      languageCode: languageCode,
                    ),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 2.3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: displayExpenses.length,
                itemBuilder: (context, index) {
                  final item = displayExpenses[index];
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                          ),
                          child: Icon(
                            _categoryIcon(item.categoryNameEn),
                            size: 18,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                item.nameFor(languageCode),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                MoneyFormatter.format(
                                  amountMinor: item.amountMinor,
                                  currencyCode: currencyCode,
                                  languageCode: languageCode,
                                ),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  static IconData _categoryIcon(String nameEn) {
    final lower = nameEn.toLowerCase();
    if (lower.contains('grocer') || lower.contains('food') || lower.contains('supermarket')) {
      return EneftyIcons.shopping_cart_outline;
    } else if (lower.contains('cloth') || lower.contains('apparel') || lower.contains('shoe')) {
      return EneftyIcons.bag_2_outline;
    } else if (lower.contains('cafe') || lower.contains('restaurant') || lower.contains('dining')) {
      return EneftyIcons.coffee_outline;
    } else if (lower.contains('sport') || lower.contains('gym') || lower.contains('fitness')) {
      return EneftyIcons.heart_outline;
    } else if (lower.contains('health') || lower.contains('med')) {
      return EneftyIcons.health_outline;
    } else if (lower.contains('travel') || lower.contains('transport') || lower.contains('commute')) {
      return EneftyIcons.car_outline;
    }
    return EneftyIcons.category_2_outline;
  }
}

class _CategoryBubbleItem extends StatelessWidget {
  const _CategoryBubbleItem({
    required this.expense,
    required this.totalMinor,
    required this.languageCode,
  });

  final ReportCategoryExpense expense;
  final int totalMinor;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final rawPercentage = ((expense.amountMinor / totalMinor) * 100).toStringAsFixed(1);
    final percentage = localizeNumber(rawPercentage, languageCode);
    final size = max(100.0, min(140.0, 90.0 + (expense.amountMinor / totalMinor) * 60.0));

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: Alignment.topLeft,
          radius: 1.1,
          colors: [
            Colors.white.withValues(alpha: 0.25),
            Colors.white.withValues(alpha: 0.08),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              ReportCategoryBubbles._categoryIcon(expense.categoryNameEn),
              color: Colors.white,
              size: size * 0.24,
            ),
            const SizedBox(height: 4),
            Text(
              expense.nameFor(languageCode),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: size * 0.11,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              '$percentage${languageCode == 'fa' ? '٪' : '%'}',
              style: TextStyle(
                color: Colors.white,
                fontSize: size * 0.14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
