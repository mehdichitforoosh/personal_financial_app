import 'package:flutter/material.dart';

class FeatureBadgeStyle {
  const FeatureBadgeStyle({
    required this.backgroundColor,
    required this.iconColor,
  });

  final Color backgroundColor;
  final Color iconColor;

  static FeatureBadgeStyle fromMaterialColor(
    BuildContext context,
    MaterialColor color,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return FeatureBadgeStyle(
      backgroundColor: isDark
          ? color.shade900.withValues(alpha: 0.4)
          : color.shade50,
      iconColor: isDark ? color.shade300 : color.shade700,
    );
  }

  static FeatureBadgeStyle accounts(BuildContext context) =>
      fromMaterialColor(context, Colors.blue);

  static FeatureBadgeStyle categories(BuildContext context) =>
      fromMaterialColor(context, Colors.purple);

  static FeatureBadgeStyle reports(BuildContext context) =>
      fromMaterialColor(context, Colors.teal);

  static FeatureBadgeStyle budgets(BuildContext context) =>
      fromMaterialColor(context, Colors.orange);

  static FeatureBadgeStyle portfolio(BuildContext context) =>
      fromMaterialColor(context, Colors.indigo);

  static FeatureBadgeStyle netWorth(BuildContext context) =>
      fromMaterialColor(context, Colors.green);

  static FeatureBadgeStyle settings(BuildContext context) =>
      fromMaterialColor(context, Colors.blueGrey);

  static FeatureBadgeStyle backup(BuildContext context) =>
      fromMaterialColor(context, Colors.cyan);

  static FeatureBadgeStyle expense(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
    return FeatureBadgeStyle(
      backgroundColor: color.withValues(alpha: 0.12),
      iconColor: color,
    );
  }

  static FeatureBadgeStyle income(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    return FeatureBadgeStyle(
      backgroundColor: color.withValues(alpha: 0.12),
      iconColor: color,
    );
  }
}
