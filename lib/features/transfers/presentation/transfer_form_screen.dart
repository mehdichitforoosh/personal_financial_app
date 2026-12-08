import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/dates/app_calendar.dart';
import '../../../core/dates/calendar_system.dart';
import '../../../core/localizations/app_strings.dart';
import '../../../core/money/currency_precision.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/utils/localized_integer.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/providers/account_providers.dart';
import '../../activity/providers/activity_providers.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../../settings/providers/settings_providers.dart';
import '../../transactions/presentation/widgets/transaction_amount_field.dart';
import '../domain/transfer_failure.dart';
import '../providers/transfer_providers.dart';
import 'widgets/transfer_account_field.dart';

class TransferFormScreen extends ConsumerStatefulWidget {
  const TransferFormScreen({super.key});

  @override
  ConsumerState<TransferFormScreen> createState() => _TransferFormScreenState();
}

class _TransferFormScreenState extends ConsumerState<TransferFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _destinationAmountController = TextEditingController();
  final _noteController = TextEditingController();
  String? _sourceAccountId;
  String? _destinationAccountId;
  DateTime _occurredAt = DateTime.now();
  bool _isSaving = false;

  @override
  void dispose() {
    _amountController.dispose();
    _destinationAmountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final accounts = ref.watch(accountsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(strings.transfer)),
      body: accounts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('${strings.couldNotLoadAccounts} $error'),
          ),
        ),
        data: (items) => items.length < 2
            ? _TransferEmptyAccounts(message: strings.needTwoAccounts)
            : _buildForm(strings, items),
      ),
    );
  }

  Widget _buildForm(AppStrings strings, List<Account> accounts) {
    final source = _selectedSource(accounts);
    final destinations = accounts
        .where((account) => account.id != source.id)
        .toList(growable: false);
    final destination = destinations.isEmpty
        ? null
        : destinations.firstWhere(
            (account) => account.id == _destinationAccountId,
            orElse: () => destinations.first,
          );
    final sourceScale = minorUnitScaleFor(source.currencyCode);
    final destinationScale = destination == null
        ? 0
        : minorUnitScaleFor(destination.currencyCode);
    final isCrossCurrency =
        destination != null && destination.currencyCode != source.currencyCode;

    return SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TransferAccountField(
              accounts: accounts,
              selectedAccountId: source.id,
              label: strings.transferFrom,
              onChanged: (id) {
                setState(() {
                  _sourceAccountId = id;
                  _destinationAccountId = null;
                });
              },
            ),
            const SizedBox(height: 16),
            if (destination == null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(strings.needMatchingAccount),
              )
            else
              TransferAccountField(
                accounts: destinations,
                selectedAccountId: destination.id,
                label: strings.transferTo,
                onChanged: (id) => setState(() => _destinationAccountId = id),
              ),
            const SizedBox(height: 16),
            TransactionAmountField(
              controller: _amountController,
              label: strings.sourceTransferAmount,
              currencyCode: source.currencyCode,
              scale: sourceScale,
              validator: (value) {
                final amount = parseLocalizedAmountMinor(
                  value ?? '',
                  scale: sourceScale,
                );
                return amount == null || amount <= 0
                    ? strings.validAmount
                    : null;
              },
            ),
            if (isCrossCurrency) ...[
              const SizedBox(height: 16),
              TransactionAmountField(
                controller: _destinationAmountController,
                label: strings.destinationTransferAmount,
                currencyCode: destination.currencyCode,
                scale: destinationScale,
                validator: (value) {
                  final amount = parseLocalizedAmountMinor(
                    value ?? '',
                    scale: destinationScale,
                  );
                  return amount == null || amount <= 0
                      ? strings.validAmount
                      : null;
                },
              ),
              const SizedBox(height: 8),
              Text(strings.crossCurrencyTransferDisclosure),
            ],
            const SizedBox(height: 16),
            InputDecorator(
              decoration: InputDecoration(
                labelText: strings.transferDate,
                border: const OutlineInputBorder(),
              ),
              child: Semantics(
                button: true,
                label: strings.transferDate,
                child: InkWell(
                  onTap: _selectDate,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            formatAppDate(
                              _occurredAt,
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
                        const Icon(Icons.calendar_today_outlined),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _noteController,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(labelText: strings.note),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50.0,
              child: FilledButton(
                onPressed: _isSaving || destination == null
                    ? null
                    : () => _save(source, destination),
                child: _isSaving
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(strings.transfer),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectDate() async {
    final selected = await showAppDatePicker(
      context: context,
      calendarSystem:
          ref.read(appPreferencesProvider).asData?.value.calendarSystem ??
          CalendarSystem.shamsi,
      initialDate: _occurredAt,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (selected != null && mounted) {
      setState(() {
        _occurredAt = DateTime(
          selected.year,
          selected.month,
          selected.day,
          _occurredAt.hour,
          _occurredAt.minute,
        );
      });
    }
  }

  Future<void> _save(Account source, Account destination) async {
    final strings = AppStrings.of(context);
    if (!_formKey.currentState!.validate()) return;
    final amount = parseLocalizedAmountMinor(
      _amountController.text,
      scale: minorUnitScaleFor(source.currencyCode),
    );
    if (amount == null) return;
    final isCrossCurrency = source.currencyCode != destination.currencyCode;
    final destinationAmount = isCrossCurrency
        ? parseLocalizedAmountMinor(
            _destinationAmountController.text,
            scale: minorUnitScaleFor(destination.currencyCode),
          )
        : amount;
    if (destinationAmount == null || destinationAmount <= 0) return;

    final projectedSourceBalance = source.currentBalanceMinor - amount;
    if (projectedSourceBalance < 0) {
      final language = Localizations.localeOf(context).languageCode;
      final formattedProjected = MoneyFormatter.format(
        amountMinor: projectedSourceBalance,
        currencyCode: source.currencyCode,
        languageCode: language,
      );
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(strings.negativeBalanceWarningTitle),
          content: Text(
            strings.negativeBalanceWarningContent(
              source.name,
              formattedProjected,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(strings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(strings.proceed),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
    }

    setState(() => _isSaving = true);
    try {
      await ref.read(createTransferProvider)(
        sourceAccountId: source.id,
        destinationAccountId: destination.id,
        amountMinor: amount,
        currencyCode: source.currencyCode,
        destinationAmountMinor: destinationAmount,
        destinationCurrencyCode: destination.currencyCode,
        occurredAt: _occurredAt,
        note: _noteController.text,
      );
      ref
        ..invalidate(accountsProvider)
        ..invalidate(accountHistoryProvider)
        ..invalidate(recentTransactionsProvider)
        ..invalidate(transactionHistoryProvider)
        ..invalidate(filteredTransactionHistoryProvider);
      ref.invalidate(dashboardReportProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(strings.transferSaved)));
      context.pop();
    } on TransferException catch (error) {
      if (!mounted) return;
      final message = switch (error.failure) {
        TransferFailure.sourceUnavailable => strings.transferSourceUnavailable,
        TransferFailure.destinationUnavailable =>
          strings.transferDestinationUnavailable,
        TransferFailure.currencyMismatch => strings.transferCurrencyMismatch,
      };
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${strings.couldNotSaveTransaction} $error')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Account _selectedSource(List<Account> accounts) {
    return accounts.firstWhere(
      (account) => account.id == _sourceAccountId,
      orElse: () => accounts.first,
    );
  }
}

class _TransferEmptyAccounts extends StatelessWidget {
  const _TransferEmptyAccounts({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}
