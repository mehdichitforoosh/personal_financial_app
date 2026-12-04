import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/localizations/app_strings.dart';
import '../domain/portfolio_models.dart';
import '../providers/portfolio_providers.dart';

class AssetFormScreen extends ConsumerStatefulWidget {
  const AssetFormScreen({this.assetId, super.key});
  final String? assetId;

  @override
  ConsumerState<AssetFormScreen> createState() => _AssetFormScreenState();
}

class _AssetFormScreenState extends ConsumerState<AssetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _unit = TextEditingController();
  AssetClass _assetClass = AssetClass.other;
  String _currency = 'IRR';
  bool _saving = false;
  bool _initialized = false;

  @override
  void dispose() {
    _name.dispose();
    _unit.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final strings = AppStrings.of(context);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final repository = ref.read(portfolioRepositoryProvider);
      if (widget.assetId == null) {
        final now = DateTime.now();
        await repository.createAsset(
          Asset(
            id: const Uuid().v4(),
            name: _name.text.trim(),
            assetClass: _assetClass,
            quantityUnit: _unit.text.trim(),
            valuationCurrencyCode: _currency,
            createdAt: now,
            updatedAt: now,
          ),
        );
        ref.invalidate(portfolioAssetsProvider);
      } else {
        await repository.updateAssetName(widget.assetId!, _name.text);
        ref
          ..invalidate(portfolioAssetsProvider)
          ..invalidate(portfolioAssetProvider(widget.assetId!));
      }
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(strings.assetSaved)));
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
    final editing = widget.assetId != null;
    final asset = editing
        ? ref.watch(portfolioAssetProvider(widget.assetId!))
        : null;
    if (editing && asset!.hasValue && !_initialized) {
      final value = asset.value;
      if (value != null) {
        _name.text = value.name;
        _unit.text = value.quantityUnit;
        _assetClass = value.assetClass;
        _currency = value.valuationCurrencyCode;
        _initialized = true;
      }
    }
    if (editing && asset!.isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editAsset)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (editing && (asset!.hasError || asset.value == null)) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editAsset)),
        body: Center(child: Text(strings.couldNotLoadAsset)),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? strings.editAsset : strings.addAsset),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _name,
                decoration: InputDecoration(labelText: strings.assetName),
                textInputAction: TextInputAction.next,
                validator: (value) => value?.trim().isEmpty != false
                    ? strings.validRequired
                    : null,
              ),
              if (!editing) ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<AssetClass>(
                  initialValue: _assetClass,
                  decoration: InputDecoration(labelText: strings.assetClass),
                  items: AssetClass.values
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(strings.assetClassName(value)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _assetClass = value);
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _unit,
                  decoration: InputDecoration(labelText: strings.quantityUnit),
                  textInputAction: TextInputAction.next,
                  validator: (value) => value?.trim().isEmpty != false
                      ? strings.validRequired
                      : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _currency,
                  decoration: InputDecoration(
                    labelText: strings.valuationCurrency,
                  ),
                  items: const ['IRR', 'TOMAN', 'USD', 'EUR']
                      .map(
                        (value) =>
                            DropdownMenuItem(value: value, child: Text(value)),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _currency = value);
                  },
                ),
                const SizedBox(height: 8),
                Text(strings.noProfitLossDisclosure),
              ] else ...[
                const SizedBox(height: 8),
                Text(
                  strings.isPersian
                      ? 'دسته، واحد و ارز پس از ثبت برای حفظ معنای سوابق تغییر نمی‌کنند.'
                      : 'Class, unit, and currency are fixed after creation to preserve the meaning of history.',
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50.0,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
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
      ),
    );
  }
}
