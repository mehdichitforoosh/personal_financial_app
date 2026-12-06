import 'package:flutter/material.dart';

import '../../../../core/localizations/app_strings.dart';

class TransactionAmountField extends StatelessWidget {
  const TransactionAmountField({
    required this.controller,
    required this.currencyCode,
    required this.scale,
    required this.validator,
    this.label,
    super.key,
  });

  final TextEditingController controller;
  final String currencyCode;
  final int scale;
  final FormFieldValidator<String> validator;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return TextFormField(
      controller: controller,
      autofocus: true,
      keyboardType: TextInputType.numberWithOptions(decimal: scale > 0),
      textInputAction: TextInputAction.next,
      validator: validator,
      decoration: InputDecoration(
        labelText: label ?? strings.amount,
        suffixText: strings.isPersian
            ? strings.currencyName(currencyCode)
            : currencyCode,
      ),
    );
  }
}
