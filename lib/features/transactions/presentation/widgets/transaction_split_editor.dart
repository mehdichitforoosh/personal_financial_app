import 'package:flutter/material.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../../../../core/localizations/app_strings.dart';
import '../../domain/transaction_category.dart';

class TransactionSplitDraft {
  TransactionSplitDraft({required this.categoryId});

  String categoryId;
  final TextEditingController amountController = TextEditingController();

  void dispose() => amountController.dispose();
}

class TransactionSplitEditor extends StatelessWidget {
  const TransactionSplitEditor({
    required this.categories,
    required this.splits,
    required this.currencyCode,
    required this.scale,
    required this.amountValidator,
    required this.onCategoryChanged,
    required this.onAdd,
    required this.onRemove,
    super.key,
  });

  final List<TransactionCategory> categories;
  final List<TransactionSplitDraft> splits;
  final String currencyCode;
  final int scale;
  final FormFieldValidator<String> amountValidator;
  final ValueChanged<(int, String)> onCategoryChanged;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < splits.length; index++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ObjectKey(splits[index]),
                  initialValue: splits[index].categoryId,
                  decoration: InputDecoration(
                    labelText: '${strings.selectCategory} ${index + 1}',
                  ),
                  items: [
                    for (final category in categories)
                      if (category.id == splits[index].categoryId ||
                          !splits.any(
                            (other) =>
                                !identical(other, splits[index]) &&
                                other.categoryId == category.id,
                          ))
                        DropdownMenuItem(
                          value: category.id,
                          child: Text(category.nameFor(languageCode)),
                        ),
                  ],
                  onChanged: (value) {
                    if (value != null) onCategoryChanged((index, value));
                  },
                ),
              ),
              if (splits.length > 2)
                IconButton(
                  tooltip: strings.removeSplit,
                  onPressed: () => onRemove(index),
                  icon: const Icon(EneftyIcons.close_circle_outline),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: splits[index].amountController,
            keyboardType: TextInputType.numberWithOptions(decimal: scale > 0),
            textInputAction: TextInputAction.next,
            validator: amountValidator,
            decoration: InputDecoration(
              labelText: '${strings.splitAmount} ${index + 1}',
              suffixText: strings.isPersian
                  ? strings.currencyName(currencyCode)
                  : currencyCode,
            ),
          ),
          const SizedBox(height: 12),
        ],
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: splits.length < categories.length ? onAdd : null,
            icon: const Icon(EneftyIcons.add_outline),
            label: Text(strings.addSplit),
          ),
        ),
      ],
    );
  }
}
