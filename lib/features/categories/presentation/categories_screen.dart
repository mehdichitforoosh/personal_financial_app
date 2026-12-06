import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../../../core/localizations/app_strings.dart';
import '../../../core/widgets/app_list_header_bar.dart';
import '../../dashboard/presentation/widgets/dashboard_empty_state.dart';
import '../../dashboard/presentation/widgets/dashboard_error_state.dart';
import '../domain/category.dart';
import '../domain/category_repository.dart';
import '../providers/category_providers.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  CategoryType? _filter;
  String _searchQuery = '';
  String _sortBy = 'name'; // 'name', 'type'

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final categories = ref.watch(categoriesProvider);
    final languageCode = Localizations.localeOf(context).languageCode;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.categories),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: TextButton.icon(
              onPressed: () => context.push('/categories/new'),
              icon: const Icon(EneftyIcons.add_outline, size: 18),
              label: Text(strings.addCategory),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(categoriesProvider.future),
        child: categories.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DashboardErrorState(
                title: strings.couldNotLoadCategories,
                retryLabel: strings.retry,
                message: error.toString(),
                onRetry: () => ref.invalidate(categoriesProvider),
              ),
            ],
          ),
          data: (items) {
            final filteredItems = items.where((category) {
              final matchesType = _filter == null || category.type == _filter;
              final name = category.nameFor(languageCode).toLowerCase();
              final matchesSearch = _searchQuery.isEmpty ||
                  name.contains(_searchQuery.trim().toLowerCase());
              return matchesType && matchesSearch;
            }).toList();

            filteredItems.sort((a, b) {
              if (_sortBy == 'name') {
                return a.nameFor(languageCode).compareTo(b.nameFor(languageCode));
              } else {
                return a.type.index.compareTo(b.type.index);
              }
            });

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                AppListHeaderBar<CategoryType?>(
                  searchHint: strings.isPersian
                      ? 'جستجوی دسته‌بندی...'
                      : 'Search categories...',
                  searchQuery: _searchQuery,
                  onSearchChanged: (value) =>
                      setState(() => _searchQuery = value),
                  onSortPressed: () => _showSortSheet(context),
                  hasActiveSort: _sortBy != 'name',
                  filterOptions: [
                    FilterChipOption(
                      label: strings.allCategories,
                      value: null,
                    ),
                    FilterChipOption(
                      label: strings.income,
                      value: CategoryType.income,
                    ),
                    FilterChipOption(
                      label: strings.expense,
                      value: CategoryType.expense,
                    ),
                  ],
                  selectedFilter: _filter,
                  onFilterSelected: (value) =>
                      setState(() => _filter = value),
                ),
                const SizedBox(height: 16),
                if (filteredItems.isEmpty)
                  DashboardEmptyState(
                    title: strings.noCategories,
                    description: strings.categoriesDescription,
                    icon: EneftyIcons.category_2_outline,
                  )
                else
                  ..._buildCategoryGroups(context, filteredItems),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _showSortSheet(BuildContext context) async {
    final strings = AppStrings.of(context);
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(strings.isPersian ? 'نام دسته‌بندی (الف-ی)' : 'Category Name (A-Z)'),
              trailing: _sortBy == 'name'
                  ? Icon(
                      EneftyIcons.tick_circle_bold,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : null,
              onTap: () => Navigator.pop(context, 'name'),
            ),
            ListTile(
              title: Text(strings.isPersian ? 'نوع (درآمد/هزینه)' : 'Type (Income/Expense)'),
              trailing: _sortBy == 'type'
                  ? Icon(
                      EneftyIcons.tick_circle_bold,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : null,
              onTap: () => Navigator.pop(context, 'type'),
            ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() => _sortBy = selected);
    }
  }

  List<Widget> _buildCategoryGroups(
    BuildContext context,
    List<Category> categories,
  ) {
    final strings = AppStrings.of(context);
    final types = _filter == null ? CategoryType.values : [_filter!];
    final children = <Widget>[];
    for (final type in types) {
      final items = categories.where((category) => category.type == type);
      if (items.isEmpty) continue;

      children.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8, top: 8),
          child: Text(
            type == CategoryType.income ? strings.income : strings.expense,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      );
      children.addAll(
        items.map(
          (category) => Card(
            child: ListTile(
              title: Text(
                category.nameFor(Localizations.localeOf(context).languageCode),
              ),
              subtitle: Text(
                category.isArchived
                    ? strings.archivedCategory
                    : category.isSystem
                    ? strings.systemCategory
                    : strings.customCategory,
              ),
              trailing: category.isSystem || category.isArchived
                  ? null
                  : PopupMenuButton<String>(
                      tooltip: strings.categoryActions,
                      onSelected: (action) {
                        if (action == 'edit') {
                          context.push('/categories/${category.id}/edit');
                        } else {
                          _confirmArchive(category);
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text(strings.editCategory),
                        ),
                        PopupMenuItem(
                          value: 'archive',
                          child: Text(strings.archiveCategory),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      );
    }
    return children;
  }

  Future<void> _confirmArchive(Category category) async {
    final strings = AppStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.archiveCategory),
        content: Text(
          strings.archiveCategoryConfirmation(
            category.nameFor(Localizations.localeOf(context).languageCode),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.archiveCategory),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(archiveCategoryProvider)(category.id);
      invalidateCategoryQueries(ref, categoryId: category.id);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(strings.categoryArchived)));
      }
    } catch (error) {
      if (mounted) _showError(strings, error);
    }
  }

  void _showError(AppStrings strings, Object error) {
    final message = error is CategoryNameConflictException
        ? strings.duplicateCategoryName
        : strings.couldNotSaveCategory;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
