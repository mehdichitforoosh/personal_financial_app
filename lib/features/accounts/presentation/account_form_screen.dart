import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localizations/app_strings.dart';
import '../../../core/money/currency_precision.dart';
import '../../../core/utils/localized_integer.dart';
import '../../settings/providers/settings_providers.dart';
import '../providers/account_providers.dart';
import '../domain/account.dart';

class AccountFormScreen extends ConsumerStatefulWidget {
  const AccountFormScreen({this.accountId, super.key});

  final String? accountId;

  @override
  ConsumerState<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState extends ConsumerState<AccountFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _balanceController = TextEditingController(text: '0');
  AccountType _selectedType = AccountType.bank;
  String? _selectedCurrencyCode;
  bool _isSaving = false;
  bool _editInitialized = false;

  @override
  void dispose() {
    _nameController.dispose();
    _accountNumberController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final strings = AppStrings.of(context);
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSaving = true);
    try {
      if (widget.accountId == null) {
        final currencyCode =
            _selectedCurrencyCode ??
            ref.read(appPreferencesProvider).asData?.value.baseCurrencyCode ??
            'IRR';
        final amount = parseLocalizedAmountMinor(
          _balanceController.text,
          scale: minorUnitScaleFor(currencyCode),
        );
        if (amount == null) return;
        await ref.read(createAccountProvider)(
          name: _nameController.text,
          type: _selectedType,
          currencyCode: currencyCode,
          openingBalanceMinor: amount,
          accountNumber: _accountNumberController.text,
        );
      } else {
        await ref.read(updateAccountProvider)(
          id: widget.accountId!,
          name: _nameController.text,
          type: _selectedType,
          accountNumber: _accountNumberController.text,
        );
      }
      ref.invalidate(accountsProvider);
      if (widget.accountId != null) {
        ref.invalidate(accountProvider(widget.accountId!));
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.accountId == null
                ? strings.accountCreated
                : strings.accountUpdated,
          ),
        ),
      );
      context.pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${strings.couldNotSave} $error')));
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final preferences = ref.watch(appPreferencesProvider).asData?.value;
    final accountAsync = widget.accountId == null
        ? null
        : ref.watch(accountProvider(widget.accountId!));
    if (accountAsync != null) {
      if (accountAsync.isLoading) {
        return Scaffold(
          appBar: AppBar(title: Text(strings.editAccount)),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      if (accountAsync.hasError || accountAsync.value == null) {
        return Scaffold(
          appBar: AppBar(title: Text(strings.editAccount)),
          body: Center(child: Text(strings.couldNotLoadAccounts)),
        );
      }
      final account = accountAsync.value!;
      if (!_editInitialized) {
        _nameController.text = account.name;
        _selectedType = account.type;
        _accountNumberController.text = account.accountNumber ?? '';
        _editInitialized = true;
      }
      if (account.isArchived) {
        return Scaffold(
          appBar: AppBar(title: Text(strings.editAccount)),
          body: Center(child: Text(strings.archivedAccountCannotEdit)),
        );
      }
    }
    final isEditing = widget.accountId != null;
    final currencyCode =
        _selectedCurrencyCode ?? preferences?.baseCurrencyCode ?? 'IRR';
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? strings.editAccount : strings.addAccount),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (isEditing) ...[
                Text(
                  strings.accountMetadataEditPolicy,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: strings.accountName),
                validator: (value) => value == null || value.trim().isEmpty
                    ? strings.nameRequired
                    : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<AccountType>(
                initialValue: _selectedType,
                decoration: InputDecoration(labelText: strings.accountType),
                items: [
                  for (final type in AccountType.values)
                    DropdownMenuItem(
                      value: type,
                      child: Text(strings.accountTypeName(type)),
                    ),
                ],
                onChanged: (type) {
                  if (type != null) {
                    setState(() => _selectedType = type);
                  }
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _accountNumberController,
                textInputAction: TextInputAction.next,
                keyboardType: TextInputType.text,
                decoration: InputDecoration(
                  labelText: strings.accountNumber,
                ),
              ),
              if (!isEditing) ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: currencyCode,
                  decoration: InputDecoration(labelText: strings.currency),
                  items: supportedCurrencyCodes
                      .map(
                        (code) => DropdownMenuItem(
                          value: code,
                          child: Text('${strings.currencyName(code)} ($code)'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedCurrencyCode = value);
                    }
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _balanceController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _save(),
                  decoration: InputDecoration(
                    labelText: strings.openingBalance(currencyCode),
                    suffixText: strings.isPersian
                        ? strings.currencyName(currencyCode)
                        : currencyCode,
                  ),
                  validator: (value) =>
                      parseLocalizedAmountMinor(
                            value ?? '',
                            scale: minorUnitScaleFor(currencyCode),
                          ) ==
                          null
                      ? strings.validAmount
                      : null,
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50.0,
                child: FilledButton(
                  onPressed:
                      _isSaving || (accountAsync?.value?.isArchived ?? false)
                      ? null
                      : _save,
                  child: _isSaving
                      ? const SizedBox.square(
                          dimension: 20,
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
}
