import 'package:flutter/material.dart';

import '../../../app/widgets.dart';
import '../../../data/app_snapshot.dart';
import '../../../data/database/app_database.dart';
import '../domain/entry_kind.dart';
import 'category_icons.dart';

Future<T?> _choose<T>(BuildContext context, WidgetBuilder builder) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<T>(
    context: context,
    showDragHandle: true,
    useRootNavigator: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: builder(context),
        ),
      ),
    ),
  );
}

Future<DateTime?> chooseMonth(BuildContext context, DateTime current) {
  var year = current.year;
  final today = DateTime.now();
  return _choose<DateTime>(
    context,
    (context) => StatefulBuilder(
      builder: (context, update) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: '上一年',
                onPressed: year > 1900 ? () => update(() => year--) : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  '$year 年',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                tooltip: '下一年',
                onPressed: year < 2100 ? () => update(() => year++) : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns =
                  constraints.maxWidth >=
                      MediaQuery.textScalerOf(context).scale(76) * 4
                  ? 4
                  : 3;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 1; i <= 12; i++)
                    SizedBox(
                      width:
                          (constraints.maxWidth - (columns - 1) * 8) / columns,
                      child: _Option(
                        title: '$i 月',
                        selected: current.year == year && current.month == i,
                        onTap: () => Navigator.pop(context, DateTime(year, i)),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            icon: const Icon(Icons.today_outlined),
            onPressed: () =>
                Navigator.pop(context, DateTime(today.year, today.month)),
            label: const Text('回到本月'),
          ),
        ],
      ),
    ),
  );
}

class MonthSwitcher extends StatelessWidget {
  const MonthSwitcher({
    super.key,
    required this.month,
    required this.onChanged,
  });
  final DateTime month;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton(
        tooltip: '上个月',
        onPressed: month.year == 1900 && month.month == 1
            ? null
            : () => onChanged(DateTime(month.year, month.month - 1)),
        icon: const Icon(Icons.chevron_left),
      ),
      Expanded(
        child: TextButton.icon(
          key: const ValueKey('choose-month'),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 2),
          ),
          onPressed: () async {
            final result = await chooseMonth(context, month);
            if (context.mounted && result != null) onChanged(result);
          },
          label: Text(
            '${month.year}年${month.month}月',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          icon: const Icon(Icons.expand_more, size: 18),
          iconAlignment: IconAlignment.end,
        ),
      ),
      IconButton(
        tooltip: '下个月',
        onPressed: month.year == 2100 && month.month == 12
            ? null
            : () => onChanged(DateTime(month.year, month.month + 1)),
        icon: const Icon(Icons.chevron_right),
      ),
    ],
  );
}

class LedgerFilters extends StatelessWidget {
  const LedgerFilters({
    super.key,
    required this.kind,
    required this.onKind,
    this.categories,
    this.category,
    this.onCategory,
    this.includeAdjustments = false,
  });
  final String kind;
  final ValueChanged<String> onKind;
  final AppSnapshot? categories;
  final String? category;
  final ValueChanged<Category?>? onCategory;
  final bool includeAdjustments;

  Future<void> chooseKind(BuildContext context) async {
    final result = await _choose<String>(
      context,
      (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('记录类型', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              for (final option in {
                '': '全部类型',
                for (final k in EntryKind.values) k.name: k.label,
                if (includeAdjustments) 'adjustment': '余额调整',
              }.entries)
                ChoiceChip(
                  label: Text(option.value),
                  selected: option.key == kind,
                  onSelected: (_) => Navigator.pop(context, option.key),
                ),
            ],
          ),
        ],
      ),
    );
    if (context.mounted && result != null) onKind(result);
  }

  Future<void> chooseCategory(BuildContext context) async {
    var search = '';
    final options = categories!.categories;
    final result = await _choose<String>(
      context,
      (context) => StatefulBuilder(
        builder: (context, update) {
          final matches = options.where(
            (c) => c.name.toLowerCase().contains(search.trim().toLowerCase()),
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClearableSearch(
                value: search,
                hint: '搜索收支分类',
                onChanged: (value) => update(() => search = value),
              ),
              ChoiceChip(
                label: const Text('全部分类'),
                selected: category == null,
                onSelected: (_) => Navigator.pop(context, ''),
              ),
              if (matches.isEmpty) const Text('没有匹配的分类'),
              for (final group
                  in kind == 'income'
                      ? [EntryKind.income, EntryKind.expense]
                      : [EntryKind.expense, EntryKind.income])
                if (matches.any((c) => c.kind == group.name)) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      group.label,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns =
                          (constraints.maxWidth /
                                  MediaQuery.textScalerOf(context).scale(82))
                              .floor()
                              .clamp(2, 6);
                      return Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final c in matches.where(
                            (c) => c.kind == group.name,
                          ))
                            SizedBox(
                              key: ValueKey('filter-category-${c.id}'),
                              width:
                                  (constraints.maxWidth - (columns - 1) * 6) /
                                  columns,
                              child: _Option(
                                title: c.name,
                                icon: categoryIcon(
                                  c.name,
                                  iconId: categories!.categoryIconId(c.id),
                                ),
                                selected: category == c.id,
                                onTap: () => Navigator.pop(context, c.id),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
            ],
          );
        },
      ),
    );
    if (context.mounted && result != null) {
      onCategory!(options.where((c) => c.id == result).firstOrNull);
    }
  }

  @override
  Widget build(BuildContext context) {
    final other = kind.isNotEmpty && kind != 'expense' && kind != 'income';
    return Wrap(
      spacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final k in [EntryKind.expense, EntryKind.income])
          ChoiceChip(
            key: ValueKey('filter-${k.name}'),
            label: Text(k.label),
            selected: kind == k.name,
            onSelected: (selected) => onKind(selected ? k.name : ''),
          ),
        ActionChip(
          avatar: const Icon(Icons.tune, size: 16),
          label: Text(
            !other
                ? '类型'
                : kind == 'adjustment'
                ? '余额调整'
                : EntryKind.values.byName(kind).label,
          ),
          backgroundColor: other
              ? Theme.of(context).colorScheme.primaryContainer
              : null,
          onPressed: () => chooseKind(context),
        ),
        if (categories != null)
          ActionChip(
            key: const ValueKey('filter-categories'),
            avatar: const Icon(Icons.grid_view_outlined, size: 16),
            label: Text(
              category == null ? '全部分类' : categories!.category(category),
              overflow: TextOverflow.ellipsis,
            ),
            backgroundColor: category == null
                ? null
                : Theme.of(context).colorScheme.primaryContainer,
            onPressed: () => chooseCategory(context),
          ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.title,
    required this.selected,
    required this.onTap,
    this.icon,
  });
  final String title;
  final bool selected;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.primaryContainer : colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected
                ? colors.primary
                : colors.outlineVariant.withValues(alpha: .35),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.all(8),
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 22, color: colors.primary),
                  const SizedBox(height: 4),
                ],
                Text(title, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
