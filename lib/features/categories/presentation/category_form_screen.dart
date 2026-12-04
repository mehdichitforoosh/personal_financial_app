import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localizations/app_strings.dart';
import '../domain/category.dart';
import '../domain/category_repository.dart';
import '../providers/category_providers.dart';

class CategoryFormScreen extends ConsumerStatefulWidget {
  const CategoryFormScreen({this.categoryId, super.key});

  final String? categoryId;

  @override
  ConsumerState<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends ConsumerState<CategoryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameFaController = TextEditingController();
  final _nameEnController = TextEditingController();
  CategoryType _type = CategoryType.expense;
  bool _isSaving = false;
  bool _editInitialized = false;

  @override
  void dispose() {
    _nameFaController.dispose();
    _nameEnController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isEditing = widget.categoryId != null;
    final categoryAsync = isEditing
        ? ref.watch(categoryProvider(widget.categoryId!))
        : null;
    if (categoryAsync != null) {
      if (categoryAsync.isLoading) {
        return Scaffold(
          appBar: AppBar(title: Text(strings.editCategory)),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      if (categoryAsync.hasError || categoryAsync.value == null) {
        return Scaffold(
          appBar: AppBar(title: Text(strings.editCategory)),
          body: Center(child: Text(strings.couldNotLoadCategory)),
        );
      }
      final category = categoryAsync.value!;
      if (!_editInitialized) {
        _nameFaController.text = category.nameFa;
        _nameEnController.text = category.nameEn;
        _type = category.type;
        _editInitialized = true;
      }
      if (category.isSystem || category.isArchived) {
        return Scaffold(
          appBar: AppBar(title: Text(strings.editCategory)),
          body: Center(
            child: Text(
              category.isSystem
                  ? strings.categoryReadOnly
                  : strings.archivedCategory,
            ),
          ),
        );
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? strings.editCategory : strings.addCategory),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _nameFaController,
                textDirection: TextDirection.rtl,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: strings.categoryNameFa),
                validator: _validateNames,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameEnController,
                textDirection: TextDirection.ltr,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _save(),
                decoration: InputDecoration(labelText: strings.categoryNameEn),
                validator: _validateNames,
              ),
              const SizedBox(height: 20),
              Text(strings.categoryType),
              const SizedBox(height: 8),
              SegmentedButton<CategoryType>(
                segments: [
                  ButtonSegment(
                    value: CategoryType.income,
                    label: Text(strings.income),
                  ),
                  ButtonSegment(
                    value: CategoryType.expense,
                    label: Text(strings.expense),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (selection) =>
                    setState(() => _type = selection.single),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50.0,
                child: FilledButton(
                  onPressed: _isSaving ? null : _save,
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

  String? _validateNames(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.of(context).categoryNameRequired;
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final strings = AppStrings.of(context);
    setState(() => _isSaving = true);
    try {
      if (widget.categoryId == null) {
        await ref.read(createCategoryProvider)(
          nameFa: _nameFaController.text,
          nameEn: _nameEnController.text,
          type: _type,
        );
      } else {
        await ref.read(updateCategoryProvider)(
          id: widget.categoryId!,
          nameFa: _nameFaController.text,
          nameEn: _nameEnController.text,
          type: _type,
        );
      }
      invalidateCategoryQueries(ref, categoryId: widget.categoryId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.categoryId == null
                ? strings.categoryCreated
                : strings.categoryUpdated,
          ),
        ),
      );
      context.pop();
    } catch (error) {
      if (!mounted) return;
      final message = error is CategoryNameConflictException
          ? strings.duplicateCategoryName
          : strings.couldNotSaveCategory;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
