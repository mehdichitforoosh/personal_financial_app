import 'package:flutter/material.dart';

class PreferenceChoice<T extends Object> extends StatelessWidget {
  const PreferenceChoice({
    required this.value,
    required this.selectedValue,
    required this.label,
    required this.onSelected,
    super.key,
  });

  final T value;
  final T selectedValue;
  final String label;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: value == selectedValue,
      onSelected: (_) => onSelected(value),
    );
  }
}

class PreferenceChoiceChips<T extends Object> extends StatelessWidget {
  const PreferenceChoiceChips({
    required this.values,
    required this.selectedValue,
    required this.labelFor,
    required this.onSelected,
    super.key,
  });

  final List<T> values;
  final T selectedValue;
  final String Function(T value) labelFor;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final value in values)
          PreferenceChoice<T>(
            value: value,
            selectedValue: selectedValue,
            label: labelFor(value),
            onSelected: onSelected,
          ),
      ],
    );
  }
}
