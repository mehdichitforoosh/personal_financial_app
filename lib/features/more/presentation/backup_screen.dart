import 'dart:typed_data';

import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localizations/app_strings.dart';
import '../../accounts/providers/account_providers.dart';
import '../../activity/providers/activity_providers.dart';
import '../../budgets/providers/budget_providers.dart';
import '../../categories/providers/category_providers.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../../portfolio/providers/portfolio_providers.dart';
import '../../reports/providers/report_providers.dart';
import '../../settings/providers/settings_providers.dart';
import '../../transactions/providers/transaction_providers.dart';
import '../data/backup_repository.dart';
import '../providers/backup_providers.dart';

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _isWorking = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.backup)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(strings.backupEncryptionNotice),
                  const SizedBox(height: 8),
                  Text(strings.backupPassphraseWarning),
                  const SizedBox(height: 8),
                  Text(strings.backupAttachmentsNotice),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isWorking ? null : _createBackup,
            icon: const Icon(EneftyIcons.document_upload_outline),
            label: Text(strings.createBackup),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _isWorking ? null : _restoreBackup,
            icon: const Icon(EneftyIcons.document_download_outline),
            label: Text(strings.restoreBackup),
          ),
          if (_isWorking) ...[
            const SizedBox(height: 20),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }

  Future<void> _createBackup() async {
    final passphrase = await _requestPassphrase(confirm: true);
    if (passphrase == null || !mounted) return;
    setState(() => _isWorking = true);
    try {
      final bytes = await ref
          .read(backupRepositoryProvider)
          .createBackup(passphrase);
      final saved = await ref.read(backupFileServiceProvider).saveBackup(bytes);
      if (!mounted || !saved) return;
      _showMessage(AppStrings.of(context).backupCreated);
    } catch (error) {
      if (mounted) _showMessage(_backupErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _restoreBackup() async {
    final strings = AppStrings.of(context);
    final bytes = await _pickBackup();
    if (bytes == null || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.restoreBackup),
        content: Text(strings.restoreConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.restoreBackup),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final passphrase = await _requestPassphrase(confirm: false);
    if (passphrase == null || !mounted) return;

    setState(() => _isWorking = true);
    try {
      await ref.read(backupRepositoryProvider).restoreBackup(bytes, passphrase);
      if (!mounted) return;
      _invalidateAppData();
      _showMessage(strings.backupRestored);
    } catch (error) {
      if (mounted) _showMessage(_backupErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<Uint8List?> _pickBackup() async {
    try {
      return await ref.read(backupFileServiceProvider).pickBackup();
    } catch (error) {
      if (mounted) _showMessage(_backupErrorMessage(error));
      return null;
    }
  }

  Future<String?> _requestPassphrase({required bool confirm}) async {
    final strings = AppStrings.of(context);
    final controller = TextEditingController();
    final confirmation = confirm ? TextEditingController() : null;
    String? validationError;
    try {
      return await showDialog<String>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(confirm ? strings.createBackup : strings.restoreBackup),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(strings.backupPassphraseWarning),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    obscureText: true,
                    autofillHints: const [],
                    decoration: InputDecoration(
                      labelText: strings.backupPassphrase,
                    ),
                  ),
                  if (confirm) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirmation,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: strings.confirmBackupPassphrase,
                      ),
                    ),
                  ],
                  if (validationError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      validationError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: () {
                  final passphrase = controller.text;
                  if (passphrase.length < 8) {
                    setDialogState(
                      () => validationError = strings.backupPassphraseTooShort,
                    );
                    return;
                  }
                  if (confirm && passphrase != confirmation!.text) {
                    setDialogState(
                      () => validationError = strings.backupPassphraseMismatch,
                    );
                    return;
                  }
                  Navigator.pop(dialogContext, passphrase);
                },
                child: Text(strings.continueLabel),
              ),
            ],
          ),
        ),
      );
    } finally {
      controller.clear();
      controller.dispose();
      confirmation?.clear();
      confirmation?.dispose();
    }
  }

  void _invalidateAppData() {
    ref
      ..invalidate(accountsProvider)
      ..invalidate(accountProvider)
      ..invalidate(accountHistoryProvider)
      ..invalidate(recentTransactionsProvider)
      ..invalidate(monthlyCashFlowProvider)
      ..invalidate(transactionReportProvider)
      ..invalidate(dashboardReportProvider)
      ..invalidate(transactionHistoryProvider)
      ..invalidate(filteredTransactionHistoryProvider)
      ..invalidate(allTransactionCategoriesProvider)
      ..invalidate(transactionCategoriesProvider)
      ..invalidate(categoriesProvider)
      ..invalidate(categoryProvider)
      ..invalidate(budgetsProvider)
      ..invalidate(budgetProvider)
      ..invalidate(currentMonthBudgetsProvider)
      ..invalidate(budgetCurrenciesProvider)
      ..invalidate(budgetCategoriesProvider)
      ..invalidate(portfolioAssetsProvider)
      ..invalidate(portfolioAssetProvider)
      ..invalidate(portfolioSummaryProvider)
      ..invalidate(appPreferencesProvider);
  }

  String _backupErrorMessage(Object error) {
    final strings = AppStrings.of(context);
    if (error is BackupException) {
      return '${strings.backupFailed} ${error.message}';
    }
    return '${strings.backupFailed} $error';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
