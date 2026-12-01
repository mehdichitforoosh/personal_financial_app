import 'package:flutter/material.dart';

import '../../../../core/localizations/app_strings.dart';
import '../../domain/transaction_category.dart';

class TransactionCategoryField extends StatelessWidget {
  const TransactionCategoryField({
    required this.categories,
    required this.selectedCategoryId,
    required this.onChanged,
    super.key,
  });

  final List<TransactionCategory> categories;
  final String? selectedCategoryId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final selectedId =
        categories.any((category) => category.id == selectedCategoryId)
        ? selectedCategoryId
        : categories.first.id;
    return DropdownButtonFormField<String>(
      initialValue: selectedId,
      decoration: InputDecoration(labelText: strings.selectCategory),
      items: [
        for (final category in categories)
          DropdownMenuItem(
            value: category.id,
            child: Text(category.nameFor(languageCode)),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
