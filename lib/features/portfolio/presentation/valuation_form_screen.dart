import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/dates/app_calendar.dart';
import '../../../core/dates/calendar_system.dart';
import '../../../core/localizations/app_strings.dart';
import '../../../core/money/currency_precision.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/utils/localized_integer.dart';
import '../domain/portfolio_models.dart';
import '../providers/portfolio_providers.dart';
import '../../settings/providers/settings_providers.dart';

class ValuationFormScreen extends ConsumerStatefulWidget {
  const ValuationFormScreen({required this.assetId, super.key});
  final String assetId;

  @override
  ConsumerState<ValuationFormScreen> createState() =>
      _ValuationFormScreenState();
}

class _ValuationFormScreenState extends ConsumerState<ValuationFormScreen> {
  final _amount = TextEditingController();
  final _source = TextEditingController();
  final _notes = TextEditingController();
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _source.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save(Asset asset) async {
    final strings = AppStrings.of(context);
    final amount = parseLocalizedAmountMinor(
      _amount.text,
      scale: minorUnitScaleFor(asset.valuationCurrencyCode),
    );
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(strings.validPositiveValue)));
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(portfolioRepositoryProvider)
          .saveValuation(
            AssetValuation(
              id: const Uuid().v4(),
              assetId: asset.id,
              totalValueMinor: amount,
              currencyCode: asset.valuationCurrencyCode,
              valuationDate: _date,
              source: _source.text.trim().isEmpty
                  ? 'manual'
                  : _source.text.trim(),
              notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
            ),
          );
      ref
        ..invalidate(portfolioAssetsProvider)
        ..invalidate(portfolioAssetProvider(asset.id))
        ..invalidate(portfolioSummaryProvider(null));
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(strings.valuationSaved)));
      context.pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${strings.couldNotSavePortfolio} $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final state = ref.watch(portfolioAssetProvider(widget.assetId));
    if (state.isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.addValuation)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final asset = state.value;
    if (state.hasError || asset == null || asset.isArchived) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.addValuation)),
        body: Center(child: Text(strings.couldNotLoadAsset)),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(strings.addValuation)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('${asset.name} · ${asset.valuationCurrencyCode}'),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: strings.totalValue,
                helperText: MoneyFormatter.format(
                  amountMinor: 0,
                  currencyCode: asset.valuationCurrencyCode,
                  languageCode: strings.isPersian ? 'fa' : 'en',
                ),
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () async {
                final date = await showAppDatePicker(
                  context: context,
                  calendarSystem:
                      ref
                          .read(appPreferencesProvider)
                          .asData
                          ?.value
                          .calendarSystem ??
                      CalendarSystem.shamsi,
                  initialDate: _date,
                  firstDate: DateTime(1900),
                  lastDate: DateTime(2100),
                );
                if (date != null) setState(() => _date = date);
              },
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(
                '${formatAppDate(_date, languageCode: Localizations.localeOf(context).languageCode, calendarSystem: ref.watch(appPreferencesProvider).asData?.value.calendarSystem ?? CalendarSystem.shamsi)} · ${strings.valuationDate}',
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _source,
              decoration: InputDecoration(labelText: strings.valuationSource),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notes,
              decoration: InputDecoration(labelText: strings.sourceNote),
            ),
            const SizedBox(height: 8),
            Text(
              strings.isPersian
                  ? 'ارزش‌گذاری فقط برآورد را تغییر می‌دهد و حرکتی در حساب نقدی ثبت نمی‌کند.'
                  : 'A valuation changes only the estimate and does not post a cash-account movement.',
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50.0,
              child: FilledButton(
                onPressed: _saving ? null : () => _save(asset),
                child: _saving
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
    );
  }
}
