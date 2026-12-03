import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';

class FilterChipOption<T> {
  const FilterChipOption({
    required this.label,
    required this.value,
  });

  final String label;
  final T value;
}

class AppListHeaderBar<T> extends StatelessWidget {
  const AppListHeaderBar({
    super.key,
    required this.searchHint,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.filterOptions,
    required this.selectedFilter,
    required this.onFilterSelected,
    this.onSortPressed,
    this.hasActiveSort = false,
  });

  final String searchHint;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final List<FilterChipOption<T>> filterOptions;
  final T selectedFilter;
  final ValueChanged<T> onFilterSelected;
  final VoidCallback? onSortPressed;
  final bool hasActiveSort;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top Search Bar + Sort/Filter Icon
        Row(
          children: [
            if (onSortPressed != null) ...[
              IconButton(
                onPressed: onSortPressed,
                style: IconButton.styleFrom(
                  backgroundColor: isDark
                      ? theme.colorScheme.surfaceContainerHighest
                      : const Color(0xFFF1F5F9),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: Icon(
                  EneftyIcons.filter_edit_outline,
                  color: hasActiveSort ? primaryColor : theme.iconTheme.color,
                  size: 20,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  color: isDark
                      ? theme.colorScheme.surfaceContainerHighest
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: TextEditingController(text: searchQuery)
                    ..selection = TextSelection.fromPosition(
                      TextPosition(offset: searchQuery.length),
                    ),
                  onChanged: onSearchChanged,
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: searchHint,
                    hintStyle: TextStyle(
                      fontSize: 13,
                      color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.5),
                    ),
                    prefixIcon: const Icon(
                      EneftyIcons.search_normal_2_outline,
                      size: 20,
                    ),
                    suffixIcon: searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(EneftyIcons.close_circle_outline, size: 18),
                            onPressed: () => onSearchChanged(''),
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Horizontal Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: filterOptions.map((option) {
              final isSelected = option.value == selectedFilter;
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: FilterChip(
                  label: Text(option.label),
                  selected: isSelected,
                  onSelected: (_) => onFilterSelected(option.value),
                  showCheckmark: isSelected,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? (isDark ? Colors.black : Colors.white)
                        : theme.textTheme.bodyMedium?.color,
                  ),
                  selectedColor: primaryColor,
                  backgroundColor: isDark
                      ? theme.colorScheme.surfaceContainerHighest
                      : const Color(0xFFF1F5F9),
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
