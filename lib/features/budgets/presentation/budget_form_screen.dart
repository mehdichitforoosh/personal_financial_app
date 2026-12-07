import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/dates/app_calendar.dart';
import '../../../core/dates/calendar_system.dart';
import '../../../core/localizations/app_strings.dart';
import '../../../core/money/currency_precision.dart';
import '../../../core/utils/localized_integer.dart';
import '../domain/budget_repository.dart';
import '../domain/monthly_budget.dart';
import '../providers/budget_providers.dart';
import '../../settings/providers/settings_providers.dart';

class BudgetFormScreen extends ConsumerStatefulWidget {
  const BudgetFormScreen({this.budgetId, super.key});

  final String? budgetId;

  @override
  ConsumerState<BudgetFormScreen> createState() => _BudgetFormScreenState();
}

class _BudgetFormScreenState extends ConsumerState<BudgetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _totalController = TextEditingController();
  final List<_CategoryLimitDraft> _categoryLimits = [];
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  String? _currencyCode;
  String? _initializedBudgetId;
  bool _isSaving = false;

  @override
  void dispose() {
    _totalController.dispose();
    for (final limit in _categoryLimits) {
      limit.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final currencies = ref.watch(budgetCurrenciesProvider);
    final categories = ref.watch(budgetCategoriesProvider);
    final budget = widget.budgetId == null
        ? null
        : ref.watch(budgetProvider(widget.budgetId!));
    if (currencies.isLoading ||
        categories.isLoading ||
        (budget?.isLoading ?? false)) {
      return Scaffold(
        appBar: AppBar(title: Text(_title(strings))),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (currencies.hasError ||
        categories.hasError ||
        (budget?.hasError ?? false)) {
      return Scaffold(
        appBar: AppBar(title: Text(_title(strings))),
        body: Center(child: Text(strings.couldNotLoadBudgetOptions)),
      );
    }
    final budgetValue = budget?.value;
    if (widget.budgetId != null && budgetValue == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editBudget)),
        body: Center(child: Text(strings.couldNotLoadBudgets)),
      );
    }
    if (budgetValue != null && _initializedBudgetId != budgetValue.id) {
      _loadBudgetIntoForm(budgetValue);
    }
    final currencyCodes = currencies.value ?? const <String>[];
    final expenseCategories =
        categories.value ?? const <BudgetCategoryChoice>[];
    if (currencyCodes.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(_title(strings))),
        body: Center(child: Text(strings.couldNotLoadBudgetOptions)),
      );
    }
    _currencyCode ??= currencyCodes.first;
    if (!currencyCodes.contains(_currencyCode)) {
      _currencyCode = currencyCodes.first;
    }
    if (budgetValue?.isArchived ?? false) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editBudget)),
        body: Center(child: Text(strings.archivedBudget)),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(_title(strings))),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              InputDecorator(
                decoration: InputDecoration(
                  labelText: strings.budgetMonth,
                  border: const OutlineInputBorder(),
                ),
                child: Semantics(
                  button: true,
                  label: strings.budgetMonth,
                  child: InkWell(
                    onTap: _selectMonth,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              formatAppMonth(
                                _month,
                                languageCode: Localizations.localeOf(
                                  context,
                                ).languageCode,
                                calendarSystem:
                                    ref
                                        .watch(appPreferencesProvider)
                                        .asData
                                        ?.value
                                        .calendarSystem ??
                                    CalendarSystem.shamsi,
                              ),
                            ),
                          ),
                          const Icon(EneftyIcons.calendar_2_outline),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                key: ValueKey(_currencyCode),
                initialValue: _currencyCode,
                decoration: InputDecoration(labelText: strings.currency),
                items: [
                  for (final code in currencyCodes)
                    DropdownMenuItem(
                      value: code,
                      child: Text('${strings.currencyName(code)} ($code)'),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _currencyCode = value);
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _totalController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: strings.totalLimit,
                  suffixText: strings.isPersian
                      ? strings.currencyName(_currencyCode ?? 'IRR')
                      : _currencyCode,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return null;
                  final amount = _parseAmount(value);
                  return amount == null || amount <= 0
                      ? strings.validAmount
                      : null;
                },
              ),
              const SizedBox(height: 24),
              Text(
                strings.categoryLimits,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              for (var index = 0; index < _categoryLimits.length; index++)
                _categoryLimitRow(
                  strings: strings,
                  categories: expenseCategories,
                  index: index,
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed:
                      _availableCategory(
                            expenseCategories,
                            _categoryLimits
                                .map((entry) => entry.categoryId)
                                .whereType<String>()
                                .toSet(),
                          ) ==
                          null
                      ? null
                      : () => setState(() {
                          final selected = _categoryLimits
                              .map((entry) => entry.categoryId)
                              .whereType<String>()
                              .toSet();
                          _categoryLimits.add(
                            _CategoryLimitDraft(
                              categoryId: _availableCategory(
                                expenseCategories,
                                selected,
                              ),
                            ),
                          );
                        }),
                  icon: const Icon(EneftyIcons.add_outline),
                  label: Text(strings.addCategoryLimit),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                strings.budgetCurrencyDisclosure,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50.0,
                child: FilledButton(
                  onPressed: _isSaving ? null : () => _save(expenseCategories),
                  child: _isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(strings.save),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _categoryLimitRow({
    required AppStrings strings,
    required List<BudgetCategoryChoice> categories,
    required int index,
  }) {
    final draft = _categoryLimits[index];
    final language = Localizations.localeOf(context).languageCode;
    final selectedIds = _categoryLimits
        .where((entry) => !identical(entry, draft))
        .map((entry) => entry.categoryId)
        .whereType<String>()
        .toSet();
    final available = categories
        .where(
          (category) =>
              category.id == draft.categoryId ||
              !selectedIds.contains(category.id),
        )
        .toList();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context)
              .colorScheme
              .outlineVariant
              .withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ObjectKey(draft),
                  initialValue: draft.categoryId,
                  decoration: InputDecoration(
                    labelText: '${strings.selectCategory} ${index + 1}',
                  ),
                  items: [
                    for (final category in available)
                      DropdownMenuItem(
                        value: category.id,
                        child: Text(category.nameFor(language)),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => draft.categoryId = value),
                  validator: (value) =>
                      value == null ? strings.selectCategory : null,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: strings.removeCategoryLimit,
                onPressed: () => setState(() {
                  _categoryLimits.removeAt(index).dispose();
                }),
                icon: const Icon(EneftyIcons.close_circle_outline),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: draft.amountController,
            keyboardType: TextInputType.numberWithOptions(
              decimal: minorUnitScaleFor(_currencyCode ?? 'IRR') > 0,
            ),
            decoration: InputDecoration(
              labelText: '${strings.categoryLimits} ${index + 1}',
              suffixText: strings.isPersian
                  ? strings.currencyName(_currencyCode ?? 'IRR')
                  : _currencyCode,
            ),
            validator: (value) {
              final amount = _parseAmount(value ?? '');
              return amount == null || amount <= 0 ? strings.validAmount : null;
            },
          ),
        ],
      ),
    );
  }

  Future<void> _selectMonth() async {
    final selected = await showAppMonthPicker(
      context: context,
      calendarSystem:
          ref.read(appPreferencesProvider).asData?.value.calendarSystem ??
          CalendarSystem.shamsi,
      initialDate: _month,
    );
    if (selected != null) {
      setState(() => _month = DateTime(selected.year, selected.month));
    }
  }

  Future<void> _save(List<BudgetCategoryChoice> categories) async {
    final strings = AppStrings.of(context);
    if (!_formKey.currentState!.validate()) return;
    final totalText = _totalController.text.trim();
    final total = totalText.isEmpty ? null : _parseAmount(totalText);
    if (totalText.isNotEmpty && (total == null || total <= 0)) return;
    final categoryLimits = <BudgetCategoryLimit>[];
    for (final input in _categoryLimits) {
      final categoryId = input.categoryId;
      final amount = _parseAmount(input.amountController.text);
      if (categoryId == null || amount == null || amount <= 0) return;
      categoryLimits.add(
        BudgetCategoryLimit(categoryId: categoryId, limitMinor: amount),
      );
    }
    if (total == null && categoryLimits.isEmpty) {
      _showMessage(strings.noBudgetLimit);
      return;
    }
    final draft = MonthlyBudgetDraft(
      month: DateTime(_month.year, _month.month),
      currencyCode: _currencyCode!,
      totalLimitMinor: total,
      categoryLimits: categoryLimits,
    );
    setState(() => _isSaving = true);
    try {
      if (widget.budgetId == null) {
        await ref.read(createBudgetProvider)(draft);
      } else {
        await ref.read(updateBudgetProvider)(widget.budgetId!, draft);
      }
      invalidateBudgetQueries(ref, budgetId: widget.budgetId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.budgetId == null
                ? strings.budgetCreated
                : strings.budgetUpdated,
          ),
        ),
      );
      context.pop();
    } catch (_) {
      if (mounted) _showMessage(strings.couldNotSaveBudget);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  int? _parseAmount(String value) => parseLocalizedAmountMinor(
    value,
    scale: minorUnitScaleFor(_currencyCode ?? 'IRR'),
  );

  void _loadBudgetIntoForm(MonthlyBudget budget) {
    _initializedBudgetId = budget.id;
    _month = DateTime(budget.month.year, budget.month.month);
    _currencyCode = budget.currencyCode;
    _totalController.text = budget.totalLimitMinor == null
        ? ''
        : _minorToInput(budget.totalLimitMinor!, budget.currencyCode);
    for (final input in _categoryLimits) {
      input.dispose();
    }
    _categoryLimits
      ..clear()
      ..addAll(
        budget.categoryActuals
            .where((category) => category.limitMinor != null)
            .map(
              (category) => _CategoryLimitDraft(
                categoryId: category.categoryId,
                amount: _minorToInput(
                  category.limitMinor!,
                  budget.currencyCode,
                ),
              ),
            ),
      );
  }

  String _minorToInput(int amount, String currency) {
    final scale = minorUnitScaleFor(currency);
    if (scale == 0) return amount.toString();
    final digits = amount.toString().padLeft(scale + 1, '0');
    final whole = digits.substring(0, digits.length - scale);
    final fraction = digits
        .substring(digits.length - scale)
        .replaceFirst(RegExp(r'0+$'), '');
    return fraction.isEmpty ? whole : '$whole.$fraction';
  }

  String _title(AppStrings strings) =>
      widget.budgetId == null ? strings.addBudget : strings.editBudget;

  String? _availableCategory(
    List<BudgetCategoryChoice> categories,
    Set<String> selected,
  ) {
    for (final category in categories) {
      if (!selected.contains(category.id)) return category.id;
    }
    return null;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _CategoryLimitDraft {
  _CategoryLimitDraft({this.categoryId, String? amount})
    : amountController = TextEditingController(text: amount ?? '');

  String? categoryId;
  final TextEditingController amountController;

  void dispose() => amountController.dispose();
}
