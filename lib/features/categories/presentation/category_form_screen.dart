import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:enefty_icons/enefty_icons.dart';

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
  final _nameController = TextEditingController();
  CategoryType _type = CategoryType.expense;
  bool _isSaving = false;
  bool _editInitialized = false;

  @override
  void dispose() {
    _nameController.dispose();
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
        _nameController.text = category.nameFor(Localizations.localeOf(context).languageCode);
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
                controller: _nameController,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _save(),
                decoration: InputDecoration(labelText: strings.categoryName),
                validator: (value) => value == null || value.trim().isEmpty
                    ? strings.categoryNameRequired
                    : null,
              ),
              const SizedBox(height: 20),
              Text(
                strings.categoryType,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _CategoryTypeCard(
                      title: strings.expense,
                      icon: EneftyIcons.money_send_outline,
                      isSelected: _type == CategoryType.expense,
                      selectedColor: const Color(0xFFDC2626),
                      onTap: () => setState(() => _type = CategoryType.expense),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _CategoryTypeCard(
                      title: strings.income,
                      icon: EneftyIcons.money_recive_outline,
                      isSelected: _type == CategoryType.income,
                      selectedColor: const Color(0xFF059669),
                      onTap: () => setState(() => _type = CategoryType.income),
                    ),
                  ),
                ],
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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final strings = AppStrings.of(context);
    setState(() => _isSaving = true);
    final name = _nameController.text.trim();
    try {
      if (widget.categoryId == null) {
        await ref.read(createCategoryProvider)(
          nameFa: name,
          nameEn: name,
          type: _type,
        );
      } else {
        await ref.read(updateCategoryProvider)(
          id: widget.categoryId!,
          nameFa: name,
          nameEn: name,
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

class _CategoryTypeCard extends StatelessWidget {
  const _CategoryTypeCard({
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.selectedColor,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final bool isSelected;
  final Color selectedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? selectedColor.withValues(alpha: isDark ? 0.2 : 0.1)
                : (isDark ? const Color(0xFF152238) : Colors.white),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? selectedColor
                  : theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSelected ? selectedColor : theme.colorScheme.onSurfaceVariant,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? selectedColor : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
