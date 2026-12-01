import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localizations/app_strings.dart';
import '../../../core/money/currency_precision.dart';
import '../../../core/utils/localized_integer.dart';
import '../../budgets/providers/budget_providers.dart';
import '../../accounts/providers/account_providers.dart';
import '../../activity/providers/activity_providers.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../../accounts/domain/account.dart';
import '../domain/financial_transaction.dart';
import '../domain/transaction_category.dart';
import '../domain/transaction_kind.dart';
import '../providers/transaction_providers.dart';
import 'widgets/transaction_account_field.dart';
import 'widgets/transaction_amount_field.dart';
import 'widgets/transaction_category_field.dart';
import 'widgets/transaction_empty_accounts.dart';
import 'widgets/transaction_split_editor.dart';

class TransactionFormScreen extends ConsumerStatefulWidget {
  const TransactionFormScreen({required this.kind, super.key});

  final TransactionKind kind;

  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _payeeController = TextEditingController();
  final _noteController = TextEditingController();
  String? _accountId;
  String? _categoryId;
  bool _isSplitExpense = false;
  final List<TransactionSplitDraft> _splits = [];
  bool _isSaving = false;

  @override
  void dispose() {
    _amountController.dispose();
    _payeeController.dispose();
    _noteController.dispose();
    for (final split in _splits) {
      split.dispose();
    }
    super.dispose();
  }

  Future<void> _save(Account account, TransactionCategory category) async {
    final strings = AppStrings.of(context);
    if (!_formKey.currentState!.validate()) return;

    final amount = parseLocalizedAmountMinor(
      _amountController.text,
      scale: minorUnitScaleFor(account.currencyCode),
    );
    if (amount == null) return;
    final transactionSplits = <TransactionSplit>[];
    if (_isSplitExpense) {
      var allocated = 0;
      for (final split in _splits) {
        final splitAmount = parseLocalizedAmountMinor(
          split.amountController.text,
          scale: minorUnitScaleFor(account.currencyCode),
        );
        if (splitAmount == null ||
            splitAmount <= 0 ||
            splitAmount > amount - allocated) {
          _showSplitTotalError(strings);
          return;
        }
        allocated += splitAmount;
        transactionSplits.add(
          TransactionSplit(
            categoryId: split.categoryId,
            amountMinor: splitAmount,
          ),
        );
      }
      if (transactionSplits.length < 2) {
        _showSplitTotalError(strings);
        return;
      }
      if (allocated != amount) {
        _showSplitTotalError(strings);
        return;
      }
    }

    setState(() => _isSaving = true);
    try {
      if (_isSplitExpense) {
        await ref.read(createSplitExpenseProvider)(
          accountId: account.id,
          amountMinor: amount,
          currencyCode: account.currencyCode,
          occurredAt: DateTime.now(),
          splits: transactionSplits,
          payee: _payeeController.text,
          note: _noteController.text,
        );
      } else {
        await ref.read(createTransactionProvider)(
          kind: widget.kind,
          accountId: account.id,
          categoryId: category.id,
          amountMinor: amount,
          currencyCode: account.currencyCode,
          occurredAt: DateTime.now(),
          payee: _payeeController.text,
          note: _noteController.text,
        );
      }
      ref
        ..invalidate(accountsProvider)
        ..invalidate(recentTransactionsProvider)
        ..invalidate(transactionHistoryProvider)
        ..invalidate(filteredTransactionHistoryProvider)
        ..invalidate(monthlyCashFlowProvider);
      if (widget.kind == TransactionKind.expense) {
        ref
          ..invalidate(budgetsProvider)
          ..invalidate(currentMonthBudgetsProvider);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(strings.transactionSaved)));
      context.pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${strings.couldNotSaveTransaction} $error')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showSplitTotalError(AppStrings strings) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(strings.splitTotalMismatch)));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final kind = widget.kind;
    final accounts = ref.watch(accountsProvider);
    final categories = ref.watch(transactionCategoriesProvider(kind));
    final title = kind == TransactionKind.income
        ? strings.income
        : strings.expense;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: accounts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('${strings.couldNotLoadAccounts} $error'),
          ),
        ),
        data: (accountItems) {
          if (accountItems.isEmpty) return const TransactionEmptyAccounts();
          return categories.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stackTrace) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('${strings.couldNotLoadCategories} $error'),
              ),
            ),
            data: (categoryItems) {
              if (categoryItems.isEmpty) {
                return Center(child: Text(strings.noCategories));
              }
              final account = _selectedAccount(accountItems);
              final category = _selectedCategory(categoryItems);
              return _buildForm(
                strings,
                accountItems,
                categoryItems,
                account,
                category,
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildForm(
    AppStrings strings,
    List<Account> accounts,
    List<TransactionCategory> categories,
    Account selectedAccount,
    TransactionCategory selectedCategory,
  ) {
    final scale = minorUnitScaleFor(selectedAccount.currencyCode);
    return SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TransactionAccountField(
              accounts: accounts,
              selectedAccountId: selectedAccount.id,
              onChanged: (value) => setState(() => _accountId = value),
            ),
            const SizedBox(height: 16),
            if (widget.kind == TransactionKind.expense) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(strings.splitExpense),
                subtitle: Text(strings.splitExpenseDescription),
                value: _isSplitExpense,
                onChanged: categories.length < 2
                    ? null
                    : (enabled) {
                        setState(() {
                          _isSplitExpense = enabled;
                          if (enabled && _splits.isEmpty) {
                            _splits
                              ..add(
                                TransactionSplitDraft(
                                  categoryId: categories.first.id,
                                ),
                              )
                              ..add(
                                TransactionSplitDraft(
                                  categoryId: categories.length > 1
                                      ? categories[1].id
                                      : categories.first.id,
                                ),
                              );
                          }
                        });
                      },
              ),
              if (categories.length < 2)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(strings.splitNeedsTwo),
                ),
              if (_isSplitExpense)
                TransactionSplitEditor(
                  categories: categories,
                  splits: _splits,
                  currencyCode: selectedAccount.currencyCode,
                  scale: scale,
                  amountValidator: (value) {
                    final amount = parseLocalizedAmountMinor(
                      value ?? '',
                      scale: scale,
                    );
                    return amount == null || amount <= 0
                        ? strings.validAmount
                        : null;
                  },
                  onCategoryChanged: (change) =>
                      setState(() => _splits[change.$1].categoryId = change.$2),
                  onAdd: () => setState(
                    () => _splits.add(
                      TransactionSplitDraft(
                        categoryId: categories
                            .firstWhere(
                              (category) => !_splits.any(
                                (split) => split.categoryId == category.id,
                              ),
                            )
                            .id,
                      ),
                    ),
                  ),
                  onRemove: (index) =>
                      setState(() => _splits.removeAt(index).dispose()),
                )
              else ...[
                TransactionCategoryField(
                  categories: categories,
                  selectedCategoryId: selectedCategory.id,
                  onChanged: (value) => setState(() => _categoryId = value),
                ),
                const SizedBox(height: 16),
              ],
            ] else ...[
              TransactionCategoryField(
                categories: categories,
                selectedCategoryId: selectedCategory.id,
                onChanged: (value) => setState(() => _categoryId = value),
              ),
              const SizedBox(height: 16),
            ],
            TransactionAmountField(
              controller: _amountController,
              currencyCode: selectedAccount.currencyCode,
              scale: scale,
              validator: (value) =>
                  (parseLocalizedAmountMinor(value ?? '', scale: scale) ?? 0) <=
                      0
                  ? strings.validAmount
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _payeeController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(labelText: strings.payee),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _noteController,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(labelText: strings.note),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _isSaving
                  ? null
                  : () => _save(selectedAccount, selectedCategory),
              child: _isSaving
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(strings.save),
            ),
          ],
        ),
      ),
    );
  }

  Account _selectedAccount(List<Account> accounts) {
    return accounts.firstWhere(
      (account) => account.id == _accountId,
      orElse: () => accounts.first,
    );
  }

  TransactionCategory _selectedCategory(List<TransactionCategory> categories) {
    return categories.firstWhere(
      (category) => category.id == _categoryId,
      orElse: () => categories.first,
    );
  }
}
