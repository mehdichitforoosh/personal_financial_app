import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/dates/app_calendar.dart';
import '../../../core/dates/calendar_system.dart';
import '../../../core/localizations/app_strings.dart';
import '../../../core/money/currency_precision.dart';
import '../../../core/utils/localized_integer.dart';
import '../../../core/utils/localized_quantity.dart';
import '../../settings/providers/settings_providers.dart';
import '../domain/portfolio_models.dart';
import '../providers/portfolio_providers.dart';

class HoldingFormScreen extends ConsumerStatefulWidget {
  const HoldingFormScreen({required this.assetId, this.holdingId, super.key});
  final String assetId;
  final String? holdingId;

  @override
  ConsumerState<HoldingFormScreen> createState() => _HoldingFormScreenState();
}

class _HoldingFormScreenState extends ConsumerState<HoldingFormScreen> {
  final _quantity = TextEditingController();
  final _cost = TextEditingController();
  final _notes = TextEditingController();
  int _scale = 2;
  String _costCurrency = 'IRR';
  DateTime? _acquiredAt;
  bool _saving = false;
  bool _initialized = false;

  @override
  void dispose() {
    _quantity.dispose();
    _cost.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save(Asset asset) async {
    final strings = AppStrings.of(context);
    final quantity = parseLocalizedQuantity(_quantity.text, scale: _scale);
    final cost = _cost.text.trim().isEmpty
        ? null
        : parseLocalizedAmountMinor(
            _cost.text,
            scale: minorUnitScaleFor(_costCurrency),
          );
    if (quantity == null ||
        (_cost.text.trim().isNotEmpty && (cost == null || cost <= 0))) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            quantity == null
                ? strings.validQuantity
                : strings.validPositiveValue,
          ),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(portfolioRepositoryProvider)
          .saveHolding(
            Holding(
              id: widget.holdingId ?? const Uuid().v4(),
              assetId: asset.id,
              quantityValue: quantity.value,
              quantityScale: quantity.scale,
              acquisitionCostMinor: cost,
              costCurrencyCode: cost == null ? null : _costCurrency,
              acquiredAt: _acquiredAt,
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
      ).showSnackBar(SnackBar(content: Text(strings.holdingSaved)));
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
    final assetState = ref.watch(portfolioAssetProvider(widget.assetId));
    if (assetState.isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.createHolding)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final asset = assetState.value;
    if (assetState.hasError || asset == null || asset.isArchived) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.createHolding)),
        body: Center(child: Text(strings.couldNotLoadAsset)),
      );
    }
    final existing = widget.holdingId == null
        ? null
        : asset.holdings
              .where((item) => item.id == widget.holdingId)
              .firstOrNull;
    if (widget.holdingId != null && existing == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editHolding)),
        body: Center(child: Text(strings.couldNotLoadAsset)),
      );
    }
    if (existing != null && !_initialized) {
      _quantity.text = existing.quantityText;
      _scale = existing.quantityScale;
      _cost.text = existing.acquisitionCostMinor == null
          ? ''
          : _minorInput(
              existing.acquisitionCostMinor!,
              minorUnitScaleFor(existing.costCurrencyCode!),
            );
      _costCurrency = existing.costCurrencyCode ?? asset.valuationCurrencyCode;
      _acquiredAt = existing.acquiredAt;
      _notes.text = existing.notes ?? '';
      _initialized = true;
    }
    if (existing == null && !_initialized) {
      _costCurrency = asset.valuationCurrencyCode;
      _initialized = true;
    }
    final language = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          existing == null ? strings.createHolding : strings.editHolding,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('${asset.name} · ${asset.quantityUnitFor(language)}'),
            const SizedBox(height: 16),
            TextFormField(
              controller: _quantity,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: strings.quantity),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              initialValue: _scale,
              decoration: InputDecoration(labelText: strings.quantityScale),
              items: List.generate(
                7,
                (index) =>
                    DropdownMenuItem(value: index, child: Text('$index')),
              ),
              onChanged: (value) {
                if (value != null) setState(() => _scale = value);
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _cost,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: strings.acquisitionCost),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _costCurrency,
              decoration: InputDecoration(labelText: strings.costCurrency),
              items: const ['IRR', 'USD', 'EUR']
                  .map(
                    (value) =>
                        DropdownMenuItem(value: value, child: Text(value)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _costCurrency = value);
              },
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
                  initialDate: _acquiredAt ?? DateTime.now(),
                  firstDate: DateTime(1900),
                  lastDate: DateTime.now(),
                );
                if (date != null) setState(() => _acquiredAt = date);
              },
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(
                _acquiredAt == null
                    ? strings.acquisitionDate
                    : formatAppDate(
                        _acquiredAt!,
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
            const SizedBox(height: 16),
            TextFormField(
              controller: _notes,
              decoration: InputDecoration(labelText: strings.sourceNote),
            ),
            const SizedBox(height: 8),
            Text(strings.noProfitLossDisclosure),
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

  String _minorInput(int amount, int scale) {
    final value = BigInt.from(amount);
    final divisor = BigInt.from(10).pow(scale);
    final whole = value ~/ divisor;
    if (scale == 0) return whole.toString();
    final fraction = (value % divisor).toString().padLeft(scale, '0');
    return '$whole.$fraction';
  }
}
