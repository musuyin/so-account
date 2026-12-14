import 'package:flutter/material.dart';

import '../core/money/money.dart';

class CurrencyButton extends StatelessWidget {
  const CurrencyButton({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

  Future<void> select(BuildContext context) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('选择货币', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              CurrencyChoices(
                value: value,
                onChanged: (code) => Navigator.pop(context, code),
              ),
            ],
          ),
        ),
      ),
    );
    if (context.mounted && selected != null && selected != value) {
      onChanged(selected);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 4),
    child: TextButton.icon(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        textStyle: Theme.of(context).textTheme.titleSmall,
      ),
      onPressed: () => select(context),
      icon: const Icon(Icons.expand_more, size: 18),
      iconAlignment: IconAlignment.end,
      label: Text(value),
    ),
  );
}

class CurrencyChoices extends StatelessWidget {
  const CurrencyChoices({
    super.key,
    required this.value,
    required this.onChanged,
    this.showLabel = false,
  });
  final String? value;
  final ValueChanged<String>? onChanged;
  final bool showLabel;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      if (showLabel) const Text('币种'),
      for (final code in currencies)
        ChoiceChip(
          label: Text(code),
          selected: value == code,
          onSelected: onChanged == null ? null : (_) => onChanged!(code),
        ),
    ],
  );
}
