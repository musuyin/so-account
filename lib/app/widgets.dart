import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/providers.dart';

class DataView extends ConsumerWidget {
  const DataView({super.key, required this.builder});
  final Widget Function(AppSnapshot) builder;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(snapshotProvider)
      .when(
        data: builder,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('数据读取失败，请重试'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => ref.invalidate(snapshotProvider),
                child: const Text('重新加载'),
              ),
            ],
          ),
        ),
      );
}

class QueryView<T> extends StatefulWidget {
  const QueryView({
    super.key,
    required this.value,
    required this.builder,
    required this.retry,
  });
  final AsyncValue<T> value;
  final Widget Function(T, bool refreshing) builder;
  final VoidCallback retry;
  @override
  State<QueryView<T>> createState() => _QueryViewState<T>();
}

// Keep the search field mounted while a new filter or page is loading.
// Callers key this widget by scope and omit stale rows during the refresh.
class _QueryViewState<T> extends State<QueryView<T>> {
  T? previous;
  @override
  void didUpdateWidget(QueryView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.value.isLoading) {
      previous = null;
    } else if (oldWidget.value.hasValue) {
      previous = oldWidget.value.value;
    }
  }

  @override
  Widget build(BuildContext context) => widget.value.when(
    data: (value) => widget.builder(value, false),
    loading: () => previous == null
        ? const Center(child: CircularProgressIndicator())
        : widget.builder(previous as T, true),
    error: (_, _) => Center(
      child: FilledButton(
        onPressed: widget.retry,
        child: const Text('读取失败，重新加载'),
      ),
    ),
  );
}

Future<bool> confirm(
  BuildContext context,
  String title,
  String message, {
  String confirmLabel = '确认',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ) ??
    false;

Future<bool> perform(
  BuildContext context,
  Future<void> Function() action, {
  String? success,
}) async {
  try {
    await action();
    if (context.mounted && success != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(success)));
    }
    return true;
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              e is FormatException ? e.message.toString() : '操作失败，请重试',
            ),
          ),
        );
    }
    return false;
  }
}

/// Reserve the button's own space so the last visible amount and menu
/// remain reachable, including on phones with enlarged text.
class CreateAction extends StatelessWidget {
  const CreateAction({super.key, required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onPressed,
              icon: const Icon(Icons.add),
              label: Text(label),
            ),
          ),
        ),
      ),
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.title, this.subtitle, {super.key});
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    child: Column(
      children: [
        Icon(
          Icons.spa_outlined,
          size: 32,
          color: Theme.of(context).colorScheme.secondary,
        ),
        const SizedBox(height: 8),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    ),
  );
}

/// Never build prefilled asset fields or their semantics in privacy mode.
class HiddenAssetForm extends ConsumerWidget {
  const HiddenAssetForm({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('金额已隐藏')),
    body: Center(
      child: FilledButton.icon(
        icon: const Icon(Icons.visibility_outlined),
        onPressed: () => ref.read(assetAmountsHiddenProvider.notifier).toggle(),
        label: const Text('显示资产金额并继续'),
      ),
    ),
  );
}

class FormFrame extends StatelessWidget {
  const FormFrame({
    super.key,
    required this.title,
    required this.children,
    required this.onSave,
    this.saving = false,
    this.header,
    this.footer,
    this.currency,
  });
  final String title;
  final List<Widget> children;
  final VoidCallback onSave;
  final bool saving;
  final Widget? header, footer;
  final String? currency;
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (currency != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: Text(currency!)),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                if (header != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: header!,
                  ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [
                      ...children.expand(
                        (w) => [w, const SizedBox(height: 10)],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: KeyboardActionBar(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (footer != null &&
                        MediaQuery.viewInsetsOf(context).bottom == 0)
                      footer!,
                    FilledButton.icon(
                      onPressed: saving ? null : onSave,
                      icon: saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check),
                      label: Text(saving ? '保存中…' : '保存'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> openForm(BuildContext context, Widget page) =>
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));

class KeyboardActionBar extends StatelessWidget {
  const KeyboardActionBar({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(top: false, child: child),
  );
}

class ClearableSearch extends StatefulWidget {
  const ClearableSearch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.hint,
    this.autofocus = false,
  });
  final bool autofocus;
  final String value, hint;
  final ValueChanged<String> onChanged;
  @override
  State<ClearableSearch> createState() => _ClearableSearchState();
}

/// Shared high-level summary, kept visually distinct from list cards.
class OverviewCard extends StatelessWidget {
  const OverviewCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tint = colors.primary.withValues(alpha: .10);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: tint),
      ),
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(tint, colors.surfaceContainerLow),
              colors.surfaceContainerLow,
            ],
          ),
        ),
        child: child,
      ),
    );
  }
}

class SortOptions extends StatelessWidget {
  const SortOptions({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });
  final String value;
  final Map<String, String> options;
  final ValueChanged<String>? onChanged;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Icon(
        Icons.sort_rounded,
        size: 18,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        semanticLabel: '排序',
      ),
      for (final entry in options.entries)
        ChoiceChip(
          label: Text(entry.value),
          selected: value == entry.key,
          onSelected: onChanged == null
              ? null
              : (selected) {
                  if (selected) onChanged!(entry.key);
                },
        ),
    ],
  );
}

class _ClearableSearchState extends State<ClearableSearch> {
  late final controller = TextEditingController(text: widget.value);
  @override
  void didUpdateWidget(covariant ClearableSearch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (controller.text != widget.value) {
      controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    autofocus: widget.autofocus,
    textInputAction: TextInputAction.search,
    onChanged: widget.onChanged,
    decoration: InputDecoration(
      hintText: widget.hint,
      prefixIcon: const Icon(Icons.search),
      suffixIcon: widget.value.isEmpty
          ? null
          : IconButton(
              tooltip: '清除搜索',
              onPressed: () => widget.onChanged(''),
              icon: const Icon(Icons.close),
            ),
    ),
  );
}

/// Parameters occupy stable left / middle / right positions and wrap naturally.
class ParameterRow extends StatelessWidget {
  const ParameterRow(this.values, {super.key, this.style});
  final List<String> values;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < values.length; i++) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(
          child: Text(
            values[i],
            style: style,
            textAlign: i == 0
                ? TextAlign.left
                : i == values.length - 1
                ? TextAlign.right
                : TextAlign.center,
          ),
        ),
      ],
    ],
  );
}

/// Multi-line metadata with two or three parameters on each row.
class ParameterText extends StatelessWidget {
  const ParameterText(
    this.data, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
  });
  final String data;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: MediaQuery.sizeOf(context).width > 32
        ? MediaQuery.sizeOf(context).width - 32
        : null,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final line in data.split('\n'))
          if (line.contains(' · '))
            ParameterRow(line.split(' · '), style: style)
          else
            Text(
              line,
              style: style,
              maxLines: maxLines,
              overflow: overflow,
              textAlign: textAlign,
            ),
      ],
    ),
  );
}
